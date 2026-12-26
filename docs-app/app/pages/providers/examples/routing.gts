import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import type * as GeoJSON from 'geojson'
import { defineMeridian, type TravelMode } from '@meridian-ts/core'
import { formatDistance, formatDuration, MeridianMap, query } from '@meridian-ts/ember'
import { valhalla } from '@meridian-ts/valhalla'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { KEYLESS } from 'docs-app/pages/providers/recorded'
import { Label, NativeSelect } from '@ember-joinery/ember'

// `KEYLESS.valhalla` is `{}` in the browser, so the example calls the public demo server.
const meridian = defineMeridian({ routing: valhalla(KEYLESS.valhalla) })

const START = { lat: 49.2827, lng: -123.1207 }
const END = { lat: 49.2755, lng: -123.1005 }
const MODES: TravelMode[] = ['bike', 'walk', 'drive']

export default class RoutingExample extends Component {
  @tracked mode: TravelMode = 'bike'

  routes = query(this, {
    args: () => [this.mode],
    run: ([mode], signal) => meridian.routing.directions([START, END], { mode, signal }),
  })

  reach = query(this, {
    args: () => [this.mode],
    run: ([mode], signal) => meridian.routing.isochrone(START, { mode, minutes: [5], signal }),
  })

  get route() {
    return this.routes.value?.[0]
  }

  // An isochrone is a GeoJSON feature, so a list of them is the content of a collection.
  get area(): GeoJSON.FeatureCollection {
    return { type: 'FeatureCollection', features: this.reach.value ?? [] }
  }

  setMode = (event: Event) => (this.mode = (event.target as HTMLSelectElement).value as TravelMode)
  isMode = (mode: TravelMode) => mode === this.mode

  <template>
    <div class="panel">
      <Label>Mode
        <NativeSelect @size="sm" {{on "change" this.setMode}} as |s|>
          {{#each MODES as |mode|}}
            <s.Option @value={{mode}} selected={{this.isMode mode}}>{{mode}}</s.Option>
          {{/each}}
        </NativeSelect>
      </Label>
      <span role="status">
        {{#if this.route}}
          {{formatDistance this.route.distance}},
          {{formatDuration this.route.duration}}
        {{else if this.routes.error}}
          The provider gave an error.
        {{else}}
          Loading…
        {{/if}}
      </span>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.111 lat=49.279 zoom=13.5}}
      as |map|
    >
      <map.Source @type="geojson" @data={{this.area}} as |source|>
        <source.Layer @type="fill" @paint={{hash fill-color="#2563eb" fill-opacity=0.15}} />
      </map.Source>
      {{#if this.route}}
        <map.Source @type="geojson" @data={{this.route.geometry}} as |source|>
          <source.Layer
            @type="line"
            @paint={{hash line-color="#2563eb" line-width=5}}
            @layout={{hash line-join="round" line-cap="round"}}
          />
        </map.Source>
      {{/if}}
      <map.Marker @lngLat={{START}} />
      <map.Marker @lngLat={{END}} />
    </MeridianMap>
  </template>
}
