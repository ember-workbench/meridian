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
  { name: 'Dark', url: 'https://tiles.openfreemap.org/styles/dark' },
]

export default class OpenFreeMap extends Component {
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
      <code>{{this.url}}</code>
    </div>
    <MeridianMap
      @mapStyle={{this.mapStyle}}
      @initialViewState={{hash lng=-123.12 lat=49.28 zoom=12}}
      as |map|
    >
      <map.NavigationControl @position="top-right" />
    </MeridianMap>
  </template>
}
