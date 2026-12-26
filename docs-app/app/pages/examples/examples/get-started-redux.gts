import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { Button, Input, Label } from '@ember-joinery/ember'
import { MeridianMap, type MoveEvent, type ViewStateInput } from '@meridian-ts/ember'
import { demoStyle } from 'docs-app/lib/demo'

interface MapViewState {
  latitude: number
  longitude: number
  zoom: number
}

/**
 * The store. An object with tracked state does the work of Redux here: each component that
 * reads the state renders again when it changes. In an application, a service is the usual
 * place for it.
 */
class Store {
  // In the test suite of this guide, `demoStyle` gives an empty style.
  @tracked mapStyle = demoStyle('https://basemaps.cartocdn.com/gl/voyager-gl-style/style.json')
  @tracked viewState: MapViewState = { latitude: 37.8, longitude: -122.4, zoom: 14 }

  setViewState = (viewState: MapViewState) => (this.viewState = viewState)
}

const store = new Store()

class Controls extends Component {
  // The text that the user types. With no text, the input shows the state of the store.
  @tracked draft?: string
  @tracked hasError = false

  get inputValue() {
    const { longitude, latitude } = store.viewState
    return this.draft ?? `${longitude.toFixed(3)}, ${latitude.toFixed(3)}`
  }

  onChange = (evt: Event) => (this.draft = (evt.target as HTMLInputElement).value)

  onSubmit = () => {
    const [lng, lat] = this.inputValue.split(',').map(Number)
    if (lng !== undefined && lat !== undefined && Math.abs(lng) <= 180 && Math.abs(lat) <= 85) {
      store.setViewState({ ...store.viewState, longitude: lng, latitude: lat })
      this.draft = undefined
      this.hasError = false
    } else {
      this.hasError = true
    }
  }

  <template>
    <div class="panel">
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

class MapView extends Component {
  get viewState(): ViewStateInput {
    return store.viewState
  }

  onMove = (evt: MoveEvent) => {
    const { lat, lng, zoom } = evt.viewState
    store.setViewState({ latitude: lat, longitude: lng, zoom })
  }

  <template>
    <MeridianMap
      @viewState={{this.viewState}}
      @onMove={{this.onMove}}
      @mapStyle={{store.mapStyle}}
    />
  </template>
}

<template>
  <Controls />
  <MapView />
</template>
