import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { Button, Input, Label } from '@ember-joinery/ember'

const PARKS = {
  type: 'FeatureCollection' as const,
  features: [
    [-123.1413, 49.302, 'Stanley Park'],
    [-123.1126, 49.2413, 'Queen Elizabeth Park'],
    [-123.2148, 49.2707, 'Pacific Spirit Park'],
  ].map(([lng, lat, name]) => ({
    type: 'Feature' as const,
    properties: { name },
    geometry: { type: 'Point' as const, coordinates: [lng, lat] as [number, number] },
  })),
}

export default class TemplateIsState extends Component {
  @tracked show = true
  @tracked color = '#15803d'

  toggle = () => (this.show = !this.show)
  setColor = (event: Event) => (this.color = (event.target as HTMLInputElement).value)

  <template>
    <div class="panel">
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.toggle}}>
        {{if this.show "Remove the layer" "Add the layer"}}
      </Button>
      <Label>Color <Input type="color" value={{this.color}} {{on "input" this.setColor}} /></Label>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.15 lat=49.27 zoom=10.5}}
      as |map|
    >
      <map.Source @type="geojson" @data={{PARKS}} as |source|>
        {{#if this.show}}
          <source.Layer
            @type="circle"
            @paint={{hash
              circle-radius=10
              circle-color=this.color
              circle-stroke-width=2
              circle-stroke-color="#ffffff"
            }}
          />
        {{/if}}
      </map.Source>
    </MeridianMap>
  </template>
}
