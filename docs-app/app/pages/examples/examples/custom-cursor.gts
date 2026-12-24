import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn, get, hash } from '@ember/helper'
import type { Map as MapLibreMap, MapGeoJSONFeature, MapMouseEvent } from 'maplibre-gl'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle } from 'docs-app/lib/demo'

// The style file of the React examples. In the test suite of this guide, `demoStyle` gives an
// empty style.
const MAP_STYLE = demoStyle(
  'https://raw.githubusercontent.com/visgl/react-maplibre/master/examples/map-style-basic-v8.json',
)

// Layer id patterns by category
const layerSelector = {
  parks: /park/,
  buildings: /building/,
  roads: /bridge|road|tunnel/,
  labels: /label|place|poi/,
}

type Category = keyof typeof layerSelector

/** With `@interactiveLayerIds`, a pointer event of the map has the features of these layers. */
type InteractiveEvent = MapMouseEvent & { features?: MapGeoJSONFeature[] }

const NAMES = Object.keys(layerSelector) as Category[]

export default class CustomCursor extends Component {
  @tracked cursor = 'auto'
  @tracked categories: Record<Category, boolean> = {
    parks: true,
    buildings: true,
    roads: true,
    labels: true,
  }
  @tracked clicked = ''
  @tracked map?: MapLibreMap

  onLoad = (map: MapLibreMap) => (this.map = map)

  toggleLayer = (name: Category, event: Event) => {
    this.categories = { ...this.categories, [name]: (event.target as HTMLInputElement).checked }
  }

  get interactiveLayerIds(): string[] {
    const layers = this.map?.getStyle().layers ?? []
    return layers
      .map(layer => layer.id)
      .filter(id => NAMES.some(name => this.categories[name] && layerSelector[name].test(id)))
  }

  onClick = (event: InteractiveEvent) => {
    const feature = event.features?.[0]

    if (feature) {
      this.clicked = `Clicked layer ${feature.layer.id}`
    }
  }

  onMouseMove = (event: InteractiveEvent) => {
    const cursor = event.features?.length ? 'pointer' : 'auto'
    if (cursor !== this.cursor) this.cursor = cursor
  }

  <template>
    <div class="panel">
      <span>Clickable layers</span>
      {{#each NAMES as |name|}}
        <label>
          <input
            type="checkbox"
            checked={{get this.categories name}}
            {{on "change" (fn this.toggleLayer name)}}
          />
          {{name}}
        </label>
      {{/each}}
      <span role="status">{{this.clicked}}</span>
    </div>
    <MeridianMap
      @initialViewState={{hash longitude=-122.48 latitude=37.78 zoom=15.5 bearing=0 pitch=0}}
      @mapStyle={{MAP_STYLE}}
      @onLoad={{this.onLoad}}
      @interactiveLayerIds={{this.interactiveLayerIds}}
      @onClick={{this.onClick}}
      @onMouseMove={{this.onMouseMove}}
      @cursor={{this.cursor}}
    />
  </template>
}
