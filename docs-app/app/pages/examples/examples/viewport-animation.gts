import Component from '@glimmer/component'
import { hash } from '@ember/helper'
import type { Map as MapLibreMap } from 'maplibre-gl'
import { Label, RadioGroup } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle } from 'docs-app/lib/demo'
import CITIES from '../data/cities.ts'

// In the test suite of this guide, `demoStyle` gives an empty style.
const MAP_STYLE = demoStyle('https://basemaps.cartocdn.com/gl/positron-gl-style/style.json')

const CALIFORNIA = CITIES.filter(city => city.state === 'California')

// The map starts at this city.
const START = 'San Francisco'

export default class ViewportAnimation extends Component {
  map?: MapLibreMap

  onLoad = (map: MapLibreMap) => (this.map = map)

  onSelectCity = (name: string) => {
    const city = CALIFORNIA.find(c => c.city === name)
    if (city) this.map?.flyTo({ center: [city.longitude, city.latitude], duration: 2000 })
  }

  <template>
    <RadioGroup
      class="panel"
      aria-label="City"
      @defaultValue={{START}}
      @onValueChange={{this.onSelectCity}}
      as |group|
    >
      {{#each CALIFORNIA as |city|}}
        <Label>
          <group.Item @value={{city.city}} />
          {{city.city}}
        </Label>
      {{/each}}
    </RadioGroup>
    <MeridianMap
      @initialViewState={{hash latitude=37.7751 longitude=-122.4193 zoom=11 bearing=0 pitch=0}}
      @mapStyle={{MAP_STYLE}}
      @onLoad={{this.onLoad}}
    />
  </template>
}
