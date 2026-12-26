import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { array, hash } from '@ember/helper'
import { Label, Slider } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle, OFFLINE } from 'docs-app/lib/demo'

const TILES = ['https://tile.openstreetmap.org/{z}/{x}/{y}.png']
const ATTRIBUTION =
  '© <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'

// A style with no layer: the raster tiles are the full map.
const EMPTY = demoStyle({ version: 8, sources: {}, layers: [] })

// The accessible name of the thumb of a slider.
const thumbLabel = (name: string) => () => name

export default class RasterExample extends Component {
  @tracked opacity = 1

  setOpacity = ([value = 1]: number[]) => (this.opacity = value)

  <template>
    <div class="panel">
      <Label>Opacity
        <Slider
          @min={{0}}
          @max={{1}}
          @step={{0.05}}
          @value={{array this.opacity}}
          @onValueChange={{this.setOpacity}}
          @getThumbLabel={{thumbLabel "Opacity"}}
          style="width: 10rem"
        />
      </Label>
    </div>
    <MeridianMap
      @mapStyle={{EMPTY}}
      @initialViewState={{hash lng=-123.12 lat=49.28 zoom=11}}
      as |map|
    >
      {{! The guide does not request tiles in its test suite. Your application does not need this. }}
      {{#unless OFFLINE}}
        <map.Source
          @type="raster"
          @tiles={{TILES}}
          @tileSize={{256}}
          @maxzoom={{19}}
          @attribution={{ATTRIBUTION}}
          as |source|
        >
          <source.Layer @type="raster" @paint={{hash raster-opacity=this.opacity}} />
        </map.Source>
      {{/unless}}
      <map.NavigationControl @position="top-right" />
    </MeridianMap>
  </template>
}
