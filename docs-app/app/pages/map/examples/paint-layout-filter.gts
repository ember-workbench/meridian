import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { array, hash } from '@ember/helper'
import type { FilterSpecification } from 'maplibre-gl'
import { Checkbox, Input, Label, Slider } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

const PARKS = {
  type: 'FeatureCollection' as const,
  features: [
    [-123.1413, 49.302, 'Stanley Park', 405],
    [-123.1126, 49.2413, 'Queen Elizabeth Park', 52],
    [-123.2148, 49.2707, 'Pacific Spirit Park', 874],
    [-123.1546, 49.2731, 'Kitsilano Beach Park', 13],
    [-123.0235, 49.2768, 'Burnaby Lake Park', 311],
  ].map(([lng, lat, name, hectares]) => ({
    type: 'Feature' as const,
    properties: { name, hectares },
    geometry: { type: 'Point' as const, coordinates: [lng, lat] as [number, number] },
  })),
}

// The accessible name of the thumb of a slider.
const thumbLabel = (name: string) => () => name

export default class PaintLayoutFilter extends Component {
  @tracked color = '#15803d'
  @tracked visible = true
  @tracked minimum = 0

  setColor = (event: Event) => (this.color = (event.target as HTMLInputElement).value)
  toggle = () => (this.visible = !this.visible)
  setMinimum = ([value = 0]: number[]) => (this.minimum = value)

  get filter(): FilterSpecification {
    return ['>=', ['get', 'hectares'], this.minimum]
  }

  <template>
    <div class="panel">
      <Label>Color <Input type="color" value={{this.color}} {{on "input" this.setColor}} /></Label>
      <Label>
        <Checkbox @checked={{this.visible}} @onCheckedChange={{this.toggle}} />
        Visible
      </Label>
      <Label>
        Minimum area:
        {{this.minimum}}
        ha
        <Slider
          @min={{0}}
          @max={{500}}
          @step={{10}}
          @value={{array this.minimum}}
          @onValueChange={{this.setMinimum}}
          @getThumbLabel={{thumbLabel "Minimum area"}}
          style="width: 10rem"
        />
      </Label>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.12 lat=49.27 zoom=10.5}}
      as |map|
    >
      <map.Source @type="geojson" @data={{PARKS}} as |source|>
        <source.Layer
          @type="circle"
          @paint={{hash circle-radius=10 circle-color=this.color circle-stroke-width=2}}
          @layout={{hash visibility=(if this.visible "visible" "none")}}
          @filter={{this.filter}}
        />
      </map.Source>
    </MeridianMap>
  </template>
}
