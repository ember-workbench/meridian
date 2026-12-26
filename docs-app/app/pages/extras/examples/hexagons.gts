import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { array, hash } from '@ember/helper'
import type { Map as MapLibreMap } from 'maplibre-gl'
import { Checkbox, Label, Slider } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { Deck, type HexBin } from '@meridian-ts/deck'
import { MAP_STYLE } from 'docs-app/lib/demo'

type Point = [lng: number, lat: number]

// A generator with a seed (mulberry32): the same points each time, and no request.
function random(seed: number) {
  return () => {
    seed = (seed + 0x6d2b79f5) | 0
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed)
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}

// 5000 points in groups around six centres.
function makePoints(count: number): Point[] {
  const next = random(42)
  const centres: Point[] = [
    [-123.12, 49.28],
    [-123.0, 49.25],
    [-122.85, 49.19],
    [-123.14, 49.17],
    [-122.8, 49.28],
    [-123.07, 49.32],
  ]
  return Array.from({ length: count }, () => {
    const [lng, lat] = centres[Math.floor(next() * centres.length)]!
    // The sum of three random numbers puts more points near the centre.
    const spread = () => (next() + next() + next() - 1.5) * 0.09
    return [lng + spread() * 1.5, lat + spread()]
  })
}

const POINTS = makePoints(5000)

// The accessible name of the thumb of a slider.
const thumbLabel = (name: string) => () => name

export default class HexagonsExample extends Component {
  @tracked automatic = true
  @tracked fixed = 7
  @tracked extruded = false
  @tracked picked?: HexBin<unknown>
  map?: MapLibreMap

  // `undefined`: the resolution follows the zoom of the map.
  get resolution() {
    return this.automatic ? undefined : this.fixed
  }

  setMap = (map: MapLibreMap) => (this.map = map)
  setAutomatic = (checked: boolean | 'indeterminate') => (this.automatic = checked === true)
  setFixed = ([fixed]: number[]) => (this.fixed = fixed!)
  setExtruded = (checked: boolean | 'indeterminate') => {
    this.extruded = checked === true
    // Columns need a camera with a pitch.
    this.map?.easeTo({ pitch: this.extruded ? 50 : 0 })
  }
  // The yielded component does not know the type of the points, so the bin has `unknown` points.
  pick = (bin: HexBin<unknown>) => (this.picked = bin)

  <template>
    <div class="panel">
      <Label>
        <Checkbox @checked={{this.automatic}} @onCheckedChange={{this.setAutomatic}} />
        Resolution from the zoom
      </Label>
      <Label>Fixed resolution
        {{this.fixed}}
        <Slider
          @min={{4}}
          @max={{10}}
          @value={{array this.fixed}}
          @disabled={{this.automatic}}
          @onValueChange={{this.setFixed}}
          @getThumbLabel={{thumbLabel "Fixed resolution"}}
          style="width: 10rem"
        />
      </Label>
      <Label>
        <Checkbox @checked={{this.extruded}} @onCheckedChange={{this.setExtruded}} />
        3D columns
      </Label>
      <span role="status">
        {{#if this.picked}}
          Cell
          {{this.picked.hex}}:
          {{this.picked.count}}
          points.
        {{else}}
          Click a cell to see its count.
        {{/if}}
      </span>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123 lat=49.24 zoom=9.5}}
      @onLoad={{this.setMap}}
      as |map|
    >
      <Deck @map={{map}} as |deck|>
        <deck.HexCluster
          @data={{POINTS}}
          @resolution={{this.resolution}}
          @extruded={{this.extruded}}
          @elevationScale={{30}}
          @onClick={{this.pick}}
          as |hex|
        >
          <map.Control @position="bottom-left">
            <output style="padding: 0.2rem 0.5rem; color: #1f2933; background: #ffffff">
              Resolution
              {{hex.resolution}},
              {{hex.bins.length}}
              cells, maximum
              {{hex.max}}
            </output>
          </map.Control>
        </deck.HexCluster>
      </Deck>
      <map.NavigationControl @position="top-right" />
    </MeridianMap>
  </template>
}
