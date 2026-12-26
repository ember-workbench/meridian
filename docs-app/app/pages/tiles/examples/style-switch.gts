import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import { Label, NativeSelect } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle } from 'docs-app/lib/demo'

const STYLES = [
  { name: 'Liberty', url: 'https://tiles.openfreemap.org/styles/liberty' },
  { name: 'Bright', url: 'https://tiles.openfreemap.org/styles/bright' },
  { name: 'Positron', url: 'https://tiles.openfreemap.org/styles/positron' },
]

const SEAWALL = {
  type: 'Feature' as const,
  properties: {},
  geometry: {
    type: 'LineString' as const,
    coordinates: [
      [-123.1337, 49.2936],
      [-123.1227, 49.2997],
      [-123.1187, 49.3101],
      [-123.1396, 49.3141],
      [-123.1549, 49.3069],
      [-123.1524, 49.2954],
      [-123.1432, 49.2893],
    ],
  },
}

export default class StyleSwitch extends Component {
  @tracked url = STYLES[0]!.url

  choose = (event: Event) => (this.url = (event.target as HTMLSelectElement).value)

  // `demoStyle` gives the URL. In the test suite of the guide, it gives an empty style.
  get mapStyle() {
    return demoStyle(this.url)
  }

  <template>
    <div class="panel">
      <Label>Style
        <NativeSelect @size="sm" {{on "change" this.choose}} as |s|>
          {{#each STYLES as |item|}}
            <s.Option @value={{item.url}}>{{item.name}}</s.Option>
          {{/each}}
        </NativeSelect>
      </Label>
    </div>
    <MeridianMap
      @mapStyle={{this.mapStyle}}
      @initialViewState={{hash lng=-123.137 lat=49.301 zoom=12.5}}
      as |map|
    >
      {{! These stay in the template, so they are on the map with each style. }}
      <map.Source @type="geojson" @data={{SEAWALL}} as |source|>
        <source.Layer
          @type="line"
          @layout={{hash line-cap="round" line-join="round"}}
          @paint={{hash line-color="#b91c1c" line-width=4}}
        />
      </map.Source>
      <map.Marker @lngLat={{hash lng=-123.1337 lat=49.2936}} />
      <map.NavigationControl @position="top-right" />
    </MeridianMap>
  </template>
}
