import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import type { Map as MapLibreMap, PaddingOptions } from 'maplibre-gl'
import { Label, NativeSelect } from '@ember-joinery/ember'
import { MeridianMap, type MoveEvent, type ViewStateInput } from '@meridian-ts/ember'
import { demoStyle } from 'docs-app/lib/demo'

// In the test suite of this guide, `demoStyle` gives an empty style.
const LEFT_STYLE = demoStyle('https://basemaps.cartocdn.com/gl/positron-gl-style/style.json')
const RIGHT_STYLE = demoStyle('https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json')

type Mode = 'side-by-side' | 'split-screen'

export default class SideBySide extends Component {
  @tracked viewState: ViewStateInput = {
    longitude: -122.43,
    latitude: 37.78,
    zoom: 12,
    pitch: 30,
  }
  @tracked mode: Mode = 'side-by-side'
  // The width of one map. The two maps have the same width.
  @tracked width = 0
  leftMap?: MapLibreMap

  onMove = (evt: MoveEvent) => (this.viewState = evt.viewState)

  onLeftLoad = (map: MapLibreMap) => (this.leftMap = map)

  get leftMapPadding(): PaddingOptions {
    return { left: this.mode === 'split-screen' ? this.width : 0, top: 0, right: 0, bottom: 0 }
  }

  get rightMapPadding(): PaddingOptions {
    return { right: this.mode === 'split-screen' ? this.width : 0, top: 0, left: 0, bottom: 0 }
  }

  get leftViewState(): ViewStateInput {
    return { ...this.viewState, padding: this.leftMapPadding }
  }

  get rightViewState(): ViewStateInput {
    return { ...this.viewState, padding: this.rightMapPadding }
  }

  onModeChange = (evt: Event) => {
    this.mode = (evt.target as HTMLSelectElement).value as Mode
    this.width = this.leftMap?.getContainer().clientWidth ?? 0
  }

  <template>
    <div class="panel">
      <Label>
        Mode:
        <NativeSelect @size="sm" {{on "change" this.onModeChange}} as |s|>
          <s.Option @value="side-by-side">Side by side</s.Option>
          <s.Option @value="split-screen">Split screen</s.Option>
        </NativeSelect>
      </Label>
    </div>
    <div style="display: grid; grid-template-columns: 1fr 1fr">
      <MeridianMap
        @viewState={{this.leftViewState}}
        @onMove={{this.onMove}}
        @onLoad={{this.onLeftLoad}}
        @mapStyle={{LEFT_STYLE}}
      />
      <MeridianMap
        @viewState={{this.rightViewState}}
        @onMove={{this.onMove}}
        @mapStyle={{RIGHT_STYLE}}
      />
    </div>
  </template>
}
