import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import type * as GeoJSON from 'geojson'
import type { MapMouseEvent } from 'maplibre-gl'
import { defineMeridian, type LatLng } from '@meridian-ts/core'
import { MeridianMap, query } from '@meridian-ts/ember'
import { valhalla } from '@meridian-ts/valhalla'
import { MAP_STYLE, recordMap } from 'docs-app/lib/demo'
import { KEYLESS } from 'docs-app/pages/providers/recorded'

// `KEYLESS.valhalla` is `{}` in the browser, so the example calls the public demo server.
const meridian = defineMeridian({ routing: valhalla(KEYLESS.valhalla) })

const MINUTES = [5, 10, 15]
// The areas lie one on the other, so the nearest area has the strongest colour.
const FILL = { 'fill-color': '#5b9bff', 'fill-opacity': 0.18 }
const EDGE = { 'line-color': '#8ab4f8', 'line-width': 1.5 }

export default class IsochroneEmbed extends Component {
  // Robson Square, in Vancouver.
  @tracked point: LatLng = { lat: 49.2827, lng: -123.1207 }

  // One request for each point. A new click aborts the request in flight.
  areas = query(this, {
    args: () => [this.point],
    run: ([point], signal) =>
      meridian.routing.isochrone(point, { mode: 'walk', minutes: MINUTES, signal }),
  })

  // An isochrone is a GeoJSON feature, so a list of them is the content of a collection.
  get data(): GeoJSON.FeatureCollection {
    return { type: 'FeatureCollection', features: this.areas.value ?? [] }
  }

  get status(): string {
    const { value } = this.areas
    if (!value || this.areas.isLoading) return 'Loading…'
    const { lat, lng } = this.point
    return `${value.length} areas from ${lat.toFixed(4)}, ${lng.toFixed(4)}.`
  }

  click = (event: MapMouseEvent) => (this.point = { lat: event.lngLat.lat, lng: event.lngLat.lng })

  <template>
    <div class="embed__bar">
      <span>On foot. Click the map to move the point.</span>
      <ul class="embed__legend" aria-label="Travel time">
        {{#each MINUTES as |minutes|}}
          <li>{{minutes}} min</li>
        {{/each}}
      </ul>
      {{#if this.areas.error}}
        <span role="alert">The provider gave no answer. Click the map again.</span>
      {{else}}
        <span role="status">{{this.status}}</span>
      {{/if}}
    </div>
    <MeridianMap
      class="embed__map"
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=this.point.lng lat=this.point.lat zoom=13}}
      @cursor="crosshair"
      @onClick={{this.click}}
      @onLoad={{recordMap}}
      as |map|
    >
      <map.Source @type="geojson" @data={{this.data}} as |source|>
        <source.Layer @type="fill" @paint={{FILL}} />
        <source.Layer @type="line" @paint={{EDGE}} />
      </map.Source>
      <map.Marker @lngLat={{this.point}} />
    </MeridianMap>
  </template>
}
