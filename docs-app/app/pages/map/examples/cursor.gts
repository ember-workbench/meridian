import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import { Label, NativeSelect } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

export default class Cursor extends Component {
  @tracked cursor = 'crosshair'

  setCursor = (event: Event) => (this.cursor = (event.target as HTMLSelectElement).value)

  <template>
    <div class="panel">
      <Label>
        Cursor
        <NativeSelect @size="sm" {{on "change" this.setCursor}} as |s|>
          <s.Option @value="crosshair">crosshair</s.Option>
          <s.Option @value="help">help</s.Option>
          <s.Option @value="wait">wait</s.Option>
          <s.Option @value="">the default of MapLibre</s.Option>
        </NativeSelect>
      </Label>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.12 lat=49.28 zoom=11}}
      @cursor={{this.cursor}}
    />
  </template>
}
