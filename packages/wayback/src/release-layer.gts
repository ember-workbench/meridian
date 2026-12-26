import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { array } from '@ember/helper'
import { buildWaiter } from '@ember/test-waiters'
import type { ImageryRelease } from '@meridian-ts/core'
import type { MapApi } from '@meridian-ts/ember'

const waiter = buildWaiter('@meridian-ts/wayback:tiles')

let next = 0

export interface ReleaseLayerSignature {
  Args: {
    map: MapApi
    release: ImageryRelease
    /** Default: the first symbol layer of the style, so the labels stay on top. */
    beforeId?: string
    opacity?: number
  }
}

/**
 * The raster source and layer of one release. On a change, the old release stays below the
 * new one until the new tiles load, so the map does not flash.
 */
export default class ReleaseLayer extends Component<ReleaseLayerSignature> {
  private prefix = `meridian-wayback-${++next}`
  /** The old releases that stay until the tiles of the current release load. */
  private old: ImageryRelease[] = []
  private last?: ImageryRelease
  private token?: unknown
  @tracked private version = 0

  constructor(owner: unknown, args: ReleaseLayerSignature['Args']) {
    super(owner as never, args)
    const map = args.map.instance
    map.on('sourcedata', this.prune)
    map.on('idle', this.prune)
  }

  // A function, not a getter: it remembers the old release (the template calls it in each render).
  private layers = (): ImageryRelease[] => {
    void this.version
    const release = this.args.release
    if (this.last && this.last.id !== release.id) {
      this.old = [...this.old.filter(r => r.id !== release.id), this.last]
      this.token ??= waiter.beginAsync()
    }
    this.last = release
    return [...this.old, release]
  }

  private prune = () => {
    if (!this.old.length || !this.last) return
    const map = this.args.map.instance
    const id = this.sourceId(this.last)
    if (!map.getSource(id) || !map.isSourceLoaded(id)) return
    this.old = []
    this.version++
    this.done()
  }

  private done() {
    if (this.token !== undefined) waiter.endAsync(this.token)
    this.token = undefined
  }

  private sourceId = (release: ImageryRelease) => `${this.prefix}-${release.id}`

  private get beforeId(): string | undefined {
    if (this.args.beforeId !== undefined) return this.args.beforeId
    const { context, instance } = this.args.map
    void context.styleEpoch
    if (!context.ready) return undefined
    return instance.getStyle().layers.find(layer => layer.type === 'symbol')?.id
  }

  private get paint() {
    return { 'raster-opacity': this.args.opacity ?? 1 }
  }

  override willDestroy() {
    super.willDestroy()
    const map = this.args.map.instance
    map.off('sourcedata', this.prune)
    map.off('idle', this.prune)
    this.done()
  }

  <template>
    {{#each (this.layers) key="id" as |release|}}
      <@map.Source
        @id={{this.sourceId release}}
        @type="raster"
        @tiles={{array release.tiles}}
        @tileSize={{release.tileSize}}
        @maxzoom={{release.maxzoom}}
        @attribution={{release.attribution}}
        as |source|
      >
        <source.Layer
          @id={{this.sourceId release}}
          @type="raster"
          @beforeId={{this.beforeId}}
          @paint={{this.paint}}
        />
      </@map.Source>
    {{/each}}
  </template>
}
