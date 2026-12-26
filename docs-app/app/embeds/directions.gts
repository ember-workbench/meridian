import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import { defineMeridian, type TravelMode } from '@meridian-ts/core'
import {
  DirectionsSteps,
  formatDistance,
  formatDuration,
  MeridianMap,
  query,
} from '@meridian-ts/ember'
import { valhalla } from '@meridian-ts/valhalla'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { KEYLESS } from 'docs-app/pages/providers/recorded'
import { Label, NativeSelect } from '@ember-joinery/ember'

// `KEYLESS.valhalla` is `{}` in the browser, so the example calls the public demo server.
const meridian = defineMeridian({ routing: valhalla(KEYLESS.valhalla) })

// Robson Square and Science World, in Vancouver.
const FROM = { lat: 49.2827, lng: -123.1207 }
const TO = { lat: 49.2755, lng: -123.1005 }
const MODES: TravelMode[] = ['bike', 'walk', 'drive']
const LINE = { 'line-color': '#2563eb', 'line-width': 5, 'line-opacity': 0.85 }

export default class DirectionsEmbed extends Component {
  @tracked mode: TravelMode = 'bike'

  // A change of the mode aborts the request in flight, and starts a new one.
  routes = query(this, {
    args: () => [this.mode],
    run: ([mode], signal) => meridian.routing.directions([FROM, TO], { mode, signal }),
  })

  get route() {
    return this.routes.value?.[0]
  }

  setMode = (event: Event) => (this.mode = (event.target as HTMLSelectElement).value as TravelMode)
  isMode = (mode: TravelMode) => mode === this.mode

  <template>
    <div class="embed__body">
      {{! A keyboard user can scroll the list, so it has a tab stop and a name. }}
      <section class="embed__side" tabindex="0" aria-label="Route">
        <p><strong>Robson Square to Science World</strong></p>
        <Label>Mode
          <NativeSelect @size="sm" {{on "change" this.setMode}} as |s|>
            {{#each MODES as |mode|}}
              <s.Option @value={{mode}} selected={{this.isMode mode}}>{{mode}}</s.Option>
            {{/each}}
          </NativeSelect>
        </Label>
        {{#if this.routes.error}}
          <p role="alert">The provider gave no route. Try again later.</p>
        {{else if this.route}}
          <p role="status">{{formatDistance this.route.distance}},
            {{formatDuration this.route.duration}}</p>
          <DirectionsSteps @route={{this.route}} />
        {{else}}
          <p role="status">Loading…</p>
        {{/if}}
      </section>
      <MeridianMap
        class="embed__map"
        @mapStyle={{MAP_STYLE}}
        @initialViewState={{hash lng=-123.111 lat=49.279 zoom=13}}
        as |map|
      >
        {{#if this.route}}
          <map.Source @type="geojson" @data={{this.route.geometry}} as |source|>
            <source.Layer
              @type="line"
              @paint={{LINE}}
              @layout={{hash line-join="round" line-cap="round"}}
            />
          </map.Source>
        {{/if}}
        <map.Marker @lngLat={{FROM}} />
        <map.Marker @lngLat={{TO}} @color="#b42318" />
      </MeridianMap>
    </div>
  </template>
}
