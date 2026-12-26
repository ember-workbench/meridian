import Code from 'docs-app/components/code'

const INSTALL = `pnpm add -D @meridian-ts/test-support @harnessed-ts/ember @harnessed-ts/should`

const SETUP = `// tests/test-helper.ts: once, for the .should matchers
import '@harnessed-ts/should/register'`

const TEST = `import { module, test } from 'qunit'
import { render } from '@ember/test-helpers'
import { setupRenderingTest } from 'ember-qunit'
import { ember } from '@harnessed-ts/ember'
import { MapHarness, PlaceAutocompleteHarness } from '@meridian-ts/test-support'
import StoreFinder from 'my-app/components/store-finder'

module('StoreFinder', function (hooks) {
  setupRenderingTest(hooks)

  test('a selected place moves the map', async function () {
    await render(<template><StoreFinder /></template>)

    const search = PlaceAutocompleteHarness.named(ember(), 'Find a store')
    await search.type('Main St')
    await search.options().should.deep.equal(['Main Street store'])
    await search.select(/Main Street/)

    const map = new MapHarness(ember())
    await map.markers().count().should.equal(1)
    await map.popups().text().should.equal('Main Street store')
  })
})`

const CANVAS = `// A layer is pixels in the WebGL canvas: the harness reads it through the map instance.
let instance
const onLoad = (map) => (instance = map)
await render(<template><StoreMap @onLoad={{onLoad}} /></template>)

const map = new MapHarness(ember())
await map.layerType(instance, 'stores').should.equal('circle')
await map.navigation().zoomIn()
await map.zoom(instance).should.be.above(12)`

const PROVIDER = `// A fake provider: an object with the functions of the capability.
const geocoding = {
  autocomplete: async () => [
    { id: 'a', name: 'Main Street store', label: 'Main Street store',
      location: { lat: 49.28, lng: -123.12 }, raw: {} },
  ],
}`

<template>
  <p>
    <code>@meridian-ts/test-support</code>
    has a test harness for each part of a map that is HTML. These parts are markers, popups,
    controls, the place search and the route steps. A harness drives a component as a person does.
    Your test calls
    <code>search.select('Main Street')</code>
    and does not know the markup.
  </p>
  <Code @code={{INSTALL}} @lang="bash" />
  <p>
    Import
    <code>@harnessed-ts/should/register</code>
    once in the test setup file. Then each harness method has
    <code>.should</code>
    matchers.
  </p>
  <Code @code={{SETUP}} @lang="typescript" />

  <h2>A test with harnesses</h2>
  <p>
    The harnesses use
    <a href="https://ember-workbench.dev/harnessed/">harnessed</a>. In an Ember test, give each
    harness the
    <code>ember()</code>
    driver. The same harness also runs in a Playwright test and in a Jig story.
  </p>
  <Code @code={{TEST}} @lang="glimmer-ts" />

  <h2>The harnesses</h2>
  <table>
    <thead><tr><th scope="col">Harness</th><th scope="col">Component</th><th
          scope="col"
        >Methods</th></tr></thead>
    <tbody>
      <tr><td><code>MapHarness</code></td><td><code>&lt;MeridianMap&gt;</code></td><td><code
          >isShown</code>,
          <code>markers</code>,
          <code>popups</code>,
          <code>navigation</code>,
          <code>geocoder</code>
          and the other controls;
          <code>layerType</code>
          and
          <code>zoom</code>
          through the map instance</td></tr>
      <tr><td><code>MarkerHarness</code></td><td><code>&lt;map.Marker&gt;</code></td><td><code
          >click</code>,
          <code>text</code>,
          <code>count</code>,
          <code>nth</code></td></tr>
      <tr><td><code>PopupHarness</code></td><td><code>&lt;map.Popup&gt;</code></td><td><code
          >text</code>,
          <code>close</code>,
          <code>hasCloseButton</code></td></tr>
      <tr><td><code>NavigationControlHarness</code></td><td><code
          >&lt;map.NavigationControl&gt;</code></td><td><code>zoomIn</code>,
          <code>zoomOut</code>,
          <code>resetNorth</code>,
          <code>hasCompass</code></td></tr>
      <tr><td><code>GeolocateControlHarness</code>,
          <code>FullscreenControlHarness</code>,
          <code>GlobeControlHarness</code>,
          <code>TerrainControlHarness</code>,
          <code>LogoControlHarness</code></td><td>the other controls</td><td><code>toggle</code>,
          the state of the control, and
          <code>isAvailable</code>
          for geolocation</td></tr>
      <tr><td><code>PlaceAutocompleteHarness</code></td><td><code
          >&lt;PlaceAutocomplete&gt;</code></td><td><code>type</code>,
          <code>options</code>,
          <code>press</code>,
          <code>activeOption</code>,
          <code>select</code>,
          <code>value</code>,
          <code>isExpanded</code>,
          <code>emptyText</code>,
          <code>error</code></td></tr>
      <tr><td><code>GeocoderControlHarness</code></td><td><code
          >&lt;map.GeocoderControl&gt;</code></td><td>the same as
          <code>PlaceAutocompleteHarness</code></td></tr>
      <tr><td><code>DirectionsStepsHarness</code></td><td><code
          >&lt;DirectionsSteps&gt;</code></td><td><code>steps</code>,
          <code>stepCount</code></td></tr>
    </tbody>
  </table>
  <p>
    Each harness finds its component by its role and its accessible name. A map with another
    <code>locale</code>
    has other names: each harness has
    <code>named(env, name)</code>.
  </p>

  <h2>The canvas</h2>
  <p>
    Sources, layers, clusters, the route line, draw shapes and deck.gl layers are pixels in the
    WebGL canvas. No DOM query can read them. Get the map instance with
    <code>@onLoad</code>. Give it to
    <code>MapHarness</code>:
    <code>layerType</code>
    and
    <code>zoom</code>
    read the map through it. These two methods work only when the test and the map are in the same
    process. They work in an Ember test or a Jig story, not in a Playwright test.
  </p>
  <Code @code={{CANVAS}} @lang="glimmer-ts" />

  <h2>Providers in a test</h2>
  <p>
    A test must not call a live provider. Give the component a fake provider, or give the adapter a
    <code>fetch</code>
    that answers from a recorded response.
  </p>
  <Code @code={{PROVIDER}} @lang="typescript" />
</template>
