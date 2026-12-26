import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn, hash } from '@ember/helper'
import { Button } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { Draw, type DrawFeature } from '@meridian-ts/draw'
import { MAP_STYLE } from 'docs-app/lib/demo'

const MODES = [
  { mode: 'static', label: 'Off' },
  { mode: 'select', label: 'Select and edit' },
  { mode: 'point', label: 'Point' },
  { mode: 'linestring', label: 'Line' },
  { mode: 'polygon', label: 'Polygon' },
  { mode: 'rectangle', label: 'Rectangle' },
  { mode: 'circle', label: 'Circle' },
  { mode: 'freehand', label: 'Freehand' },
]

// `properties.mode` is the mode that owns the feature.
const START: DrawFeature[] = [
  {
    type: 'Feature',
    properties: { mode: 'polygon' },
    geometry: {
      type: 'Polygon',
      coordinates: [
        [
          [-123.16, 49.29],
          [-123.12, 49.29],
          [-123.12, 49.31],
          [-123.16, 49.31],
          [-123.16, 49.29],
        ],
      ],
    },
  },
]

const pressed = (current: string, mode: string) => (current === mode ? 'true' : 'false')
// The button of the current mode has the filled look.
const variant = (current: string, mode: string) => (current === mode ? 'default' : 'outline')

export default class DrawExample extends Component {
  @tracked mode = 'select'
  @tracked features = START
  @tracked selected?: DrawFeature

  setMode = (mode: string) => (this.mode = mode)
  // Store the features, and give them back as `@features`.
  onChange = (features: DrawFeature[]) => (this.features = features)
  onSelect = (feature: DrawFeature) => (this.selected = feature)
  onDeselect = () => (this.selected = undefined)

  get geojson() {
    return JSON.stringify({ type: 'FeatureCollection', features: this.features }, null, 2)
  }

  <template>
    <div class="panel" role="group" aria-label="Draw mode">
      {{#each MODES as |item|}}
        <Button
          @variant={{variant this.mode item.mode}}
          @size="sm"
          type="button"
          aria-pressed={{pressed this.mode item.mode}}
          {{on "click" (fn this.setMode item.mode)}}
        >{{item.label}}</Button>
      {{/each}}
      <span role="status">
        {{this.features.length}}
        features.
        {{#if this.selected}}Selected: a {{this.selected.geometry.type}}.{{/if}}
      </span>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.14 lat=49.3 zoom=12}}
      as |map|
    >
      <Draw
        @map={{map}}
        @mode={{this.mode}}
        @features={{this.features}}
        @onChange={{this.onChange}}
        @onSelect={{this.onSelect}}
        @onDeselect={{this.onDeselect}}
        as |draw|
      >
        <map.Control @position="top-left">
          <Button
            @variant="outline"
            @size="sm"
            type="button"
            {{on "click" draw.clear}}
          >Clear</Button>
        </map.Control>
      </Draw>
      <map.NavigationControl @position="top-right" />
    </MeridianMap>
    <pre class="code" tabindex="0" style="margin: 0; max-height: 16rem; border-radius: 0"><code
      >{{this.geojson}}</code></pre>
  </template>
}
