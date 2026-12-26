import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { here } from '@meridian-ts/here'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import HereExample from './examples/here.gts'
import source from './examples/here.gts?raw'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/here`

const COPY = `npx @meridian-ts/cli add here`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { here } from '@meridian-ts/here'

const provider = here({ apiKey: 'YOUR_KEY' })
export const meridian = defineMeridian({
  geocoding: provider,
  places: provider,
  routing: provider,
  staticMap: provider,
})

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')`

const PROVIDER = here()

<template>
  <h2>Install</h2>
  <Code @code={{INSTALL}} @lang="bash" />
  <p>
    Or copy the source of the adapter into your app, so that you can change it (<LinkTo
      @route="page"
      @models={{array "start" "copy"}}
    >Copy the source</LinkTo>):
  </p>
  <Code @code={{COPY}} @lang="bash" />
  <Code @code={{CONFIG}} @lang="typescript" />

  <h2>Options</h2>
  <table>
    <thead><tr><th scope="col">Option</th><th scope="col">Function</th></tr></thead>
    <tbody>
      <tr><th scope="row"><code>apiKey</code></th><td>The HERE API key. The adapter sends it as the
          <code>apiKey</code>
          query parameter.</td></tr>
      <tr><th scope="row"><code>baseUrl</code></th><td>Your proxy. The adapter then sends no key.</td></tr>
      <tr><th scope="row"><code>fetch</code></th><td>A replacement for the global
          <code>fetch</code>, for a test.</td></tr>
    </tbody>
  </table>

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />
  <table>
    <thead><tr><th scope="col">Function</th><th scope="col">HERE service</th></tr></thead>
    <tbody>
      <tr><td><code>geocoding.forward</code></td><td>Geocoding &amp; Search v7,
          <code>/geocode</code></td></tr>
      <tr><td><code>geocoding.reverse</code></td><td>Geocoding &amp; Search v7,
          <code>/revgeocode</code></td></tr>
      <tr><td><code>geocoding.autocomplete</code></td><td>Geocoding &amp; Search v7,
          <code>/autosuggest</code></td></tr>
      <tr><td><code>places.search</code></td><td>Geocoding &amp; Search v7,
          <code>/discover</code></td></tr>
      <tr><td><code>places.nearby</code></td><td>Geocoding &amp; Search v7,
          <code>/browse</code></td></tr>
      <tr><td><code>places.details</code></td><td>Geocoding &amp; Search v7,
          <code>/lookup</code></td></tr>
      <tr><td><code>routing.directions</code></td><td>Routing v8</td></tr>
      <tr><td><code>routing.isochrone</code></td><td>Isoline Routing v8</td></tr>
      <tr><td><code>routing.matrix</code></td><td>Matrix Routing v8, flexible mode, synchronous</td></tr>
      <tr><td><code>staticMap.url</code></td><td>Map Image API v3</td></tr>
    </tbody>
  </table>

  <h2>Limits and decisions</h2>
  <ul>
    <li><code>geocoding.autocomplete</code>
      and
      <code>places.search</code>
      need the
      <code>proximity</code>
      or the
      <code>bbox</code>
      option: HERE needs a search center. Without one, they throw
      <code>MeridianError</code>. HERE permits only one of the two, so
      <code>bbox</code>
      has priority. With
      <code>bbox</code>, the adapter filters the results by
      <code>countries</code>.</li>
    <li><code>geocoding.autocomplete</code>
      uses
      <code>/autosuggest</code>, because a result of
      <code>/autocomplete</code>
      has no position. The adapter removes the query suggestions, which have no position.</li>
    <li><code>geocoding.forward</code>
      filters the results by
      <code>bbox</code>, and
      <code>places.search</code>
      filters the results by
      <code>categories</code>. HERE has no such parameters for these endpoints.</li>
    <li><code>categories</code>
      are HERE category ids, for example
      <code>700-7600-0116</code>, in options and in results.</li>
    <li>HERE gives ISO 3166-1 alpha-3 country codes. The adapter has a table of all 249 countries,
      and changes each code to and from alpha-2.</li>
    <li><code>routing.directions</code>
      asks for 3 alternatives when
      <code>alternatives</code>
      is
      <code>true</code>. The route geometry is HERE Flexible Polyline. The package exports its
      decoder as
      <code>decodeFlexPolyline</code>.</li>
    <li><code>routing.isochrone</code>
      makes one request for
      <code>minutes</code>
      and one for
      <code>meters</code>.</li>
    <li><code>routing.matrix</code>
      uses the flexible mode (<code>regionDefinition: world</code>). HERE limits the size of a
      synchronous flexible matrix. See the HERE documentation.</li>
    <li><code>staticMap.url</code>:
      <code>style</code>
      is a HERE style, for example
      <code>explore.day</code>. Each marker is a default pin.</li>
    <li>HERE has no elevation, time zone or IP location function in these APIs.</li>
  </ul>

  <h2>Key</h2>
  <p>
    The provider sends the key as the
    <code>apiKey</code>
    query parameter. To restrict the key, add trusted domains to your application in the Access
    Manager of the HERE platform. Then enable the domains.
  </p>
  <p>
    HERE uses one host for each service, so a proxy must select the host from the path. The table is
    on the
    <LinkTo @route="page" @models={{array "providers" "keys-and-proxy"}}>Keys and a proxy</LinkTo>
    page.
  </p>

  <p role="note">
    <strong>Warning:</strong>
    without
    <code>baseUrl</code>, the URL that
    <code>staticMap.url</code>
    gives contains the key. Use a key that you restricted at the provider, or a proxy. A proxy must
    send the path without change. It must not decode
    <code>%2F</code>
    in a path.
  </p>

  <h2>Example</h2>
  <Example @title="Geocoding and autocomplete with HERE" @source={{source}} @map={{false}}>
    <:default><HereExample /></:default>
    <:note>Recorded response. Add your key to call the live API:
      <code>here({ apiKey: 'YOUR_KEY' })</code>.</:note>
  </Example>
</template>
