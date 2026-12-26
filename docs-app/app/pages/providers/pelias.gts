import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { pelias } from '@meridian-ts/pelias'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import PeliasExample from './examples/pelias.gts'
import source from './examples/pelias.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/pelias`

const COPY = `npx @meridian-ts/cli add pelias`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { pelias } from '@meridian-ts/pelias'

const provider = pelias({ apiKey: 'YOUR_KEY' })
export const meridian = defineMeridian({ geocoding: provider, places: provider })

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')`

const OWN = `// Your own Pelias server needs no key.
const provider = pelias({ url: 'https://pelias.example.com' })`

const PROVIDER = pelias()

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
      <t.Row><t.Head scope="row"><code>url</code></t.Head><t.Cell>The root URL of the Pelias server.
          The default is the hosted server of Geocode Earth,
          <code>https://api.geocode.earth</code>, which needs a key.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>apiKey</code></t.Head><t.Cell>The key of a hosted server. The
          adapter sends it as the
          <code>api_key</code>
          query parameter.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your proxy, which adds the
          key. The adapter then sends no key.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>
  <Code @code={{OWN}} @lang="typescript" />

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />

  <h2>Limits and decisions</h2>
  <ul>
    <li>The place functions search the
      <code>venue</code>
      layer.</li>
    <li>Pelias has no documented category filter, so the place functions ignore
      <code>categories</code>.</li>
    <li><code>places.nearby</code>
      uses
      <code>/v1/reverse</code>, which permits a radius of 5 km at most.</li>
    <li><code>places.details</code>
      gives a
      <code>MeridianError</code>
      for an id that the server cannot find. The server gives an empty list for such an id, not an
      error.</li>
  </ul>

  <h2>Key</h2>
  <p>
    Your own Pelias server needs no key. For a hosted server, keep the key on your server: pass the
    URL of your proxy as
    <code>baseUrl</code>.
  </p>

  <p>
    A proxy must send the path without change. It must not decode
    <code>%2F</code>
    in a path.
  </p>

  <h2>Example</h2>
  <Example @title="Autocomplete with Pelias" @source={{source}} @map={{false}}>
    <:default><PeliasExample /></:default>
    <:note>Recorded response. Add your key to call the live API:
      <code>pelias({ apiKey: 'YOUR_KEY' })</code>.</:note>
  </Example>
</template>
