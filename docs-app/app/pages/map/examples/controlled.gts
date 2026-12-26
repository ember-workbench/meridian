import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn } from '@ember/helper'
import { Button } from '@ember-joinery/ember'
import { MeridianMap, type MoveEvent, type ViewStateInput } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

const fixed = (value: number | undefined) => value?.toFixed(3)

export default class Controlled extends Component {
  @tracked view: ViewStateInput = { lng: -123.12, lat: 49.28, zoom: 11 }

  // Accept each move: the state follows the camera.
  onMove = (event: MoveEvent) => (this.view = event.viewState)

  // A change of the state moves the camera.
  goTo = (lng: number, lat: number) => (this.view = { ...this.view, lng, lat })

  <template>
    <div class="panel">
      <Button
        @variant="outline"
        @size="sm"
        type="button"
        {{on "click" (fn this.goTo -123.12 49.28)}}
      >Vancouver</Button>
      <Button
        @variant="outline"
        @size="sm"
        type="button"
        {{on "click" (fn this.goTo -123.3656 48.4284)}}
      >Victoria</Button>
      <span>{{fixed this.view.lng}}, {{fixed this.view.lat}}, zoom {{fixed this.view.zoom}}</span>
    </div>
    <MeridianMap @mapStyle={{MAP_STYLE}} @viewState={{this.view}} @onMove={{this.onMove}} />
  </template>
}
