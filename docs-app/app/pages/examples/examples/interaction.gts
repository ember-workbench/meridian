import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn, get, hash } from '@ember/helper'
import { Checkbox, Input, Label } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle } from 'docs-app/lib/demo'

// In the test suite of this guide, `demoStyle` gives an empty style.
const MAP_STYLE = demoStyle('https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json')

const SETTINGS = {
  scrollZoom: true,
  boxZoom: true,
  dragRotate: true,
  dragPan: true,
  keyboard: true,
  doubleClickZoom: true,
  touchZoomRotate: true,
  touchPitch: true,
  minZoom: 0,
  maxZoom: 20,
  minPitch: 0,
  maxPitch: 85,
}

type Name = keyof typeof SETTINGS

const NAMES = Object.keys(SETTINGS) as Name[]
const CHECKBOXES = NAMES.filter(name => typeof SETTINGS[name] === 'boolean')
const NUMBERS = NAMES.filter(name => typeof SETTINGS[name] === 'number')

// A checkbox shows a boolean setting.
const isOn = (settings: typeof SETTINGS, name: Name) => settings[name] === true

const camelPattern = /(^|[A-Z])[a-z]*/g
function formatSettingName(name: string) {
  return name.match(camelPattern)?.join(' ')
}

export default class Interaction extends Component {
  @tracked settings = SETTINGS

  updateSettings = (name: Name, evt: Event) => {
    const input = evt.target as HTMLInputElement
    this.settings = { ...this.settings, [name]: Number(input.value) }
  }

  updateCheckbox = (name: Name, checked: boolean | 'indeterminate') => {
    this.settings = { ...this.settings, [name]: checked === true }
  }

  <template>
    <div class="panel">
      {{#each CHECKBOXES as |name|}}
        <Label>
          <Checkbox
            @checked={{isOn this.settings name}}
            @onCheckedChange={{fn this.updateCheckbox name}}
          />
          {{formatSettingName name}}
        </Label>
      {{/each}}
      {{#each NUMBERS as |name|}}
        <Label>
          {{formatSettingName name}}
          <Input
            type="number"
            value={{get this.settings name}}
            style="width: 4rem"
            {{on "change" (fn this.updateSettings name)}}
          />
        </Label>
      {{/each}}
    </div>
    {{! A template has no spread of an object, so each setting is an argument. }}
    <MeridianMap
      @initialViewState={{hash latitude=37.729 longitude=-122.36 zoom=11 bearing=0 pitch=50}}
      @scrollZoom={{this.settings.scrollZoom}}
      @boxZoom={{this.settings.boxZoom}}
      @dragRotate={{this.settings.dragRotate}}
      @dragPan={{this.settings.dragPan}}
      @keyboard={{this.settings.keyboard}}
      @doubleClickZoom={{this.settings.doubleClickZoom}}
      @touchZoomRotate={{this.settings.touchZoomRotate}}
      @touchPitch={{this.settings.touchPitch}}
      @minZoom={{this.settings.minZoom}}
      @maxZoom={{this.settings.maxZoom}}
      @minPitch={{this.settings.minPitch}}
      @maxPitch={{this.settings.maxPitch}}
      @mapStyle={{MAP_STYLE}}
    />
  </template>
}
