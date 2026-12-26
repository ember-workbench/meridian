import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { array, hash } from '@ember/helper'
import { Checkbox, Label } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE, OFFLINE } from 'docs-app/lib/demo'

export default class TileSources extends Component {
  @tracked raster = false
  @tracked parks = true

  toggleRaster = () => (this.raster = !this.raster)
  toggleParks = () => (this.parks = !this.parks)

  <template>
    <div class="panel">
      <Label>
        <Checkbox @checked={{this.raster}} @onCheckedChange={{this.toggleRaster}} />
        Raster tiles
      </Label>
      <Label>
        <Checkbox @checked={{this.parks}} @onCheckedChange={{this.toggleParks}} />
        Parks from vector tiles
      </Label>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.12 lat=49.28 zoom=11}}
      as |map|
    >
      {{! OFFLINE is true in the test suite of this guide only. }}
      {{#unless OFFLINE}}
        {{#if this.raster}}
          <map.Source
            @type="raster"
            @tiles={{array "https://tile.openstreetmap.org/{z}/{x}/{y}.png"}}
            @tileSize={{256}}
            @attribution="© OpenStreetMap contributors"
            as |source|
          >
            <source.Layer @type="raster" @paint={{hash raster-opacity=0.8}} />
          </map.Source>
        {{/if}}
        {{#if this.parks}}
          <map.Source @type="vector" @url="https://tiles.openfreemap.org/planet" as |source|>
            <source.Layer
              @type="fill"
              @sourceLayer="park"
              @paint={{hash fill-color="#15803d" fill-opacity=0.5}}
            />
          </map.Source>
        {{/if}}
      {{/unless}}
    </MeridianMap>
  </template>
}
