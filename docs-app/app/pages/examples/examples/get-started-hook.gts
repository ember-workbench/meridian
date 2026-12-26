import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import { modifier } from 'ember-modifier'
import type { Map as MapLibreMap } from 'maplibre-gl'
import { Button, Input, Label } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle } from 'docs-app/lib/demo'

// In the test suite of this guide, `demoStyle` gives an empty style.
const MAP_STYLE = demoStyle('https://basemaps.cartocdn.com/gl/voyager-gl-style/style.json')

/** A component that is not in the block of the map. It gets the map instance as an argument. */
class Controls extends Component<{ Args: { mymap: MapLibreMap } }> {
  @tracked inputValue = ''
  @tracked hasError = false

  // The modifier does the work of `useEffect`: it starts with the element and stops with it.
  follow = modifier((_element: Element, [mymap]: [MapLibreMap]) => {
    const onMove = () => {
      const { lng, lat } = mymap.getCenter()
      this.inputValue = `${lng.toFixed(3)}, ${lat.toFixed(3)}`
      this.hasError = false
    }
    mymap.on('move', onMove)
    onMove()

    return () => {
      mymap.off('move', onMove)
    }
  })

  onChange = (evt: Event) => (this.inputValue = (evt.target as HTMLInputElement).value)

  onSubmit = () => {
    const [lng, lat] = this.inputValue.split(',').map(Number)
    if (lng !== undefined && lat !== undefined && Math.abs(lng) <= 180 && Math.abs(lat) <= 85) {
      this.args.mymap.easeTo({
        center: [lng, lat],
        duration: 1000,
      })
    } else {
      this.hasError = true
    }
  }

  <template>
    <div class="panel" {{this.follow @mymap}}>
      <Label>
        MAP CENTER:
        <Input
          type="text"
          value={{this.inputValue}}
          aria-invalid={{if this.hasError "true" "false"}}
          {{on "input" this.onChange}}
        />
      </Label>
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.onSubmit}}>GO</Button>
      {{#if this.hasError}}<span role="alert">This is not a coordinate.</span>{{/if}}
    </div>
  </template>
}

export default class Root extends Component {
  // Meridian has no `MapProvider` and no `useMap`. Keep the instance, and pass it.
  @tracked mymap?: MapLibreMap

  onLoad = (map: MapLibreMap) => (this.mymap = map)
  onRemove = () => (this.mymap = undefined)

  <template>
    {{#if this.mymap}}
      <Controls @mymap={{this.mymap}} />
    {{/if}}
    <MeridianMap
      @initialViewState={{hash longitude=-122.4 latitude=37.8 zoom=14}}
      @mapStyle={{MAP_STYLE}}
      @onLoad={{this.onLoad}}
      @onRemove={{this.onRemove}}
    />
  </template>
}
