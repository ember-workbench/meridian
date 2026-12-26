import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn, hash } from '@ember/helper'
import type { Map as MapLibreMap } from 'maplibre-gl'
import { Button } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

export default class Instance extends Component {
  @tracked count?: number

  // Zero is also a result, so this does not test the count with `if`.
  get total() {
    return this.count === undefined ? '' : `: ${this.count}`
  }

  // `queryRenderedFeatures` and `flyTo` are MapLibre methods. Meridian has no component for them.
  countFeatures = (map: MapLibreMap) => (this.count = map.queryRenderedFeatures().length)
  rotate = (map: MapLibreMap) => map.flyTo({ bearing: map.getBearing() + 90, pitch: 45 })

  <template>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.12 lat=49.28 zoom=13}}
      as |map|
    >
      <map.Control @position="top-left">
        <div class="maplibregl-ctrl-group">
          <Button
            @variant="ghost"
            @size="sm"
            type="button"
            style="width: auto; padding: 0 10px"
            {{on "click" (fn this.rotate map.instance)}}
          >Rotate</Button>
          <Button
            @variant="ghost"
            @size="sm"
            type="button"
            style="width: auto; padding: 0 10px"
            {{on "click" (fn this.countFeatures map.instance)}}
          >Count the features{{this.total}}</Button>
        </div>
      </map.Control>
    </MeridianMap>
  </template>
}
