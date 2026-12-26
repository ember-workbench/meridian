import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { Form } from '@ember-formwright/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle, MAP_STYLE } from 'docs-app/lib/demo'

const styleUrl = (key: string) =>
  `https://tiles.stadiamaps.com/styles/alidade_smooth.json?api_key=${encodeURIComponent(key)}`

// The server answers 401 or 403 when it does not accept the key.
const isDenied = (error: unknown) =>
  typeof error === 'object' &&
  error !== null &&
  'status' in error &&
  (error.status === 401 || error.status === 403)

export default class StadiaExample extends Component {
  // The key stays in the memory of this page. The guide does not store it.
  @tracked key = ''
  @tracked denied = false

  // With no key, the map shows the OpenFreeMap style.
  get mapStyle() {
    return this.key ? demoStyle(styleUrl(this.key)) : MAP_STYLE
  }

  // The form writes the key to this model, and gives the model to `submit`.
  input = { key: '' }

  submit = ({ key }: { key: string }) => {
    this.denied = false
    this.key = key.trim()
  }

  onError = (event: { error: unknown }) => {
    if (this.key && isDenied(event.error)) {
      this.key = ''
      this.denied = true
    } else {
      console.error(event.error)
    }
  }

  <template>
    <Form
      class="panel"
      autocomplete="off"
      spellcheck="false"
      @model={{this.input}}
      @onSubmit={{this.submit}}
      as |f|
    >
      <f.Field @for="key" @label="Stadia Maps key" />
      <f.Submit>Use the key</f.Submit>
      <span role="status">
        {{#if this.denied}}
          Stadia Maps did not accept the key. The map shows OpenFreeMap.
        {{else if this.key}}
          The map shows Stadia Alidade Smooth.
        {{else}}
          No key. The map shows OpenFreeMap.
        {{/if}}
      </span>
    </Form>
    <MeridianMap
      @mapStyle={{this.mapStyle}}
      @initialViewState={{hash lng=-123.12 lat=49.28 zoom=12}}
      @onError={{this.onError}}
      as |map|
    >
      <map.NavigationControl @position="top-right" />
    </MeridianMap>
  </template>
}
