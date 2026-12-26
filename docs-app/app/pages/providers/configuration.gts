import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Supports from './examples/supports.gts'
import supportsSource from './examples/supports.gts?raw'
import Errors from './examples/errors.gts'
import errorsSource from './examples/errors.gts?raw'
import Coordinates from './examples/coordinates.gts'
import coordinatesSource from './examples/coordinates.gts?raw'
import { Table } from '@ember-joinery/ember'

const CONFIG = `// app/meridian.ts
import { defineMeridian } from '@meridian-ts/core'
import { photon } from '@meridian-ts/photon'
import { valhalla } from '@meridian-ts/valhalla'
import { mapbox } from '@meridian-ts/mapbox'

const routing = valhalla({ url: 'https://valhalla.example.com' })

export const meridian = defineMeridian({
  geocoding: photon(),
  routing,
  elevation: routing,
  places: mapbox({ baseUrl: '/api/geo/mapbox' }), // your proxy has the token
})`

const USE = `import { meridian } from 'my-app/meridian'

const [place] = await meridian.geocoding.forward('Stanley Park, Vancouver')
place.location // { lat: 49.3020684, lng: -123.1413263 }`

const FAKE = `import { defineMeridian, type Provider } from '@meridian-ts/core'

// A fake adapter for a test: an object with a name and the functions that the test uses.
const fake: Provider = {
  name: 'fake',
  geocoding: {
    forward: async () => [
      { id: '1', name: 'Home', label: 'Home', location: { lat: 49.28, lng: -123.12 }, raw: null },
    ],
  },
}

const meridian = defineMeridian({ geocoding: fake })`

const HIDE = `{{#if (meridian.supports "geocoding.autocomplete")}}
  <PlaceAutocomplete @provider={{meridian.geocoding}} @onSelect={{this.select}} />
{{/if}}`

const CATCH = `import { ProviderError, UnsupportedCapabilityError } from '@meridian-ts/core'

try {
  await meridian.routing.isochrone(home, { minutes: [10] })
} catch (error) {
  if (error instanceof UnsupportedCapabilityError) {
    // error.provider is 'google', error.capability is 'routing.isochrone'
  } else if (error instanceof ProviderError) {
    // error.status is the HTTP status. error.body is the response body of the provider.
  } else {
    throw error
  }
}`

const ABORT = `const controller = new AbortController()

const places = meridian.geocoding.forward('Stanley Park', { signal: controller.signal })

// The request stops, and the promise rejects with the AbortError of \`fetch\`.
controller.abort()`

const Capabilities = <template>
  <h2>One provider for each capability</h2>
  <p>
    <code>defineMeridian</code>
    selects one provider for each capability. A provider is the object that an adapter function
    gives, for example
    <code>photon()</code>. One provider can do more than one capability.
  </p>
  <Code @code={{CONFIG}} @lang="typescript" />
  <p>
    The result is a plain, frozen object. Import it where you need it. There is no service and no
    owner lookup. Thus the same module works in a component, a route and a Node script.
  </p>
  <Code @code={{USE}} @lang="typescript" />
  <p>
    The capabilities are
    <code>geocoding</code>,
    <code>places</code>,
    <code>routing</code>,
    <code>elevation</code>,
    <code>timezone</code>,
    <code>staticMap</code>
    and
    <code>ipLocation</code>.
    <code>meridian.providers</code>
    gives the provider of each capability.
  </p>
</template>

const SupportsCheck = <template>
  <h2>Find what the provider supports</h2>
  <p>
    An adapter has only the functions that its provider has.
    <code>meridian.supports(name)</code>
    gives
    <code>true</code>
    when the configured provider has the function. Use it to hide a feature. The
    <LinkTo @route="page" @models={{array "providers" "support-table"}}>support table</LinkTo>
    shows the functions of each adapter.
  </p>
  <Example @title="The functions of one configuration" @source={{supportsSource}} @map={{false}}>
    <Supports />
  </Example>
  <Code @code={{HIDE}} @lang="handlebars" />
</template>

const ErrorHandling = <template>
  <h2>Errors</h2>
  <p>
    Each error is a subclass of
    <code>MeridianError</code>. A function gives its error as a rejected promise. The one exception
    is
    <code>staticMap.url</code>: it is synchronous, so it throws.
  </p>
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Error</t.Head><t.Head scope="col">Cause</t.Head><t.Head
          scope="col"
        >Properties</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row>
        <t.Head scope="row"><code>MeridianConfigError</code></t.Head>
        <t.Cell>The configuration has no provider for the capability.</t.Cell>
        <t.Cell><code>message</code></t.Cell>
      </t.Row>
      <t.Row>
        <t.Head scope="row"><code>UnsupportedCapabilityError</code></t.Head>
        <t.Cell>The configured provider does not have the function.</t.Cell>
        <t.Cell><code>provider</code>, <code>capability</code></t.Cell>
      </t.Row>
      <t.Row>
        <t.Head scope="row"><code>ProviderError</code></t.Head>
        <t.Cell>The provider gave an HTTP error, or a body that is not the documented response.</t.Cell>
        <t.Cell><code>provider</code>, <code>status</code>, <code>body</code></t.Cell>
      </t.Row>
      <t.Row>
        <t.Head scope="row"><code>MeridianError</code></t.Head>
        <t.Cell>An argument is not valid. A value is not a coordinate, or an id or a style can
          change the path of the URL. Or the request failed before a response came. The message then
          has the URL without its query.</t.Cell>
        <t.Cell><code>message</code></t.Cell>
      </t.Row>
    </t.Body>
  </Table>
  <Example @title="The errors" @source={{errorsSource}} @map={{false}}><Errors /></Example>
  <Code @code={{CATCH}} @lang="typescript" />
</template>

const AbortSignals = <template>
  <h2>Abort signals</h2>
  <p>
    Each function that makes a request accepts
    <code>signal</code>
    in its last argument. The adapter passes the signal to
    <code>fetch</code>. The
    <LinkTo @route="page" @models={{array "providers" "templates"}}><code>query</code>
      resource</LinkTo>
    makes the signal for you.
  </p>
  <Code @code={{ABORT}} @lang="typescript" />
</template>

const CoordinateForms = <template>
  <h2>Coordinates</h2>
  <p>
    An argument accepts each
    <code>LngLatLike</code>
    form:
    <code>{ lat, lng }</code>,
    <code>{ lat, lon }</code>,
    <code>{ latitude, longitude }</code>
    and the
    <code>[lng, lat]</code>
    array of GeoJSON. A result always has
    <code>{ lat, lng }</code>.
  </p>
  <p>
    The types are structural. Thus an object from another library is a valid argument when it has
    <code>lat</code>
    and
    <code>lng</code>. A
    <a href="https://ember-workbench.dev/millwork/">Millwork</a>
    value object works with no bridge between the two libraries. Examples are a
    <code>latlng</code>
    value and a
    <code>geohash</code>
    value.
    <code>toLngLat</code>
    and
    <code>toLatLng</code>
    change each form. They throw
    <code>MeridianError</code>
    for a value that is not a coordinate.
  </p>
  <Example @title="Each coordinate form" @source={{coordinatesSource}} @map={{false}}>
    <Coordinates />
  </Example>
</template>

<template>
  <Capabilities />

  <h2>A fake adapter for a test</h2>
  <p>
    An adapter is an object with a
    <code>name</code>
    and the functions of its capabilities. A test gives an object with the same functions. No test
    of your application calls a provider.
  </p>
  <Code @code={{FAKE}} @lang="typescript" />

  <SupportsCheck />

  <ErrorHandling />

  <AbortSignals />

  <CoordinateForms />
</template>
