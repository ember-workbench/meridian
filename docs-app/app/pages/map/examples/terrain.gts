import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { array, hash } from '@ember/helper'
import { Label, Slider } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE, OFFLINE } from 'docs-app/lib/demo'

const DEM = 'https://demotiles.maplibre.org/terrain-tiles/tiles.json'

const SKY = {
  'sky-color': '#80ccff',
  'sky-horizon-blend': 0.5,
  'horizon-color': '#ccddff',
  'horizon-fog-blend': 0.5,
  'fog-color': '#fcf0dd',
  'fog-ground-blend': 0.2,
}

// The accessible name of the thumb of a slider.
const thumbLabel = (name: string) => () => name

export default class Terrain extends Component {
  @tracked exaggeration = 1.5

  setExaggeration = ([value = 1.5]: number[]) => (this.exaggeration = value)

  // `OFFLINE` is `true` in the test suite of this guide only: no terrain, so no tile request.
  get terrain() {
    return OFFLINE ? undefined : { source: 'dem', exaggeration: this.exaggeration }
  }

  <template>
    <div class="panel">
      <Label>
        Exaggeration:
        {{this.exaggeration}}
        <Slider
          @min={{0.5}}
          @max={{3}}
          @step={{0.5}}
          @value={{array this.exaggeration}}
          @onValueChange={{this.setExaggeration}}
          @getThumbLabel={{thumbLabel "Exaggeration"}}
          style="width: 10rem"
        />
      </Label>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=11.39085 lat=47.27574 zoom=12 pitch=70}}
      @maxPitch={{85}}
      @terrain={{this.terrain}}
      @sky={{SKY}}
      as |map|
    >
      {{#unless OFFLINE}}
        <map.Source @id="dem" @type="raster-dem" @url={{DEM}} @tileSize={{256}} />
        <map.TerrainControl @source="dem" @exaggeration={{this.exaggeration}} />
      {{/unless}}
      <map.NavigationControl @visualizePitch={{true}} />
    </MeridianMap>
  </template>
}
