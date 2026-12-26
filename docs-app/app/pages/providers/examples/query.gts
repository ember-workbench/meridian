import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { defineMeridian } from '@meridian-ts/core'
import { query } from '@meridian-ts/ember'
import { photon } from '@meridian-ts/photon'
import { KEYLESS } from 'docs-app/pages/providers/recorded'
import { Input, Label } from '@ember-joinery/ember'

// `KEYLESS.photon` is `{}` in the browser, so the example calls the public Photon server.
const meridian = defineMeridian({ geocoding: photon(KEYLESS.photon) })

export default class QueryExample extends Component {
  @tracked text = ''

  suggestions = query(this, {
    // No request for fewer than three characters.
    args: () => (this.text.trim().length >= 3 ? [this.text.trim()] : undefined),
    run: ([text], signal) => meridian.geocoding.autocomplete(text, { limit: 5, signal }),
    debounce: 300,
  })

  setText = (event: Event) => (this.text = (event.target as HTMLInputElement).value)

  <template>
    <div class="panel">
      <Label>Place <Input type="text" value={{this.text}} {{on "input" this.setText}} /></Label>
      <span role="status">{{if this.suggestions.isLoading "Loading…"}}</span>
    </div>
    {{#if this.suggestions.error}}
      <p role="alert">The provider gave an error.</p>
    {{/if}}
    <ul>
      {{#each this.suggestions.value as |place|}}
        <li>{{place.label}}</li>
      {{/each}}
    </ul>
  </template>
}
