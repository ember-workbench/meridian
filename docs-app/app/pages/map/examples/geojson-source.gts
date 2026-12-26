import { hash } from '@ember/helper'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

const ZONE = {
  type: 'Feature' as const,
  properties: { name: 'Downtown' },
  geometry: {
    type: 'Polygon' as const,
    coordinates: [
      [
        [-123.137, 49.275],
        [-123.118, 49.293],
        [-123.1, 49.287],
        [-123.11, 49.272],
        [-123.137, 49.275],
      ],
    ],
  },
}

<template>
  <MeridianMap
    @mapStyle={{MAP_STYLE}}
    @initialViewState={{hash lng=-123.12 lat=49.282 zoom=12.5}}
    as |map|
  >
    <map.Source @id="zone" @type="geojson" @data={{ZONE}} as |source|>
      <source.Layer @type="fill" @paint={{hash fill-color="#8ab4f8" fill-opacity=0.2}} />
      <source.Layer @type="line" @paint={{hash line-color="#8ab4f8" line-width=3}} />
    </map.Source>
    {{! A layer outside the block of the source gets the source id. }}
    <map.Layer
      @type="circle"
      @source="zone"
      @paint={{hash circle-radius=5 circle-color="#ffffff" circle-stroke-width=2}}
    />
  </MeridianMap>
</template>
