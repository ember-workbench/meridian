import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { here } from '@meridian-ts/here'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import HereExample from './examples/here.gts'
import source from './examples/here.gts?raw'
import { Table } from '@ember-joinery/ember'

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
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Option</t.Head><t.Head
          scope="col"
        >Function</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Head scope="row"><code>apiKey</code></t.Head><t.Cell>The HERE API key. The adapter
          sends it as the
          <code>apiKey</code>
          query parameter.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your proxy. The adapter then
          sends no key.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Function</t.Head><t.Head scope="col">HERE service</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>geocoding.forward</code></t.Cell><t.Cell>Geocoding &amp; Search v7,
          <code>/geocode</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>geocoding.reverse</code></t.Cell><t.Cell>Geocoding &amp; Search v7,
          <code>/revgeocode</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>geocoding.autocomplete</code></t.Cell><t.Cell>Geocoding &amp; Search v7,
          <code>/autosuggest</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>places.search</code></t.Cell><t.Cell>Geocoding &amp; Search v7,
          <code>/discover</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>places.nearby</code></t.Cell><t.Cell>Geocoding &amp; Search v7,
          <code>/browse</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>places.details</code></t.Cell><t.Cell>Geocoding &amp; Search v7,
          <code>/lookup</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.directions</code></t.Cell><t.Cell>Routing v8</t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.isochrone</code></t.Cell><t.Cell>Isoline Routing v8</t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.matrix</code></t.Cell><t.Cell>Matrix Routing v8, flexible mode,
          synchronous</t.Cell></t.Row>
      <t.Row><t.Cell><code>staticMap.url</code></t.Cell><t.Cell>Map Image API v3</t.Cell></t.Row>
    </t.Body>
  </Table>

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
