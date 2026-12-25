import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { buildWaiter } from '@ember/test-waiters'
import type { MapApi } from '@meridian-ts/ember'
import type * as TerraDrawLib from 'terra-draw'
import type { GeoJSONStoreFeatures, TerraDraw } from 'terra-draw'

const waiter = buildWaiter('@meridian-ts/draw')

/** A GeoJSON feature of terra-draw. `properties.mode` is the mode that made it. */
export type DrawFeature = GeoJSONStoreFeatures

type Lib = typeof TerraDrawLib

export interface DrawSignature {
  Args: {
    /** The value that `<MeridianMap>` yields. */
    map: MapApi
    /**
     * `static` (default: no drawing), `select` (move and edit), `point`, `linestring`,
     * `polygon`, `rectangle`, `circle` or `freehand`.
     */
    mode?: string
    /**
     * The features to show. When a new array comes, the component compares it with the features
     * on the map by `id`: it adds new ids, updates changed ids and removes missing ids. It does
     * not touch the feature that the user draws. A feature without an `id` is always added.
     */
    features?: DrawFeature[]
    /** Makes the terra-draw modes. Default: all the modes in the `@mode` list. */
    modes?: (lib: Lib) => ConstructorParameters<Lib['TerraDraw']>[0]['modes']
    /** All features, after the user or the code changes them. */
    onChange?: (features: DrawFeature[]) => void
    /** The user completed one feature. */
    onFinish?: (feature: DrawFeature) => void
    onSelect?: (feature: DrawFeature) => void
    onDeselect?: () => void
    /** Gets the `TerraDraw` instance after it starts. */
    onReady?: (draw: TerraDraw) => void
  }
  Blocks: {
    default: [
      draw: {
        /** The `TerraDraw` instance, for imperative calls. `undefined` until it loads. */
        instance: TerraDraw | undefined
        mode: string
        clear: () => void
        /** Removes the features with these ids. */
        remove: (ids: (string | number)[]) => void
      },
    ]
  }
}

// terra-draw has guidance features (midpoints, selection points, closing points) in its store.
const GUIDANCE = ['midPoint', 'selectionPoint', 'closingPoint', 'snappingPoint', 'coordinatePoint']
const isUserFeature = (feature: DrawFeature) => !GUIDANCE.some(key => feature.properties[key])

// `selected` and `currentlyDrawing` are local state of one terra-draw, not part of a feature.
const LOCAL = ['selected', 'currentlyDrawing']
const shared = (feature: DrawFeature) =>
  Object.entries(feature.properties)
    .filter(([key, value]) => !LOCAL.includes(key) && value !== undefined)
    .sort(([a], [b]) => (a < b ? -1 : 1))
const same = (shown: DrawFeature, next: DrawFeature) =>
  JSON.stringify(next.geometry) === JSON.stringify(shown.geometry) &&
  JSON.stringify(shared(next)) === JSON.stringify(shared(shown))

/**
 * Draw and edit tools for a Meridian map, on terra-draw. The component loads `terra-draw` and
 * `terra-draw-maplibre-gl-adapter` with a dynamic import.
 */
export default class Draw extends Component<DrawSignature> {
  @tracked private draw?: TerraDraw
  private shown?: DrawFeature[]
  /** The last `@features` that terra-draw got. The consumer can store `shown` later, or never. */
  private seen?: DrawFeature[]
  private epoch = this.args.map.context.styleEpoch
  private pending = false
  /** The features of a terra-draw that is stopped until the new style loads. */
  private paused?: DrawFeature[]
  /** `true` when terra-draw loaded before the style, so that `onReady` must wait. */
  private late = false

  // A new style drops the sources and layers of terra-draw, and terra-draw fails when they
  // are gone. So stop it while they exist, and keep its features for the start after the load.
  private pause = () => {
    const draw = this.draw
    if (!draw?.enabled) return
    this.paused = draw.getSnapshot().filter(isUserFeature)
    draw.stop()
  }

  constructor(owner: unknown, args: DrawSignature['Args']) {
    super(owner as never, args)
    const token = waiter.beginAsync()
    void this.start().finally(() => waiter.endAsync(token))
  }

  private async start() {
    const [lib, adapter] = await Promise.all([
      import('terra-draw'),
      import('terra-draw-maplibre-gl-adapter'),
    ])
    const { map } = this.args
    if (this.isDestroying || !map.context.alive) return
    const draw = new lib.TerraDraw({
      adapter: new adapter.TerraDrawMapLibreGLAdapter({ map: map.instance }),
      modes: this.args.modes?.(lib) ?? defaultModes(lib),
    })
    // A style that loads now refuses the sources of terra-draw. `sync` starts it after the load.
    if (map.context.ready) draw.start()
    else this.paused = []
    draw.on('finish', id => {
      const feature = draw.getSnapshotFeature(id)
      if (feature) this.args.onFinish?.(feature)
    })
    draw.on('select', id => {
      const feature = draw.getSnapshotFeature(id)
      if (feature) this.args.onSelect?.(feature)
    })
    draw.on('deselect', () => this.args.onDeselect?.())
    // `change` fires for each pointer move while the user draws, so send one snapshot for
    // each turn of the event loop.
    draw.on('change', () => {
      if (this.pending || !this.args.onChange) return
      this.pending = true
      const token = waiter.beginAsync()
      setTimeout(() => {
        this.pending = false
        waiter.endAsync(token)
        if (!this.isDestroying && draw.enabled) this.emit(draw)
      })
    })
    map.context.beforeStyleChange.add(this.pause)
    map.context.beforeRemove.add(this.stop)
    this.draw = draw
    if (draw.enabled) this.args.onReady?.(draw)
    else this.late = true
  }

  private emit(draw: TerraDraw) {
    const features = draw.getSnapshot().filter(isUserFeature)
    // The consumer usually stores this array and passes it back as `@features`.
    this.shown = features
    this.args.onChange?.(features)
  }

  // Not in the render that calls `sync`: the consumer can set state in `onReady`.
  private announce(draw: TerraDraw) {
    this.late = false
    void Promise.resolve().then(() => {
      if (!this.isDestroying) this.args.onReady?.(draw)
    })
  }

  // terra-draw refuses each change while it is stopped, so change the features that it gets back.
  // `@features` is now older than they are, also when the consumer does not store the new list.
  private keep(paused: DrawFeature[]) {
    const { features } = this.args
    this.paused = paused
    this.shown = this.seen = features
    this.args.onChange?.(paused)
    if (this.args.features !== features) this.shown = this.seen = paused
  }

  // The features that terra-draw gets after the load. A new `@features` that came during the load
  // replaces the paused ones, but not the shape that the user draws. `update` has the same rules.
  private get coming(): DrawFeature[] {
    const { features } = this.args
    const paused = this.paused ?? []
    if (!features || features === this.shown || features === this.seen) return paused
    const drawn = paused.filter(f => f.properties.currentlyDrawing)
    const ids = new Set(drawn.map(f => f.id))
    return [...drawn, ...features.filter(f => !ids.has(f.id)).map(clean)]
  }

  private sync = (): undefined => {
    const draw = this.draw
    const mode = this.args.mode ?? 'static'
    const features = this.args.features
    const { context } = this.args.map
    const epoch = context.styleEpoch
    if (!draw || !context.ready) return
    if (epoch !== this.epoch) this.resume(draw, epoch)
    if (draw.enabled) this.follow(draw, mode, features)
    return
  }

  // The new style has loaded. `pause` stopped terra-draw before the old style went away.
  private resume(draw: TerraDraw, epoch: number) {
    this.epoch = epoch
    if (!draw.enabled) draw.start()
    if (this.paused) draw.addFeatures(this.paused)
    this.paused = undefined
    if (this.late) this.announce(draw)
  }

  private follow(draw: TerraDraw, mode: string, features: DrawFeature[] | undefined) {
    this.seen = features
    if (features && features !== this.shown) {
      this.shown = features
      update(draw, features)
    }
    if (draw.getMode() !== mode) draw.setMode(mode)
  }

  // Also before `map.remove()`: terra-draw draws on a later frame, and fails on a removed map.
  private stop = () => {
    if (this.draw?.enabled) this.draw.stop()
  }

  private clear = () => {
    if (this.paused) this.keep([])
    else this.draw?.clear()
  }

  private remove = (ids: (string | number)[]) => {
    if (this.paused) this.keep(this.coming.filter(feature => !ids.includes(feature.id!)))
    else this.draw?.removeFeatures(ids)
  }

  private get mode() {
    return this.args.mode ?? 'static'
  }

  override willDestroy() {
    super.willDestroy()
    const { context } = this.args.map
    context.beforeStyleChange.delete(this.pause)
    context.beforeRemove.delete(this.stop)
    if (context.alive) this.stop()
  }

  <template>
    {{(this.sync)}}
    {{yield (hash instance=this.draw mode=this.mode clear=this.clear remove=this.remove)}}
  </template>
}

// A copy of a feature with no local state of another terra-draw.
const clean = (feature: DrawFeature): DrawFeature =>
  structuredClone({ ...feature, properties: Object.fromEntries(shared(feature)) })

const findShown = (current: Map<DrawFeature['id'], DrawFeature>, { id }: DrawFeature) =>
  id === undefined ? undefined : current.get(id)

// Changes the features on the map by id. `clear()` would also stop the shape that the user draws.
function update(draw: TerraDraw, features: DrawFeature[]) {
  const current = new Map(
    draw
      .getSnapshot()
      .filter(isUserFeature)
      .map(f => [f.id, f]),
  )
  const kept = new Set<unknown>()
  const added: DrawFeature[] = []
  for (const feature of features) {
    const shown = findShown(current, feature)
    if (shown) {
      kept.add(shown.id)
      if (shown.properties.currentlyDrawing || same(shown, feature)) continue
      draw.removeFeatures([shown.id!])
    }
    added.push(clean(feature))
  }
  const removed = [...current.values()]
    .filter(f => !kept.has(f.id) && !f.properties.currentlyDrawing)
    .map(f => f.id!)
  if (removed.length) draw.removeFeatures(removed)
  if (added.length) draw.addFeatures(added)
}

function defaultModes(lib: Lib) {
  const editable = {
    feature: {
      draggable: true,
      coordinates: { midpoints: true, draggable: true, deletable: true },
    },
  }
  return [
    new lib.TerraDrawSelectMode({
      flags: {
        point: { feature: { draggable: true } },
        linestring: editable,
        polygon: editable,
        freehand: editable,
        rectangle: { feature: { draggable: true, coordinates: { resizable: 'opposite' } } },
        circle: { feature: { draggable: true, coordinates: { resizable: 'center' } } },
      },
    }),
    new lib.TerraDrawPointMode(),
    new lib.TerraDrawLineStringMode(),
    new lib.TerraDrawPolygonMode(),
    new lib.TerraDrawRectangleMode(),
    new lib.TerraDrawCircleMode(),
    new lib.TerraDrawFreehandMode(),
  ]
}
