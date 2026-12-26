import Component from '@glimmer/component'
import { cached, tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import { defineMeridian, type LatLng, type Place, type TravelMode } from '@meridian-ts/core'
import {
  DirectionsSteps,
  formatDistance,
  formatDuration,
  MeridianMap,
  PlaceAutocomplete,
} from '@meridian-ts/ember'
import { photon } from '@meridian-ts/photon'
import { valhalla } from '@meridian-ts/valhalla'
import { htmlSafe } from '@ember/template'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { KEYLESS } from 'docs-app/pages/providers/recorded'
import { Label, NativeSelect } from '@ember-joinery/ember'

// `KEYLESS` has `{}` in the browser, so the example calls the public Photon server and the
// public Valhalla demo server.
const meridian = defineMeridian({
  geocoding: photon(KEYLESS.photon),
  routing: valhalla(KEYLESS.valhalla),
})

const NEAR = { limit: 5, proximity: { lat: 49.28, lng: -123.12 } }
const MODES: TravelMode[] = ['bike', 'walk', 'drive']
const BOX = htmlSafe(
  'width: 17rem; max-height: 20rem; overflow: auto; padding: 0.6rem 0.8rem; border-radius: 8px; ' +
    'background: var(--meridian-surface); color: var(--meridian-text)',
)

export default class DirectionsAutocomplete extends Component {
  @tracked from: LatLng = { lat: 49.2827, lng: -123.1207 }
  @tracked to: LatLng = { lat: 49.2734, lng: -123.1038 }
  @tracked mode: TravelMode = 'bike'

  // The same array while the two ends are the same, so that the request does not run again.
  @cached
  get waypoints() {
    return [this.from, this.to]
  }

  setFrom = (place: Place) => (this.from = place.location)
  setTo = (place: Place) => (this.to = place.location)
  setMode = (event: Event) => (this.mode = (event.target as HTMLSelectElement).value as TravelMode)
  isMode = (mode: TravelMode) => mode === this.mode

  <template>
    <div class="panel" style="--meridian-width: 14rem">
      <Label for="directions-from">From</Label>
      <PlaceAutocomplete
        id="directions-from"
        @value="Robson Square"
        @provider={{meridian.geocoding}}
        @options={{NEAR}}
        @onSelect={{this.setFrom}}
      />
      <Label for="directions-to">To</Label>
      <PlaceAutocomplete
        id="directions-to"
        @value="Science World"
        @provider={{meridian.geocoding}}
        @options={{NEAR}}
        @onSelect={{this.setTo}}
      />
      <Label>Mode
        <NativeSelect @size="sm" {{on "change" this.setMode}} as |s|>
          {{#each MODES as |mode|}}
            <s.Option @value={{mode}} selected={{this.isMode mode}}>{{mode}}</s.Option>
          {{/each}}
        </NativeSelect>
      </Label>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.111 lat=49.279 zoom=13}}
      as |map|
    >
      <map.Marker @lngLat={{this.from}} />
      <map.Marker @lngLat={{this.to}} @color="#b42318" />
      <map.Directions
        @provider={{meridian.routing}}
        @waypoints={{this.waypoints}}
        @mode={{this.mode}}
        as |d|
      >
        {{! The block renders in the map element, so the HTML goes into a control. }}
        <map.Control @position="top-left">
          <div style={{BOX}}>
            {{#if d.route}}
              <p><strong>{{formatDistance d.route.distance}},
                  {{formatDuration d.route.duration}}</strong></p>
              <DirectionsSteps @route={{d.route}} />
            {{else if d.error}}
              <p role="alert">The provider gave no route.</p>
            {{else}}
              <p>Loading…</p>
            {{/if}}
          </div>
        </map.Control>
      </map.Directions>
    </MeridianMap>
  </template>
}
