import { hash } from '@ember/helper'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

// `MAP_STYLE` is "https://tiles.openfreemap.org/styles/dark".
<template>
  <MeridianMap
    @mapStyle={{MAP_STYLE}}
    @initialViewState={{hash lng=-123.12 lat=49.28 zoom=11}}
    as |map|
  >
    <map.Marker @lngLat={{hash lng=-123.1207 lat=49.2827}} />
    <map.NavigationControl @position="top-right" />
  </MeridianMap>
</template>
