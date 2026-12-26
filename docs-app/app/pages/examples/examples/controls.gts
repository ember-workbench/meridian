import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { fn, hash } from '@ember/helper'
import type { TOC } from '@ember/component/template-only'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle } from 'docs-app/lib/demo'
import CITIES, { type City } from '../data/cities.ts'

// In the test suite of this guide, `demoStyle` gives an empty style.
const MAP_STYLE = demoStyle('https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json')

const ICON = `M20.2,15.7L20.2,15.7c1.1-1.6,1.8-3.6,1.8-5.7c0-5.6-4.5-10-10-10S2,4.5,2,10c0,2,0.6,3.9,1.6,5.4c0,0.1,0.1,0.2,0.2,0.3
  c0,0,0.1,0.1,0.1,0.2c0.2,0.3,0.4,0.6,0.7,0.9c2.6,3.1,7.4,7.6,7.4,7.6s4.8-4.5,7.4-7.5c0.2-0.3,0.5-0.6,0.7-0.9
  C20.1,15.8,20.2,15.8,20.2,15.7z`

const Pin: TOC<{ Args: { size?: number } }> = <template>
  <svg
    height={{if @size @size 20}}
    viewBox="0 0 24 24"
    style="cursor: pointer; fill: #d00; stroke: none"
    aria-hidden="true"
  >
    <path d={{ICON}} />
  </svg>
</template>

const wikipedia = (city: City) =>
  `https://en.wikipedia.org/w/index.php?title=Special:Search&search=${encodeURIComponent(`${city.city}, ${city.state}`)}`

export default class Controls extends Component {
  @tracked popupInfo: City | null = null

  // A click on a marker with `@onClick` is not a click on the map, so the new popup stays open.
  onMarkerClick = (city: City) => (this.popupInfo = city)

  onClose = () => (this.popupInfo = null)

  <template>
    <MeridianMap
      @initialViewState={{hash latitude=40 longitude=-100 zoom=3.5 bearing=0 pitch=0}}
      @mapStyle={{MAP_STYLE}}
      as |map|
    >
      <map.GeolocateControl @position="top-left" />
      <map.FullscreenControl @position="top-left" />
      <map.NavigationControl @position="top-left" />
      <map.ScaleControl />

      {{#each CITIES as |city|}}
        <map.Marker @lngLat={{city}} @anchor="bottom" @onClick={{fn this.onMarkerClick city}}>
          <Pin />
        </map.Marker>
      {{/each}}

      {{#if this.popupInfo}}
        <map.Popup @anchor="top" @lngLat={{this.popupInfo}} @onClose={{this.onClose}}>
          <div>
            {{this.popupInfo.city}},
            {{this.popupInfo.state}}
            |
            <a target="_new" href={{wikipedia this.popupInfo}}>Wikipedia</a>
          </div>
          <div>Population: {{this.popupInfo.population}}</div>
        </map.Popup>
      {{/if}}
    </MeridianMap>
  </template>
}
