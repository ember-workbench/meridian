import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn, hash } from '@ember/helper'
import type { MapMouseEvent } from 'maplibre-gl'
import { defineMeridian, type LatLng } from '@meridian-ts/core'
import { DirectionsSteps, formatDistance, formatDuration, MeridianMap } from '@meridian-ts/ember'
import { valhalla } from '@meridian-ts/valhalla'
import { htmlSafe } from '@ember/template'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { KEYLESS } from 'docs-app/pages/providers/recorded'
import { Button } from '@ember-joinery/ember'

// `KEYLESS.valhalla` is `{}` in the browser, so the example calls the public demo server.
const meridian = defineMeridian({ routing: valhalla(KEYLESS.valhalla) })

const BOX = htmlSafe(
  'width: 17rem; max-height: 20rem; overflow: auto; padding: 0.6rem 0.8rem; border-radius: 8px; ' +
    'background: var(--meridian-surface); color: var(--meridian-text)',
)
const PAINT = { 'line-color': '#7c3aed', 'line-width': 6, 'line-opacity': 0.8 }

const isSelected = (selected: number, index: number) => (selected === index ? 'true' : 'false')
const number = (index: number) => index + 1

export default class DirectionsClicks extends Component {
  @tracked waypoints: LatLng[] = [
    { lat: 49.2827, lng: -123.1207 },
    { lat: 49.2755, lng: -123.1005 },
  ]

  // A new array for each change: the request runs again when the array changes.
  add = (event: MapMouseEvent) => {
    const { lat, lng } = event.lngLat
    this.waypoints = [...this.waypoints, { lat, lng }]
  }

  clear = () => (this.waypoints = [])

  <template>
    <div class="panel">
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.clear}}>Remove the
        waypoints</Button>
      <span role="status">
        {{this.waypoints.length}}
        waypoints. Click the map to add one.
      </span>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.111 lat=49.279 zoom=13}}
      @onClick={{this.add}}
      @cursor="crosshair"
      as |map|
    >
      {{#each this.waypoints as |point|}}
        <map.Marker @lngLat={{point}} />
      {{/each}}
      <map.Directions
        @provider={{meridian.routing}}
        @waypoints={{this.waypoints}}
        @mode="bike"
        @alternatives={{true}}
        @paint={{PAINT}}
        as |d|
      >
        <map.Control @position="top-left">
          {{#if d.route}}
            <div style={{BOX}}>
              {{#each d.routes as |route index|}}
                <Button
                  @variant="outline"
                  @size="sm"
                  type="button"
                  aria-pressed={{isSelected d.selectedIndex index}}
                  {{on "click" (fn d.select index)}}
                >
                  Route
                  {{number index}}:
                  {{formatDistance route.distance}},
                  {{formatDuration route.duration}}
                </Button>
              {{/each}}
              <DirectionsSteps @route={{d.route}} as |step|>
                {{step.instruction}}
                <br />
                <small>{{formatDistance step.distance}}, {{formatDuration step.duration}}</small>
              </DirectionsSteps>
            </div>
          {{/if}}
        </map.Control>
      </map.Directions>
    </MeridianMap>
  </template>
}
