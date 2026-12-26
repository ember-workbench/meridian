import Component from '@glimmer/component'
import { hash } from '@ember/helper'
import type { WithBoundArgs } from '@glint/template'
import type * as GeoJSON from 'geojson'
import type { GeoJSONSource, SourceSpecification } from 'maplibre-gl'
import { sameJson, uniqueId, type MapContext } from '../context.ts'
import Layer from './layer.gts'

// The arguments that go into the source specification.
const SPEC_ARGS = [
  'type',
  'data',
  'url',
  'tiles',
  'tileSize',
  'attribution',
  'minzoom',
  'maxzoom',
  'bounds',
  'scheme',
  'encoding',
  'promoteId',
  'generateId',
  'lineMetrics',
  'tolerance',
  'buffer',
  'cluster',
  'clusterRadius',
  'clusterMaxZoom',
  'clusterMinPoints',
  'clusterProperties',
  'coordinates',
  'urls',
] as const

type SpecArg = (typeof SPEC_ARGS)[number]

export interface SourceSignature {
  Args: {
    ctx: MapContext
    /** Default: a unique id. */
    id?: string
    /** A full source specification. The named arguments replace its fields. */
    spec?: SourceSpecification
    type?: SourceSpecification['type']
    /** GeoJSON, or the URL of GeoJSON. A change calls `setData`. */
    data?: GeoJSON.GeoJSON | string
    /** A TileJSON URL, or a `pmtiles://` URL. */
    url?: string
    tiles?: string[]
    tileSize?: number
    attribution?: string
    minzoom?: number
    maxzoom?: number
    bounds?: [number, number, number, number]
    scheme?: 'xyz' | 'tms'
    encoding?: 'terrarium' | 'mapbox' | 'custom'
    promoteId?: string | Record<string, string>
    generateId?: boolean
    lineMetrics?: boolean
    tolerance?: number
    buffer?: number
    cluster?: boolean
    clusterRadius?: number
    clusterMaxZoom?: number
    clusterMinPoints?: number
    clusterProperties?: unknown
    /** For an `image` or `video` source. */
    coordinates?: [[number, number], [number, number], [number, number], [number, number]]
    urls?: string[]
  }
  Blocks: {
    default: [source: { id: string; Layer: WithBoundArgs<typeof Layer, 'ctx' | 'source'> }]
  }
}

type Spec = Record<string, unknown> & { type?: string }

/**
 * A source of the map. It is on the map while the component is in the template. Its block
 * yields `Layer` with the source already set.
 */
export default class Source extends Component<SourceSignature> {
  readonly id = this.args.id ?? uniqueId('source')
  private applied?: Spec

  private spec(): Spec {
    const spec: Spec = { ...(this.args.spec as Spec | undefined) }
    for (const name of SPEC_ARGS) {
      const value = this.args[name as SpecArg]
      if (value !== undefined) (spec as Record<string, unknown>)[name] = value
    }
    return spec
  }

  private sync = (): undefined => {
    const { ctx } = this.args
    // Read: after a style load, the source is not on the map.
    void ctx.styleEpoch
    const spec = this.spec()
    if (!ctx.ready) return
    const { map } = ctx
    const source = map.getSource(this.id)
    if (!source) {
      map.addSource(this.id, spec as unknown as SourceSpecification)
      this.applied = spec
      return
    }
    const before = this.applied ?? {}
    this.applied = spec
    if (spec.type === 'geojson') updateGeojson(source as GeoJSONSource, spec, before)
    else updateOther(source, spec, before)
    return
  }

  override willDestroy() {
    super.willDestroy()
    const { ctx } = this.args
    // The map can be gone already: `map.remove()` drops each source.
    if (!ctx.alive || !ctx.map.style || !ctx.map.getSource(this.id)) return
    // MapLibre refuses to remove a source that a layer uses.
    for (const layer of ctx.map.getStyle().layers) {
      if ('source' in layer && layer.source === this.id) ctx.map.removeLayer(layer.id)
    }
    ctx.map.removeSource(this.id)
  }

  <template>
    {{(this.sync)}}
    {{yield (hash id=this.id Layer=(component Layer ctx=@ctx source=this.id))}}
  </template>
}

function updateGeojson(source: GeoJSONSource, spec: Spec, before: Spec) {
  // Identity first: a large FeatureCollection is costly to serialize.
  if (spec.data !== before.data) source.setData(spec.data as GeoJSON.GeoJSON)
  if (
    spec.cluster !== before.cluster ||
    spec.clusterRadius !== before.clusterRadius ||
    spec.clusterMaxZoom !== before.clusterMaxZoom
  ) {
    source.setClusterOptions({
      cluster: spec.cluster as boolean,
      clusterRadius: spec.clusterRadius as number,
      clusterMaxZoom: spec.clusterMaxZoom as number,
    })
  }
}

interface UpdatableSource {
  setTiles?: (tiles: string[]) => void
  setUrl?: (url: string) => void
  setCoordinates?: (coordinates: unknown) => void
  updateImage?: (options: { url: string; coordinates?: unknown }) => void
}

function updateOther(source: unknown, spec: Spec, before: Spec) {
  const target = source as UpdatableSource
  if (!sameJson(spec.tiles, before.tiles) && spec.tiles) target.setTiles?.(spec.tiles as string[])
  if (spec.url !== before.url && typeof spec.url === 'string') {
    if (spec.type === 'image')
      target.updateImage?.({ url: spec.url, coordinates: spec.coordinates })
    else target.setUrl?.(spec.url)
  } else if (!sameJson(spec.coordinates, before.coordinates) && spec.coordinates) {
    target.setCoordinates?.(spec.coordinates)
  }
}
