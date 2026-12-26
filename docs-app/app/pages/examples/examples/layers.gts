import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn, get, hash } from '@ember/helper'
import type { Map as MapLibreMap } from 'maplibre-gl'
import { Checkbox, Input, Label } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle } from 'docs-app/lib/demo'

// The style file of the React examples. In the test suite of this guide, `demoStyle` gives an
// empty style.
const MAP_STYLE = demoStyle(
  'https://raw.githubusercontent.com/visgl/react-maplibre/master/examples/map-style-basic-v8.json',
)

const categories = ['labels', 'roads', 'buildings', 'parks', 'water', 'background'] as const

type Category = (typeof categories)[number]

// Layer id patterns by category
const layerSelector: Record<Category, RegExp> = {
  background: /background/,
  water: /water/,
  parks: /park/,
  buildings: /building/,
  roads: /bridge|road|tunnel/,
  labels: /label|place|poi/,
}

// Layer color class by type
const colorClass: Record<string, string> = {
  line: 'line-color',
  fill: 'fill-color',
  background: 'background-color',
  symbol: 'text-color',
}

export default class Layers extends Component {
  @tracked visibility: Record<Category, boolean> = {
    water: true,
    parks: true,
    buildings: true,
    roads: true,
    labels: true,
    background: true,
  }
  @tracked color: Record<Category, string> = {
    water: '#DBE2E6',
    parks: '#E6EAE9',
    buildings: '#c0c0c8',
    roads: '#ffffff',
    labels: '#78888a',
    background: '#EBF0F0',
  }
  map?: MapLibreMap

  onLoad = (map: MapLibreMap) => {
    this.map = map
    this.applyMapStyle()
  }

  // The React example makes a new style object for each change, and the React library applies
  // the difference. Meridian replaces the full style when `@mapStyle` changes. So this port
  // calls the map methods for the layers of the style.
  applyMapStyle() {
    const map = this.map
    if (!map) return
    for (const { id, type } of map.getStyle().layers) {
      const visible = categories.every(
        name => this.visibility[name] || !layerSelector[name].test(id),
      )
      map.setLayoutProperty(id, 'visibility', visible ? 'visible' : 'none')
      const category = categories.find(name => layerSelector[name].test(id))
      const property = colorClass[type]
      if (category && property) {
        map.setPaintProperty(id, property, this.color[category])
      }
    }
  }

  onColorChange = (name: Category, evt: Event) => {
    this.color = { ...this.color, [name]: (evt.target as HTMLInputElement).value }
    this.applyMapStyle()
  }

  onVisibilityChange = (name: Category, checked: boolean | 'indeterminate') => {
    this.visibility = { ...this.visibility, [name]: checked === true }
    this.applyMapStyle()
  }

  <template>
    <div class="panel">
      {{#each categories as |name|}}
        <span>
          <Label>
            <Checkbox
              @checked={{get this.visibility name}}
              @onCheckedChange={{fn this.onVisibilityChange name}}
            />
            {{name}}
          </Label>
          <Input
            type="color"
            style="width: 3rem"
            aria-label="The color of {{name}}"
            value={{get this.color name}}
            disabled={{not (get this.visibility name)}}
            {{on "input" (fn this.onColorChange name)}}
          />
        </span>
      {{/each}}
    </div>
    <MeridianMap
      @initialViewState={{hash latitude=37.805 longitude=-122.447 zoom=15.5}}
      @mapStyle={{MAP_STYLE}}
      @onLoad={{this.onLoad}}
    />
  </template>
}

const not = (value: boolean) => !value
