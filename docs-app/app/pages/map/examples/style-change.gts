import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import { Label, NativeSelect } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle, STYLES } from 'docs-app/lib/demo'

type StyleName = keyof typeof STYLES

const ROUTE = {
  type: 'Feature' as const,
  properties: {},
  geometry: {
    type: 'LineString' as const,
    coordinates: [
      [-123.1413, 49.302],
      [-123.133, 49.292],
      [-123.111, 49.2888],
      [-123.1038, 49.2734],
    ],
  },
}

export default class StyleChange extends Component {
  @tracked name: StyleName = 'liberty'

  setName = (event: Event) => (this.name = (event.target as HTMLSelectElement).value as StyleName)

  // `demoStyle` gives the URL. In the test suite of this guide it gives an empty style.
  get style() {
    return demoStyle(STYLES[this.name])
  }

  <template>
    <div class="panel">
      <Label>
        Style
        <NativeSelect @size="sm" {{on "change" this.setName}} as |s|>
          <s.Option @value="liberty">Liberty</s.Option>
          <s.Option @value="bright">Bright</s.Option>
          <s.Option @value="positron">Positron</s.Option>
          <s.Option @value="dark">Dark</s.Option>
        </NativeSelect>
      </Label>
    </div>
    <MeridianMap
      @mapStyle={{this.style}}
      @initialViewState={{hash lng=-123.12 lat=49.288 zoom=12.5}}
      as |map|
    >
      <map.Source @type="geojson" @data={{ROUTE}} as |source|>
        <source.Layer @type="line" @paint={{hash line-color="#be123c" line-width=5}} />
      </map.Source>
    </MeridianMap>
  </template>
}
