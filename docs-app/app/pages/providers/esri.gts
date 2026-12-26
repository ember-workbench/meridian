import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { esri } from '@meridian-ts/esri'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import EsriExample from './examples/esri.gts'
import source from './examples/esri.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/esri`

const COPY = `npx @meridian-ts/cli add esri`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { esri } from '@meridian-ts/esri'

const provider = esri({ apiKey: 'YOUR_API_KEY' })

export const meridian = defineMeridian({ geocoding: provider, routing: provider })

const places = await meridian.geocoding.forward('380 New York St, Redlands, CA')`

// The key is mandatory in the options type. No request uses this empty key.
const PROVIDER = esri({ apiKey: '' })

const Setup = <template>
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
      <t.Row><t.Head scope="row"><code>apiKey</code></t.Head><t.Cell>An ArcGIS API key or access
          token. It is mandatory.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your proxy. The adapter then
          sends no key, and each service keeps a path prefix.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>
</template>

const Services = <template>
  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Function</t.Head><t.Head scope="col">Service and operation</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>geocoding.forward</code></t.Cell><t.Cell>Geocoding,
          <code>findAddressCandidates</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>geocoding.reverse</code></t.Cell><t.Cell>Geocoding,
          <code>reverseGeocode</code>. It gives one address.</t.Cell></t.Row>
      <t.Row><t.Cell><code>places.search</code></t.Cell><t.Cell>Places,
          <code>within-extent</code>
          or
          <code>near-point</code>, with
          <code>searchText</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>places.nearby</code></t.Cell><t.Cell>Places,
          <code>near-point</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>places.details</code></t.Cell><t.Cell>Places,
          <code>/places/{placeId}</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.directions</code></t.Cell><t.Cell>Routing,
          <code>solve</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.isochrone</code></t.Cell><t.Cell>Routing,
          <code>solveServiceArea</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.matrix</code></t.Cell><t.Cell>Routing,
          <code>solveODCostMatrix</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>elevation.at</code></t.Cell><t.Cell>Elevation,
          <code>at-many-points</code>. The limit is 100 coordinates.</t.Cell></t.Row>
    </t.Body>
  </Table>
</template>

const Limits = <template>
  <h2>Limits and decisions</h2>
  <ul>
    <li>The adapter has no
      <code>geocoding.autocomplete</code>. The
      <code>suggest</code>
      operation gives text and a
      <code>magicKey</code>, but no position. One more billed
      <code>findAddressCandidates</code>
      request for each suggestion gives the position, so the adapter does not hide that cost.</li>
    <li>The Geocoding service gives an alpha-3 country code. The adapter gives
      <code>address.country</code>
      and no
      <code>address.countryCode</code>
      for a geocoding result. The
      <code>countries</code>
      option goes to the
      <code>sourceCountry</code>
      parameter without change.</li>
    <li><code>places.search</code>
      needs
      <code>bbox</code>
      (the limit is 20 km for each side) or
      <code>proximity</code>.
      <code>bbox</code>
      has priority.
      <code>categories</code>
      are Places category ids.</li>
    <li>The id of a geocoding result is not a Places id.
      <code>places.details</code>
      accepts the ids from
      <code>places.search</code>
      and
      <code>places.nearby</code>
      only.</li>
    <li>The travel modes are
      <code>drive</code>
      and
      <code>walk</code>.
      <code>walk</code>
      sends the "Walking Time" travel mode from the ArcGIS documentation.
      <code>bike</code>
      gives a
      <code>MeridianError</code>.</li>
    <li><code>routing.directions</code>
      gives one route with one leg.
      <code>alternatives</code>
      has no effect.</li>
    <li><code>routing.isochrone</code>
      accepts
      <code>minutes</code>
      or
      <code>meters</code>, not the two together.
      <code>minutes</code>
      has priority.
      <code>meters</code>
      is available for
      <code>drive</code>
      only.</li>
    <li><code>routing.matrix</code>
      gives
      <code>null</code>
      for a pair that has no route.</li>
    <li>An ArcGIS service can give HTTP 200 with an
      <code>error</code>
      object in the body. The adapter changes that response into a
      <code>ProviderError</code>. Its
      <code>status</code>
      is the
      <code>code</code>
      of the error (for example
      <code>498</code>
      for an invalid token).</li>
  </ul>
</template>

const Key = <template>
  <h2>Key</h2>
  <p>
    The adapter sends the key as the
    <code>token</code>
    query parameter. The elevation request sends it in the
    <code>X-Esri-Authorization</code>
    header. To restrict the key, open the
    <a
      href="https://developers.arcgis.com/documentation/security-and-authentication/api-key-authentication/"
    >API key credentials</a>
    of your ArcGIS account. Set the privileges (geocoding, places, routing, elevation), the
    referrers (your domains) and the expiration date of the key.
  </p>
  <p>
    With a proxy, each service keeps a path prefix. The table is on the
    <LinkTo @route="page" @models={{array "providers" "keys-and-proxy"}}>Keys and a proxy</LinkTo>
    page.
  </p>

  <p>
    A proxy must send the path without change. It must not decode
    <code>%2F</code>
    in a path.
  </p>
</template>

<template>
  <Setup />

  <Services />

  <Limits />

  <Key />

  <h2>Example</h2>
  <Example @title="Forward and reverse geocoding with Esri" @source={{source}} @map={{false}}>
    <:default><EsriExample /></:default>
    <:note>Recorded response. Add your key to call the live API:
      <code>esri({ apiKey: 'YOUR_API_KEY' })</code>.</:note>
  </Example>
</template>
