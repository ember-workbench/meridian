import { on } from '@ember/modifier'
import { fn, hash } from '@ember/helper'
import { htmlSafe } from '@ember/template'
import { Button } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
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

const CLUSTER = htmlSafe(
  'min-width: 32px; height: 32px; font: 600 13px system-ui; color: #ffffff; background: #1d4ed8; border: 2px solid #ffffff; border-radius: 16px; cursor: pointer',
)
const POINT = htmlSafe(
  'width: 12px; height: 12px; background: #be123c; border: 2px solid #ffffff; border-radius: 50%',
)

<template>
  <MeridianMap
    @mapStyle={{MAP_STYLE}}
    @initialViewState={{hash lng=-123.1 lat=49.25 zoom=9.5}}
    as |map|
  >
    <map.Cluster @data={{STOPS}} @radius={{60}} as |cluster|>
      {{#each cluster.clusters key="id" as |item|}}
        <map.Marker @lngLat={{item.location}}>
          <Button
            type="button"
            style={{CLUSTER}}
            aria-label="Open the cluster of {{item.count}} stops"
            {{on "click" (fn cluster.expand item)}}
          >{{item.count}}</Button>
        </map.Marker>
      {{/each}}
      {{#each cluster.points as |point|}}
        <map.Marker @lngLat={{point.location}}>
          <div style={{POINT}} title={{name point.properties}}></div>
        </map.Marker>
      {{/each}}
    </map.Cluster>
  </MeridianMap>
</template>

const name = (properties: Record<string, unknown>) => String(properties.name)
