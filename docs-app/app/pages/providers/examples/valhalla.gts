import { hash } from '@ember/helper'
import { defineMeridian } from '@meridian-ts/core'
import { formatDistance, formatDuration, MeridianMap } from '@meridian-ts/ember'
import { valhalla } from '@meridian-ts/valhalla'
import { htmlSafe } from '@ember/template'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { KEYLESS } from 'docs-app/pages/providers/recorded'

// `KEYLESS.valhalla` is `{}` in the browser, so the example calls the public demo server. For
// your own server: `valhalla({ url: 'https://valhalla.example.com' })`.
const meridian = defineMeridian({ routing: valhalla(KEYLESS.valhalla) })

const WAYPOINTS = [
  { lat: 49.2827, lng: -123.1207 },
  { lat: 49.2755, lng: -123.1005 },
]
const BOX = htmlSafe(
  'padding: 0.4rem 0.7rem; border-radius: 6px; background: #232427; color: #ededee',
)

<template>
  <MeridianMap
    @mapStyle={{MAP_STYLE}}
    @initialViewState={{hash lng=-123.111 lat=49.279 zoom=13.5}}
    as |map|
  >
    <map.Directions @provider={{meridian.routing}} @waypoints={{WAYPOINTS}} @mode="bike" as |d|>
      <map.Control @position="top-left">
        <div style={{BOX}} role="status">
          {{#if d.route}}
            {{formatDistance d.route.distance}},
            {{formatDuration d.route.duration}}
            by bicycle
          {{else if d.error}}
            The provider gave an error.
          {{else}}
            Loading…
          {{/if}}
        </div>
      </map.Control>
    </map.Directions>
    {{#each WAYPOINTS as |point|}}
      <map.Marker @lngLat={{point}} />
    {{/each}}
  </MeridianMap>
</template>
