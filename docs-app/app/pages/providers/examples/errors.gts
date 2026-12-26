import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { defineMeridian, ProviderError } from '@meridian-ts/core'
import { nominatim } from '@meridian-ts/nominatim'
import { Button } from '@ember-joinery/ember'

// A `fetch` that refuses each request, so that the example shows a `ProviderError` and makes
// no request.
const refuse: typeof fetch = async (_input, init) => {
  init?.signal?.throwIfAborted()
  return new Response(JSON.stringify({ error: 'Service unavailable' }), { status: 503 })
}

// The configuration has geocoding only, and Nominatim has no `autocomplete`.
const meridian = defineMeridian({ geocoding: nominatim({ fetch: refuse }) })

function describe(error: unknown): string[] {
  if (error instanceof ProviderError) {
    return [
      `name: ${error.name}`,
      `message: ${error.message}`,
      `status: ${error.status}`,
      `body: ${JSON.stringify(error.body)}`,
    ]
  }
  if (error instanceof Error) return [`name: ${error.name}`, `message: ${error.message}`]
  return [String(error)]
}

export default class ErrorsExample extends Component {
  @tracked lines: string[] = ['Select a call.']

  show = async (call: () => Promise<unknown>) => {
    try {
      await call()
      this.lines = ['The call gave a result.']
    } catch (error) {
      this.lines = describe(error)
    }
  }

  noProvider = () => this.show(() => meridian.timezone.at({ lat: 49.28, lng: -123.12 }))
  unsupported = () => this.show(() => meridian.geocoding.autocomplete('stanley'))
  httpError = () => this.show(() => meridian.geocoding.forward('Stanley Park'))
  aborted = () => {
    const controller = new AbortController()
    controller.abort()
    return this.show(() =>
      meridian.geocoding.forward('Stanley Park', { signal: controller.signal }),
    )
  }

  <template>
    <div class="panel">
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.noProvider}}>No provider</Button>
      <Button
        @variant="outline"
        @size="sm"
        type="button"
        {{on "click" this.unsupported}}
      >Unsupported function</Button>
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.httpError}}>HTTP error</Button>
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.aborted}}>Aborted call</Button>
    </div>
    <ul aria-live="polite">
      {{#each this.lines as |line|}}
        <li><code>{{line}}</code></li>
      {{/each}}
    </ul>
  </template>
}
