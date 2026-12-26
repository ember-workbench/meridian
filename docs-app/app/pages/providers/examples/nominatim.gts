import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { Form } from '@ember-formwright/ember'
import type { Map as MapLibreMap } from 'maplibre-gl'
import { defineMeridian, type Place } from '@meridian-ts/core'
import { MeridianMap } from '@meridian-ts/ember'
import { nominatim } from '@meridian-ts/nominatim'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { KEYLESS } from 'docs-app/pages/providers/recorded'

// `KEYLESS.nominatim` is `{}` in the browser, so the example calls the public server.
const meridian = defineMeridian({ geocoding: nominatim(KEYLESS.nominatim) })

export default class NominatimExample extends Component {
  @tracked places: Place[] = []
  @tracked message = ''
  map?: MapLibreMap

  onLoad = (map: MapLibreMap) => (this.map = map)

  // The usage policy does not permit a request for each key that the user presses. The request
  // starts when the user submits the form.
  // The form writes the text to this model, and gives the model to `search`.
  query = { text: 'Stanley Park, Vancouver' }

  search = async ({ text }: { text: string }) => {
    try {
      this.places = await meridian.geocoding.forward(text, { limit: 3 })
      this.message = this.places[0]?.label ?? 'No place'
      const bbox = this.places[0]?.bbox
      if (bbox) this.map?.fitBounds(bbox, { padding: 40 })
    } catch (error) {
      this.message = String(error)
    }
  }

  <template>
    <Form class="panel" @model={{this.query}} @onSubmit={{this.search}} as |f|>
      <f.Field @for="text" @label="Place" />
      <f.Submit>Search</f.Submit>
      <span role="status">{{this.message}}</span>
    </Form>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.12 lat=49.28 zoom=11}}
      @onLoad={{this.onLoad}}
      as |map|
    >
      {{#each this.places as |place|}}
        <map.Marker @lngLat={{place.location}} />
      {{/each}}
    </MeridianMap>
  </template>
}
