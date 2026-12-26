import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { google } from '@meridian-ts/google'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import GoogleExample from './examples/google.gts'
import source from './examples/google.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/google`

const COPY = `npx @meridian-ts/cli add google`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { google } from '@meridian-ts/google'

const provider = google({ apiKey: 'YOUR_KEY' })
export const meridian = defineMeridian({
  geocoding: provider,
  places: provider,
  routing: provider,
  elevation: provider,
  timezone: provider,
  staticMap: provider,
  ipLocation: provider,
})

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')`

const PROVIDER = google()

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
      <t.Row><t.Head scope="row"><code>apiKey</code></t.Head><t.Cell>The Google Maps Platform API
          key.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your proxy. The adapter then
          sends no key.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>
</template>

const Services = <template>
  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Function</t.Head><t.Head scope="col">Google service</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>geocoding.forward</code>, <code>geocoding.reverse</code></t.Cell><t.Cell
        >Geocoding API</t.Cell></t.Row>
      <t.Row><t.Cell><code>places.search</code>,
          <code>places.nearby</code>,
          <code>places.details</code></t.Cell><t.Cell>Places API (New)</t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.directions</code>, <code>routing.matrix</code></t.Cell><t.Cell
        >Routes API</t.Cell></t.Row>
      <t.Row><t.Cell><code>elevation.at</code></t.Cell><t.Cell>Elevation API</t.Cell></t.Row>
      <t.Row><t.Cell><code>timezone.at</code></t.Cell><t.Cell>Time Zone API</t.Cell></t.Row>
      <t.Row><t.Cell><code>staticMap.url</code></t.Cell><t.Cell>Maps Static API</t.Cell></t.Row>
      <t.Row><t.Cell><code>ipLocation.locate</code></t.Cell><t.Cell>Geolocation API</t.Cell></t.Row>
    </t.Body>
  </Table>
</template>

const Limits = <template>
  <h2>Limits and decisions</h2>
  <ul>
    <li>There is no
      <code>geocoding.autocomplete</code>. A prediction of Places Autocomplete has no coordinates,
      and a Meridian
      <code>Place</code>
      needs a location. One Place Details request for each prediction gives the coordinates. Each
      request has a cost, so the adapter does not send these requests. Use
      <code>places.search</code>
      for a text search.</li>
    <li>There is no
      <code>routing.isochrone</code>. Google has no such service.</li>
    <li><code>geocoding.forward</code>
      ignores
      <code>proximity</code>, and uses
      <code>bbox</code>
      as a bias: the Geocoding API has no more than that. The API has no limit parameter, so the
      adapter cuts the list. The adapter sends the country filter for one country, and filters the
      results for more than one.</li>
    <li><code>places.search</code>
      uses
      <code>proximity</code>
      as a bias circle of 50 km and
      <code>bbox</code>
      as a filter. It sends the first value of
      <code>categories</code>
      only, and it filters the results by
      <code>countries</code>.</li>
    <li><code>places.nearby</code>
      uses a radius of 1000 m when you give none.
      <code>categories</code>
      are Google place types, for example
      <code>restaurant</code>.</li>
    <li><code>staticMap.url</code>:
      <code>style</code>
      is the
      <code>maptype</code>
      (<code>roadmap</code>,
      <code>satellite</code>,
      <code>terrain</code>
      or
      <code>hybrid</code>). The adapter does not sign the URL.</li>
    <li><code>ipLocation.locate</code>
      gives a position only. The
      <code>name</code>
      and the
      <code>label</code>
      of the
      <code>Place</code>
      are the coordinates. Google uses the IP address of the computer that sends the request. With a
      proxy, that computer is your server, not the computer of the user.</li>
    <li><code>timezone.at</code>
      sends the current time as the
      <code>timestamp</code>
      that the API needs.</li>
  </ul>
</template>

const Key = <template>
  <h2>Key</h2>
  <p>
    Geocoding, Elevation, Time Zone, Maps Static and Geolocation get the key as the
    <code>key</code>
    query parameter. Places and Routes get it as the
    <code>X-Goog-Api-Key</code>
    header. The field mask of Places and Routes is the
    <code>fields</code>
    query parameter.
  </p>
  <p>
    To restrict the key, open the Google Maps Platform Credentials page of the Google Cloud console.
    Set an API restriction and an application restriction (websites or IP addresses) on the key.
    Google recommends the IP address restriction, and thus a proxy, for web services.
  </p>
  <p>
    Google uses four hosts, so a proxy must select the host from the path. The table is on the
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
</template>

<template>
  <p role="note">
    <strong>Warning:</strong>
    the Google Maps Platform Service Specific Terms say that a customer "must not use Google Maps
    Content" from the Geocoding API, the Places API, the Routes API or the Geolocation API "in
    conjunction with a non-Google map". A MapLibre map is a non-Google map. Read the current terms
    before you use this adapter:
    <a
      href="https://cloud.google.com/maps-platform/terms/maps-service-terms"
    >https://cloud.google.com/maps-platform/terms/maps-service-terms</a>
  </p>
  <p>
    The same terms permit the use of this content in an application that shows no map. The terms
    page had the date November 24, 2026 when Meridian added this adapter. The terms also limit how
    long you can keep the results.
  </p>

  <Setup />

  <Services />

  <Limits />

  <Key />

  <h2>Example</h2>
  <p>The example shows text only, and no map.</p>
  <Example @title="Geocoding, places and time zone with Google" @source={{source}} @map={{false}}>
    <:default><GoogleExample /></:default>
    <:note>Recorded response. Add your key to call the live API:
      <code>google({ apiKey: 'YOUR_KEY' })</code>.</:note>
  </Example>
</template>
