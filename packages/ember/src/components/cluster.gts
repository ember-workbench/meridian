import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import type { WithBoundArgs } from '@glint/template'
import type * as GeoJSON from 'geojson'
import type { GeoJSONSource, MapSourceDataEvent } from 'maplibre-gl'
import type { LatLng } from '@meridian-ts/core'
import { uniqueId, type MapContext } from '../context.ts'
import Source from './source.gts'
import type Layer from './layer.gts'

export interface ClusterItem {
  /** The cluster id of MapLibre. */
  id: number
  location: LatLng
  /** The number of points in the cluster. */
  count: number
  /** `cluster`, `point_count`, and each value of `@clusterProperties`. */
  properties: NonNullable<GeoJSON.GeoJsonProperties>
}

export interface ClusterPoint {
  location: LatLng
  properties: NonNullable<GeoJSON.GeoJsonProperties>
  feature: GeoJSON.Feature
}

export interface ClusterSignature {
  Args: {
    ctx: MapContext
    id?: string
    /** Point features, or the URL of them. */
    data: GeoJSON.GeoJSON | string
    /** Pixels. Default 50. */
    radius?: number
    /** Above this zoom, no clusters. */
    maxZoom?: number
    minPoints?: number
    /** Aggregate values for each cluster. See `clusterProperties` of the MapLibre style spec. */
    properties?: unknown
  }
  Blocks: {
    default: [
      cluster: {
        id: string
        /** A layer of the cluster source. Use the `point_count` filter to select clusters. */
        Layer: WithBoundArgs<typeof Layer, 'ctx' | 'source'>
        /** The clusters in view. For markers. */
        clusters: ClusterItem[]
        /** The points in view that are in no cluster. For markers. */
        points: ClusterPoint[]
        /** Moves the camera to the zoom where the cluster opens. */
        expand: (cluster: ClusterItem) => Promise<void>
      },
    ]
  }
}

type ClusterPlace = Pick<ClusterPoint, 'location' | 'properties'>

const toCluster = ({ location, properties }: ClusterPlace): ClusterItem => ({
  id: properties.cluster_id as number,
  location,
  count: properties.point_count as number,
  properties,
})

/** The id of the feature, else its position and its properties. */
const pointKey = (feature: GeoJSON.Feature, { location, properties }: ClusterPlace) =>
  String(feature.id ?? `${location.lng},${location.lat},${JSON.stringify(properties)}`)

/**
 * Point clusters. A `geojson` source with `cluster: true`. Render the clusters with layers
 * (`cluster.Layer`), or with markers (`cluster.clusters` and `cluster.points`).
 */
export default class Cluster extends Component<ClusterSignature> {
  readonly id = this.args.id ?? uniqueId('cluster')
  @tracked clusters: ClusterItem[] = []
  @tracked points: ClusterPoint[] = []

  constructor(owner: unknown, args: ClusterSignature['Args']) {
    super(owner as never, args)
    const { map } = args.ctx
    map.on('moveend', this.refresh)
    map.on('sourcedata', this.onSourceData)
  }

  private onSourceData = (event: MapSourceDataEvent) => {
    if (event.sourceId === this.id && event.isSourceLoaded) this.refresh()
  }

  private refresh = () => {
    const { ctx } = this.args
    if (!ctx.alive || !ctx.map.getSource(this.id)) return
    const clusters = new Map<number, ClusterItem>()
    const points = new Map<string, ClusterPoint>()
    // A feature is in each tile that it touches, so remove the copies.
    for (const feature of ctx.map.querySourceFeatures(this.id)) {
      if (feature.geometry.type !== 'Point') continue
      const [lng, lat] = feature.geometry.coordinates as [number, number]
      const place = { location: { lat, lng }, properties: feature.properties ?? {} }
      if (place.properties.cluster) {
        const cluster = toCluster(place)
        clusters.set(cluster.id, cluster)
      } else {
        points.set(pointKey(feature, place), {
          ...place,
          feature: feature.toJSON() as GeoJSON.Feature,
        })
      }
    }
    this.clusters = [...clusters.values()]
    this.points = [...points.values()]
  }

  expand = async (cluster: ClusterItem) => {
    const { map } = this.args.ctx
    const source = map.getSource<GeoJSONSource>(this.id)
    if (!source) return
    const zoom = await source.getClusterExpansionZoom(cluster.id)
    map.easeTo({ center: [cluster.location.lng, cluster.location.lat], zoom })
  }

  override willDestroy() {
    super.willDestroy()
    const { ctx } = this.args
    if (!ctx.alive) return
    ctx.map.off('moveend', this.refresh)
    ctx.map.off('sourcedata', this.onSourceData)
  }

  // MapLibre loads the tiles of a source only when a layer uses it. This layer draws nothing;
  // it makes `clusters` and `points` work when the consumer renders markers only.
  private hidden = { 'circle-radius': 0, 'circle-opacity': 0 }

  <template>
    <Source
      @ctx={{@ctx}}
      @id={{this.id}}
      @type="geojson"
      @data={{@data}}
      @cluster={{true}}
      @clusterRadius={{@radius}}
      @clusterMaxZoom={{@maxZoom}}
      @clusterMinPoints={{@minPoints}}
      @clusterProperties={{@properties}}
      as |source|
    >
      <source.Layer @type="circle" @paint={{this.hidden}} />
      {{yield
        (hash
          id=this.id Layer=source.Layer clusters=this.clusters points=this.points expand=this.expand
        )
      }}
    </Source>
  </template>
}
