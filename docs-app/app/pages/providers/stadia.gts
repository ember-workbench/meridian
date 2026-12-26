import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { stadia } from '@meridian-ts/stadia'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import StadiaExample from './examples/stadia.gts'
import source from './examples/stadia.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/stadia`

const COPY = `npx @meridian-ts/cli add stadia`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { stadia } from '@meridian-ts/stadia'

const provider = stadia({ apiKey: 'YOUR_KEY' })
export const meridian = defineMeridian({
  geocoding: provider,
  places: provider,
  routing: provider,
  elevation: provider,
  timezone: provider,
  staticMap: provider,
})

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')`

const PROVIDER = stadia()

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
      <t.Row><t.Head scope="row"><code>apiKey</code></t.Head><t.Cell>The API key. The adapter sends
          it as the
          <code>api_key</code>
          query parameter.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your proxy. The adapter then
          sends no key.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />

  <h2>Limits and decisions</h2>
  <ul>
    <li>Geocoding and places use the hosted Pelias. The place functions search the
      <code>venue</code>
      layer and ignore
      <code>categories</code>. See the
      <LinkTo @route="page" @models={{array "providers" "pelias"}}>Pelias</LinkTo>
      page.</li>
    <li>Routing and elevation use the hosted Valhalla. See the
      <LinkTo @route="page" @models={{array "providers" "valhalla"}}>Valhalla</LinkTo>
      page.</li>
    <li><code>staticMap.url</code>: the default
      <code>style</code>
      is
      <code>alidade_smooth</code>. The image comes from the tile server,
      <code>tiles.stadiamaps.com</code>.</li>
  </ul>

  <h2>Key</h2>
  <p>
    A browser on a domain that you registered with Stadia Maps needs no key. For other callers, pass
    <code>apiKey</code>. Or, to keep the key on your server, pass the URL of your proxy as
    <code>baseUrl</code>. The
    <a href="https://docs.stadiamaps.com/authentication/">authentication page</a>
    of Stadia Maps has the procedure.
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
  <Example
    @title="Geocoding, time zone and static map with Stadia Maps"
    @source={{source}}
    @map={{false}}
  >
    <:default><StadiaExample /></:default>
    <:note>Recorded response. Add your key to call the live API:
      <code>stadia({ apiKey: 'YOUR_KEY' })</code>.</:note>
  </Example>
</template>
