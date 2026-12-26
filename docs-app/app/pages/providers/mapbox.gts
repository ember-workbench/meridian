import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { mapbox } from '@meridian-ts/mapbox'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import MapboxExample from './examples/mapbox.gts'
import source from './examples/mapbox.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/mapbox`

const COPY = `npx @meridian-ts/cli add mapbox`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { mapbox } from '@meridian-ts/mapbox'

const provider = mapbox({ accessToken: 'YOUR_MAPBOX_ACCESS_TOKEN' })

export const meridian = defineMeridian({
  geocoding: provider,
  places: provider,
  routing: provider,
  staticMap: provider,
})

const places = await meridian.geocoding.forward('Los Angeles')`

const PROVIDER = mapbox()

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
      <t.Row><t.Head scope="row"><code>accessToken</code></t.Head><t.Cell>The Mapbox access token.
          The adapter sends it as the
          <code>access_token</code>
          query parameter. Omit it when
          <code>baseUrl</code>
          is your proxy.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your proxy. The adapter then
          sends no token.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />

  <h2>Limits and decisions</h2>
  <ul>
    <li>There is no
      <code>elevation</code>. Mapbox has no endpoint that gives the elevation of a point.</li>
    <li><code>places.details</code>
      sends a new
      <code>session_token</code>
      with each request. Mapbox makes this parameter mandatory, and counts each request as one
      search session.</li>
    <li><code>places.nearby</code>
      accepts one category. Without a category, it uses the reverse lookup of the Search Box API,
      and ignores
      <code>radius</code>.</li>
    <li><code>routing.isochrone</code>
      needs
      <code>minutes</code>
      or
      <code>meters</code>. It makes one request for
      <code>minutes</code>
      and one request for
      <code>meters</code>.</li>
    <li><code>geocoding.reverse</code>
      applies
      <code>limit</code>
      to the results.</li>
    <li><code>staticMap.url</code>: the default
      <code>style</code>
      is
      <code>mapbox/streets-v12</code>.</li>
  </ul>

  <h2>Key</h2>
  <p>
    To restrict the token, make a token for your application. Then add
    <a href="https://docs.mapbox.com/accounts/guides/tokens/#url-restrictions">URL restrictions</a>
    to the token. To keep the token on your server, pass the URL of your proxy as
    <code>baseUrl</code>. Omit
    <code>accessToken</code>.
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
  <Example @title="Geocoding and directions with Mapbox" @source={{source}} @map={{false}}>
    <:default><MapboxExample /></:default>
    <:note>Recorded response. Add your token to call the live API:
      <code>mapbox({ accessToken: 'YOUR_TOKEN' })</code>.</:note>
  </Example>
</template>
