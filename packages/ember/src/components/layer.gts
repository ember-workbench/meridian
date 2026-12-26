import Component from '@glimmer/component'
import type {
  FilterSpecification,
  LayerSpecification,
  Map as MapLibreMap,
  MapLayerMouseEvent,
} from 'maplibre-gl'
import { sameJson, uniqueId, type MapContext } from '../context.ts'
import { LAYER_EVENTS, type LayerEventArgs } from '../events.ts'

type Bag = Record<string, unknown>

type Applied = Pick<
  LayerSignature['Args'],
  'paint' | 'layout' | 'filter' | 'minzoom' | 'maxzoom' | 'beforeId'
>

/**
 * The layers of each map with the pointer on them and a `@cursor`, in the order of the pointer.
 * The map shows the cursor of the last one.
 */
const cursors = new WeakMap<MapContext, Map<object, string>>()

export interface LayerSignature {
  Args: LayerEventArgs & {
    ctx: MapContext
    /** Default: a unique id. */
    id?: string
    type: LayerSpecification['type']
    /** The source id. `source.Layer` sets it. A `background` layer has none. */
    source?: string
    sourceLayer?: string
    paint?: Bag
    layout?: Bag
    filter?: FilterSpecification
    minzoom?: number
    maxzoom?: number
    metadata?: unknown
    /** The id of the layer that this layer goes below. */
    beforeId?: string
    /** The CSS cursor while the pointer is on a feature of this layer. */
    cursor?: string
  }
}

/**
 * A style layer. It is on the map while the component is in the template. A change of an
 * argument calls the smallest MapLibre method; it does not make the layer again.
 */
export default class Layer extends Component<LayerSignature> {
  readonly id = this.args.id ?? uniqueId('layer')
  private applied: Applied = {}
  private listening = false
  private identity = ''

  private spec(): LayerSpecification {
    const { args } = this
    const spec: Bag = { id: this.id, type: args.type }
    if (args.source !== undefined) spec.source = args.source
    if (args.sourceLayer !== undefined) spec['source-layer'] = args.sourceLayer
    for (const name of ['paint', 'layout', 'filter', 'minzoom', 'maxzoom', 'metadata'] as const) {
      if (args[name] !== undefined) spec[name] = args[name]
    }
    return spec as unknown as LayerSpecification
  }

  private props() {
    const { paint, layout, filter, minzoom, maxzoom, beforeId } = this.args
    return { paint, layout, filter, minzoom, maxzoom, beforeId }
  }

  // MapLibre has no method to change these, so a change makes the layer again.
  private identityKey() {
    const { type, source, sourceLayer, metadata } = this.args
    return JSON.stringify([type, source, sourceLayer, metadata])
  }

  private sync = (): undefined => {
    const { ctx } = this.args
    // Read: after a style load, the layer is not on the map.
    void ctx.styleEpoch
    const props = this.props()
    const identity = this.identityKey()
    if (!ctx.ready) return
    const { map } = ctx
    this.listen()
    if (map.getLayer(this.id) && identity !== this.identity) map.removeLayer(this.id)
    if (!map.getLayer(this.id)) {
      map.addLayer(this.spec(), existingLayer(map, props.beforeId))
      this.applied = props
      this.identity = identity
      return
    }
    const before = this.applied
    this.applied = props
    this.update(map, before, props)
    return
  }

  private update(map: MapLibreMap, before: Applied, now: Applied) {
    diff(before.paint, now.paint, (name, value) => map.setPaintProperty(this.id, name, value))
    diff(before.layout, now.layout, (name, value) => map.setLayoutProperty(this.id, name, value))
    if (!sameJson(before.filter, now.filter)) map.setFilter(this.id, now.filter ?? null)
    if (before.minzoom !== now.minzoom || before.maxzoom !== now.maxzoom) {
      map.setLayerZoomRange(this.id, now.minzoom ?? 0, now.maxzoom ?? 24)
    }
    // An id that is not in the style is an error in MapLibre: put the layer on top then.
    if (before.beforeId !== now.beforeId) map.moveLayer(this.id, existingLayer(map, now.beforeId))
  }

  // One delegated listener for each event. It reads the argument at event time, so the
  // consumer can add, change or remove a handler later.
  private listen() {
    if (this.listening) return
    this.listening = true
    const { map } = this.args.ctx
    for (const [event, arg] of Object.entries(LAYER_EVENTS)) {
      const listener = (e: MapLayerMouseEvent) => {
        if (event === 'mouseenter') this.showCursor(map)
        if (event === 'mouseleave') this.hideCursor(map)
        this.args[arg]?.(e)
      }
      map.on(event as 'click', this.id, listener)
      this.off.push(() => map.off(event as 'click', this.id, listener))
    }
  }

  private showCursor(map: MapLibreMap) {
    const { ctx, cursor } = this.args
    if (cursor === undefined) return
    const shown = cursors.get(ctx) ?? new Map<object, string>()
    cursors.set(ctx, shown)
    shown.delete(this)
    shown.set(this, cursor)
    map.getCanvas().style.cursor = cursor
  }

  /** Puts back the cursor of the layer below, else of the map. The layer can go away under the pointer. */
  private hideCursor(map: MapLibreMap) {
    const { ctx } = this.args
    const shown = cursors.get(ctx)
    if (!shown?.delete(this)) return
    map.getCanvas().style.cursor = [...shown.values()].at(-1) ?? ctx.cursor
  }

  private off: (() => void)[] = []

  override willDestroy() {
    super.willDestroy()
    const { ctx } = this.args
    if (!ctx.alive || !ctx.map.style) return
    this.off.forEach(off => off())
    this.hideCursor(ctx.map)
    if (ctx.map.getLayer(this.id)) ctx.map.removeLayer(this.id)
  }

  <template>{{(this.sync)}}</template>
}

function diff(before: Bag = {}, after: Bag = {}, set: (name: string, value: unknown) => void) {
  for (const name of new Set([...Object.keys(before), ...Object.keys(after)])) {
    if (!sameJson(before[name], after[name])) set(name, after[name])
  }
}

/** The id when the layer is in the style, else `undefined`: MapLibre fails on an unknown id. */
function existingLayer(map: MapLibreMap, id: string | undefined) {
  return id && map.getLayer(id) ? id : undefined
}
