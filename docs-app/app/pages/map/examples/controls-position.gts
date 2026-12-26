import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import type { ControlPosition } from 'maplibre-gl'
import { Label, NativeSelect } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

export default class ControlsPosition extends Component {
  @tracked position: ControlPosition = 'top-right'

  setPosition = (event: Event) =>
    (this.position = (event.target as HTMLSelectElement).value as ControlPosition)

  <template>
    <div class="panel">
      <Label>
        Position
        <NativeSelect @size="sm" {{on "change" this.setPosition}} as |s|>
          <s.Option @value="top-right">top-right</s.Option>
          <s.Option @value="top-left">top-left</s.Option>
          <s.Option @value="bottom-left">bottom-left</s.Option>
          <s.Option @value="bottom-right">bottom-right</s.Option>
        </NativeSelect>
      </Label>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.12 lat=49.28 zoom=11}}
      as |map|
    >
      <map.NavigationControl @position={{this.position}} />
    </MeridianMap>
  </template>
}
