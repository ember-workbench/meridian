import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { buildWaiter } from '@ember/test-waiters'
import { modifier } from 'ember-modifier'
import type { WithBoundArgs } from '@glint/template'
import type {
  LngLatBoundsLike,
  Map as MapLibreMap,
  MapOptions,
  PointLike,
  StyleSpecification,
  RequestParameters,
  GetResourceResponse,
} from 'maplibre-gl'
import { MapContext, sameJson, type MapLib } from '../context.ts'
import { CAMERA_EVENTS, MAP_EVENTS, type MapEventArgs } from '../events.ts'
import { cameraMatches, readViewState, toCamera, type ViewStateInput } from '../view-state.ts'
import Source from './source.gts'
import Layer from './layer.gts'
import Marker from './marker.gts'
import Popup from './popup.gts'
import Cluster from './cluster.gts'
import GeocoderControl from './geocoder-control.gts'
import Directions from './directions.gts'
import Control, {
  AttributionControl,
  FullscreenControl,
  GeolocateControl,
  GlobeControl,
  LogoControl,
  NavigationControl,
  ScaleControl,
  TerrainControl,
} from './control.gts'

const waiter = buildWaiter('@meridian-ts/ember:map')

const EMPTY_STYLE: StyleSpecification = { version: 8, sources: {}, layers: [] }

// The reset value of each setting, for an argument that the template removes. `null` is not
// correct for all: MapLibre reads `setRenderWorldCopies(null)` as `false`.
const RESET: Record<string, unknown> = {
  minZoom: null,
  maxZoom: null,
  minPitch: null,
  maxPitch: null,
  maxBounds: null,
  renderWorldCopies: undefined,
  projection: { type: 'mercator' },
  sky: undefined,
  // The defaults of the MapLibre style specification.
  light: { anchor: 'viewport', color: '#ffffff', intensity: 0.5, position: [1.15, 210, 30] },
}

/** A custom protocol, for example the `pmtiles` protocol. See `maplibregl.addProtocol`. */
export type Protocol = (
  request: RequestParameters,
  abortController: AbortController,
) => Promise<GetResourceResponse<unknown>>

// Each setting has a map method. The value `undefined` means "the consumer did not set it".
const SETTERS = {
  minZoom: 'setMinZoom',
  maxZoom: 'setMaxZoom',
  minPitch: 'setMinPitch',
  maxPitch: 'setMaxPitch',
  maxBounds: 'setMaxBounds',
  renderWorldCopies: 'setRenderWorldCopies',
} as const

// These need a loaded style, and MapLibre drops them when the style loads again.
const STYLE_SETTERS = {
  projection: 'setProjection',
  sky: 'setSky',
  light: 'setLight',
} as const

const HANDLERS = [
  'scrollZoom',
  'boxZoom',
  'dragRotate',
  'dragPan',
  'keyboard',
  'doubleClickZoom',
  'touchZoomRotate',
  'touchPitch',
] as const

type Handler = (typeof HANDLERS)[number]

export interface MapApi {
  /** The `maplibregl.Map` instance, for imperative calls. */
  instance: MapLibreMap
  /** The `maplibre-gl` module. */
  lib: MapLib
  /** For the Meridian packages that take `@map`, for example `@meridian-ts/deck`. */
  context: MapContext
  Source: WithBoundArgs<typeof Source, 'ctx'>
  Layer: WithBoundArgs<typeof Layer, 'ctx'>
  Marker: WithBoundArgs<typeof Marker, 'ctx'>
  Popup: WithBoundArgs<typeof Popup, 'ctx'>
  Cluster: WithBoundArgs<typeof Cluster, 'ctx'>
  Control: WithBoundArgs<typeof Control, 'ctx'>
  NavigationControl: WithBoundArgs<typeof NavigationControl, 'ctx'>
  GeolocateControl: WithBoundArgs<typeof GeolocateControl, 'ctx'>
  FullscreenControl: WithBoundArgs<typeof FullscreenControl, 'ctx'>
  ScaleControl: WithBoundArgs<typeof ScaleControl, 'ctx'>
  AttributionControl: WithBoundArgs<typeof AttributionControl, 'ctx'>
  TerrainControl: WithBoundArgs<typeof TerrainControl, 'ctx'>
  LogoControl: WithBoundArgs<typeof LogoControl, 'ctx'>
  GlobeControl: WithBoundArgs<typeof GlobeControl, 'ctx'>
  GeocoderControl: WithBoundArgs<typeof GeocoderControl, 'ctx'>
  Directions: WithBoundArgs<typeof Directions, 'ctx'>
}

export interface MeridianMapSignature {
  Element: HTMLDivElement
  Args: MapEventArgs & {
    /** A style URL or a style object. */
    mapStyle?: string | StyleSpecification
    /** The camera at the start. The map owns the camera after that. */
    initialViewState?: ViewStateInput & {
      bounds?: LngLatBoundsLike
      fitBoundsOptions?: MapOptions['fitBoundsOptions']
    }
    /** The camera, owned by the consumer. Use it with `@onMove`. */
    viewState?: ViewStateInput
    /** All other options of the `maplibregl.Map` constructor. They apply one time. */
    options?: Partial<Omit<MapOptions, 'container' | 'style'>>
    /** The `maplibre-gl` module or a promise of it. Default: `import('maplibre-gl')`. */
    mapLib?: MapLib | Promise<MapLib> | Promise<{ default: MapLib }>
    /** Custom protocols by name, for example `(hash pmtiles=protocol.tile)`. */
    protocols?: Record<string, Protocol>
    minZoom?: number
    maxZoom?: number
    minPitch?: number
    maxPitch?: number
    maxBounds?: LngLatBoundsLike
    renderWorldCopies?: boolean
    projection?: Parameters<MapLibreMap['setProjection']>[0]
    sky?: Parameters<MapLibreMap['setSky']>[0]
    light?: Parameters<MapLibreMap['setLight']>[0]
    /** The source must be a `<map.Source>` or a source of the style. */
    terrain?: Parameters<MapLibreMap['setTerrain']>[0]
    /**
     * Ids of layers of the style. The pointer events of the map then have `features`: the
     * features of these layers at the pointer. A `<map.Layer>` needs none of this: it has its
     * own `@onClick`.
     */
    interactiveLayerIds?: string[]
    /** The CSS cursor of the map canvas. */
    cursor?: string
    onLoad?: (map: MapLibreMap) => void
    onRemove?: () => void
  } & { [H in Handler]?: boolean }
  Blocks: {
    default: [map: MapApi]
    /** Shown until the map is ready. */
    loading: []
  }
}

/**
 * A MapLibre map. The components that it yields are the state of the map: a source, layer,
 * marker, popup or control is on the map while its component is in the template.
 *
 * The element needs a height. On the server, the component renders the element only.
 */
export default class MeridianMap extends Component<MeridianMapSignature> {
  @tracked private ctx?: MapContext
  private applied: Record<string, unknown> = {}
  private appliedEpoch = -1
  /** `true` while Meridian changes the map to follow the arguments. */
  private applying = false

  private attach = modifier((element: HTMLDivElement) => {
    // The teardown must reach the map from its first moment: `this.ctx` is set only after the
    // style loads, and a style can load late or never.
    const state: { cancelled: boolean; map?: MapLibreMap; ctx?: MapContext } = { cancelled: false }
    const token = waiter.beginAsync()
    let done = false
    const finish = () => {
      if (!done) waiter.endAsync(token)
      done = true
    }
    void this.start(element, state, finish).catch((error: unknown) => {
      finish()
      this.onError({ error })
    })
    return () => {
      state.cancelled = true
      finish()
      if (state.ctx) {
        for (const hook of state.ctx.beforeRemove) hook()
        state.ctx.alive = false
      }
      if (state.map) {
        state.map.remove()
        this.args.onRemove?.()
      }
    }
  })

  private async start(
    element: HTMLDivElement,
    state: { cancelled: boolean; map?: MapLibreMap; ctx?: MapContext },
    finish: () => void,
  ) {
    const lib = await loadLib(this.args.mapLib)
    if (state.cancelled) return
    const map = this.createMap(lib, element)
    state.map = map
    this.applied = { mapStyle: this.args.mapStyle, ...this.settings() }
    this.disableHandlers(map)
    this.listenMapEvents(map, state)

    const ctx = new MapContext(map, lib)
    state.ctx = ctx
    map.on('style.load', () => {
      ctx.styleLoading = false
      if (this.ctx) ctx.styleEpoch++
    })
    await map.once('style.load')
    if (state.cancelled) return
    this.ctx = ctx
    finish()
    this.args.onLoad?.(map)
  }

  private createMap(lib: MapLib, element: HTMLDivElement): MapLibreMap {
    for (const [name, protocol] of Object.entries(this.args.protocols ?? {})) {
      lib.addProtocol(name, protocol)
    }
    const { bounds, fitBoundsOptions, ...view } = this.args.initialViewState ?? {}
    return new lib.Map({
      ...this.args.options,
      ...this.settings(),
      ...(bounds ? { bounds, fitBoundsOptions } : {}),
      ...toCamera({ ...view, ...this.args.viewState }),
      container: element,
      style: this.args.mapStyle ?? EMPTY_STYLE,
    })
  }

  /** Turns off each handler with the argument `false`, and records the arguments. */
  private disableHandlers(map: MapLibreMap) {
    for (const handler of HANDLERS) {
      if (this.args[handler] === false) map[handler].disable()
      this.applied[handler] = this.args[handler]
    }
  }

  /** One listener for each map event. It reads the argument at event time. */
  private listenMapEvents(map: MapLibreMap, state: { cancelled: boolean }) {
    for (const [event, arg] of Object.entries(MAP_EVENTS)) {
      // MapLibre logs an error only when no listener exists, so `error` has its own listener.
      if (event === 'error') continue
      map.on(event as 'click', (e: object) => {
        if (state.cancelled) return
        const handler = this.args[arg] as ((e: object) => void) | undefined
        if (CAMERA_EVENTS.has(event)) this.onCameraEvent(map, event, e, handler)
        else this.onPointerEvent(map, e, handler)
      })
    }
    map.on('error', event => {
      if (!state.cancelled) this.onError(event)
    })
  }

  private onCameraEvent(
    map: MapLibreMap,
    event: string,
    e: object,
    handler: ((e: object) => void) | undefined,
  ) {
    // A camera move that Meridian makes to follow the arguments is not news for the
    // consumer. It also happens in a render, where the consumer must not set state.
    if (this.applying) return
    handler?.(Object.assign(e, { viewState: readViewState(map) }))
    if (event === 'move') this.reconcile(map)
  }

  private onPointerEvent(map: MapLibreMap, e: object, handler: ((e: object) => void) | undefined) {
    if (handler) this.addFeatures(map, e)
    handler?.(e)
  }

  /** Puts the features of `@interactiveLayerIds` on a pointer event. */
  private addFeatures(map: MapLibreMap, event: object) {
    const ids = this.args.interactiveLayerIds
    const point = (event as { point?: PointLike }).point
    if (!ids?.length || !point || !map.style?.loaded()) return
    const layers = ids.filter(id => map.getLayer(id))
    Object.assign(event, { features: map.queryRenderedFeatures(point, { layers }) })
  }

  private onError = (event: { error: unknown }) => {
    if (this.args.onError) this.args.onError(event as never)
    else console.error(event.error)
  }

  private settings() {
    const settings: Record<string, unknown> = {}
    for (const name of Object.keys(SETTERS) as (keyof typeof SETTERS)[]) {
      if (this.args[name] !== undefined) settings[name] = this.args[name]
    }
    return settings
  }

  /**
   * Controlled mode. After each camera move, the consumer's `@onMove` ran. If `@viewState` does
   * not agree with the camera now, the consumer did not accept the move: put the camera back.
   */
  private reconcile(map: MapLibreMap) {
    if (this.applying || this.args.viewState === undefined) return
    if (cameraMatches(map, this.args.viewState)) return
    this.applying = true
    try {
      map.jumpTo(toCamera(this.args.viewState))
    } finally {
      this.applying = false
    }
  }

  /** Reads each argument, and calls the map method for each one that changed. */
  private sync = (): undefined => {
    const ctx = this.ctx
    if (!ctx) return
    // A setting can move the camera (a lower `@maxZoom`, `@maxBounds`, `@viewState`). The
    // camera events of those moves do not go to the consumer.
    this.applying = true
    try {
      this.apply(ctx)
    } finally {
      this.applying = false
    }
    return
  }

  private apply(ctx: MapContext) {
    const { map } = ctx
    const { args } = this
    this.applyStyle(ctx)
    this.applySetters(map)
    this.applyHandlers(map)
    this.applyCursor(ctx)

    // These need a loaded style. `style.load` raises the epoch, and this runs again.
    const epoch = ctx.styleEpoch
    if (ctx.styleLoading) return
    const newStyle = epoch !== this.appliedEpoch
    this.appliedEpoch = epoch
    this.applyStyleSetters(map, newStyle)
    this.applyTerrain(ctx, newStyle)

    if (args.viewState !== undefined && !cameraMatches(map, args.viewState)) {
      map.jumpTo(toCamera(args.viewState))
    }
  }

  private applyStyle(ctx: MapContext) {
    const { applied, args } = this
    if (sameJson(args.mapStyle, applied.mapStyle)) return
    // No diff: the components that the map yields add their sources and layers again when
    // `style.load` fires. A diff does not fire it.
    for (const hook of ctx.beforeStyleChange) hook()
    ctx.styleLoading = true
    ctx.map.setStyle(args.mapStyle ?? EMPTY_STYLE, { diff: false })
    applied.mapStyle = args.mapStyle
  }

  private applySetters(map: MapLibreMap) {
    const { applied, args } = this
    for (const [name, setter] of Object.entries(SETTERS) as [keyof typeof SETTERS, string][]) {
      if (sameJson(args[name], applied[name])) continue
      ;(map[setter as 'setMinZoom'] as (value: unknown) => void)(args[name] ?? RESET[name])
      applied[name] = args[name]
    }
  }

  private applyHandlers(map: MapLibreMap) {
    const { applied, args } = this
    for (const handler of HANDLERS) {
      if (args[handler] === applied[handler]) continue
      if (args[handler] === false) map[handler].disable()
      else map[handler].enable()
      applied[handler] = args[handler]
    }
  }

  private applyCursor(ctx: MapContext) {
    const { applied, args } = this
    if (args.cursor === applied.cursor) return
    ctx.cursor = args.cursor ?? ''
    ctx.map.getCanvas().style.cursor = ctx.cursor
    applied.cursor = args.cursor
  }

  private applyStyleSetters(map: MapLibreMap, newStyle: boolean) {
    const { applied, args } = this
    for (const [name, setter] of Object.entries(STYLE_SETTERS) as [
      keyof typeof STYLE_SETTERS,
      string,
    ][]) {
      const value = args[name]
      const changed = !sameJson(value, applied[name])
      if ((newStyle && value !== undefined) || changed) {
        ;(map[setter as 'setSky'] as (value: unknown) => void)(value ?? RESET[name])
        applied[name] = value
      }
    }
  }

  private applyTerrain(ctx: MapContext, newStyle: boolean) {
    const { applied } = this
    const { map } = ctx
    // The terrain source can be a child `<map.Source>`, which is not on the map until the
    // children render. So apply the terrain after this render.
    const terrain = this.args.terrain
    if (!newStyle && sameJson(terrain, applied.terrain)) return
    applied.terrain = terrain
    void Promise.resolve().then(() => {
      if (!ctx.ready) return
      if (!terrain) map.setTerrain(null)
      else if (map.getSource(terrain.source)) map.setTerrain(terrain)
    })
  }

  <template>
    <div {{this.attach}} ...attributes>
      {{(this.sync)}}
      {{#if this.ctx}}
        {{yield
          (hash
            instance=this.ctx.map
            lib=this.ctx.lib
            context=this.ctx
            Source=(component Source ctx=this.ctx)
            Layer=(component Layer ctx=this.ctx)
            Marker=(component Marker ctx=this.ctx)
            Popup=(component Popup ctx=this.ctx)
            Cluster=(component Cluster ctx=this.ctx)
            Control=(component Control ctx=this.ctx)
            NavigationControl=(component NavigationControl ctx=this.ctx)
            GeolocateControl=(component GeolocateControl ctx=this.ctx)
            FullscreenControl=(component FullscreenControl ctx=this.ctx)
            ScaleControl=(component ScaleControl ctx=this.ctx)
            AttributionControl=(component AttributionControl ctx=this.ctx)
            TerrainControl=(component TerrainControl ctx=this.ctx)
            LogoControl=(component LogoControl ctx=this.ctx)
            GlobeControl=(component GlobeControl ctx=this.ctx)
            GeocoderControl=(component GeocoderControl ctx=this.ctx)
            Directions=(component Directions ctx=this.ctx)
          )
        }}
      {{else}}
        {{yield to="loading"}}
      {{/if}}
    </div>
  </template>
}

async function loadLib(given: MeridianMapSignature['Args']['mapLib']): Promise<MapLib> {
  if (given) {
    const lib = await given
    return 'default' in lib && lib.default ? (lib.default as MapLib) : (lib as MapLib)
  }
  // Dynamic: the engine and its stylesheet stay out of the first bundle of the application.
  const [lib] = await Promise.all([
    import('maplibre-gl'),
    import('maplibre-gl/dist/maplibre-gl.css'),
  ])
  return 'default' in lib && lib.default ? (lib.default as unknown as MapLib) : lib
}
