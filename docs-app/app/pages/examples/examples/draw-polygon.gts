import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn, hash } from '@ember/helper'
import { htmlSafe } from '@ember/template'
import { Button } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { Draw, type DrawFeature } from '@meridian-ts/draw'
import { demoStyle } from 'docs-app/lib/demo'

// In the test suite of this guide, `demoStyle` gives an empty style.
const MAP_STYLE = demoStyle('https://basemaps.cartocdn.com/gl/voyager-gl-style/style.json')

const RADIUS = 6378137
const rad = (degrees: number) => (degrees * Math.PI) / 180

/** The area of a polygon ring on the sphere, in square meters. */
function ringArea(ring: number[][]) {
  let total = 0
  for (let i = 0; i < ring.length - 1; i++) {
    const lower = ring[i]!
    const middle = ring[(i + 1) % (ring.length - 1)]!
    const upper = ring[(i + 2) % (ring.length - 1)]!
    total += (rad(upper[0]!) - rad(lower[0]!)) * Math.sin(rad(middle[1]!))
  }
  return Math.abs((total * RADIUS * RADIUS) / 2)
}

const BUTTON = htmlSafe('width: auto; padding: 0 10px')

export default class DrawPolygon extends Component {
  @tracked features: DrawFeature[] = []
  @tracked mode = 'polygon'
  @tracked selected?: string | number

  onUpdate = (features: DrawFeature[]) => (this.features = features)
  // After the user completes a polygon, the user can select and edit it.
  onFinish = () => (this.mode = 'select')
  onSelect = (feature: DrawFeature) => (this.selected = feature.id)
  onDeselect = () => (this.selected = undefined)
  setMode = (mode: string) => (this.mode = mode)

  onDelete = (remove: (ids: (string | number)[]) => void) => {
    if (this.selected !== undefined) remove([this.selected])
    this.selected = undefined
  }

  get polygonArea() {
    let polygonArea = 0
    for (const polygon of this.features) {
      if (polygon.geometry.type === 'Polygon') {
        polygonArea += ringArea(polygon.geometry.coordinates[0]!)
      }
    }
    return Math.round(polygonArea * 100) / 100
  }

  <template>
    <div class="panel">
      <strong>Draw Polygon</strong>
      <span role="status">
        {{#if this.polygonArea}}{{this.polygonArea}} square meters{{/if}}
      </span>
    </div>
    <MeridianMap
      @initialViewState={{hash longitude=-91.874 latitude=42.76 zoom=12}}
      @mapStyle={{MAP_STYLE}}
      as |map|
    >
      <Draw
        @map={{map}}
        @mode={{this.mode}}
        @onChange={{this.onUpdate}}
        @onFinish={{this.onFinish}}
        @onSelect={{this.onSelect}}
        @onDeselect={{this.onDeselect}}
        as |draw|
      >
        <map.Control @position="top-left">
          <div class="maplibregl-ctrl-group">
            <Button
              @variant="ghost"
              @size="sm"
              type="button"
              style={{BUTTON}}
              {{on "click" (fn this.setMode "polygon")}}
            >
              Polygon
            </Button>
            <Button
              @variant="ghost"
              @size="sm"
              type="button"
              style={{BUTTON}}
              {{on "click" (fn this.setMode "select")}}
            >
              Select
            </Button>
            <Button
              @variant="ghost"
              @size="sm"
              type="button"
              style={{BUTTON}}
              {{on "click" (fn this.onDelete draw.remove)}}
            >
              Delete
            </Button>
          </div>
        </map.Control>
      </Draw>
    </MeridianMap>
  </template>
}
