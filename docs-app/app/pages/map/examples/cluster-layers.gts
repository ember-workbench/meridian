import Component from '@glimmer/component'
import { array, fn, hash } from '@ember/helper'
import type { MapLayerMouseEvent } from 'maplibre-gl'
import { MeridianMap, type ClusterSignature } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

// 300 points near Vancouver. The sequence is fixed, so each load shows the same clusters.
const STOPS = {
  type: 'FeatureCollection' as const,
  features: Array.from({ length: 300 }, (_, index) => ({
    type: 'Feature' as const,
    properties: { name: `Stop ${index + 1}` },
    geometry: {
      type: 'Point' as const,
      coordinates: [
        -123.1 + Math.sin(index * 12.9898) * 0.25,
        49.25 + Math.cos(index * 78.233) * 0.12,
      ],
    },
  })),
}

type ClusterApi = ClusterSignature['Blocks']['default'][0]

export default class ClusterLayers extends Component {
  // The layer event has the cluster id. `cluster.clusters` has the cluster with that id.
  expand = (cluster: ClusterApi, event: MapLayerMouseEvent) => {
    const id: unknown = event.features?.[0]?.properties.cluster_id
    const item = cluster.clusters.find(candidate => candidate.id === id)
    if (item) void cluster.expand(item)
  }

  <template>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.1 lat=49.25 zoom=9.5}}
      as |map|
    >
      <map.Cluster @data={{STOPS}} @radius={{50}} @maxZoom={{14}} as |cluster|>
        <cluster.Layer
          @type="circle"
          @filter={{array "has" "point_count"}}
          @paint={{hash
            circle-color="#1d4ed8"
            circle-radius=(array "step" (array "get" "point_count") 16 10 22 50 30)
            circle-stroke-width=2
            circle-stroke-color="#ffffff"
          }}
          @cursor="pointer"
          @onClick={{fn this.expand cluster}}
        />
        {{! The style must have the font of a symbol layer. This one is in the OpenFreeMap styles. }}
        <cluster.Layer
          @type="symbol"
          @filter={{array "has" "point_count"}}
          @layout={{hash
            text-field="{point_count_abbreviated}"
            text-size=13
            text-font=(array "Noto Sans Regular")
          }}
          @paint={{hash text-color="#ffffff"}}
        />
        <cluster.Layer
          @type="circle"
          @filter={{array "!" (array "has" "point_count")}}
          @paint={{hash
            circle-color="#be123c"
            circle-radius=5
            circle-stroke-width=1
            circle-stroke-color="#ffffff"
          }}
        />
      </map.Cluster>
    </MeridianMap>
  </template>
}
