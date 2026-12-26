import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { nominatim } from '@meridian-ts/nominatim'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import NominatimExample from './examples/nominatim.gts'
import source from './examples/nominatim.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/nominatim`

const COPY = `npx @meridian-ts/cli add nominatim`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { nominatim } from '@meridian-ts/nominatim'

export const meridian = defineMeridian({
  geocoding: nominatim({ email: 'maps@example.com' }),
})

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')`

const PROVIDER = nominatim()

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
      <t.Row><t.Head scope="row"><code>email</code></t.Head><t.Cell>A contact address. The public
          server asks for one in each request.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your own Nominatim server, or
          your proxy. The default is
          <code>https://nominatim.openstreetmap.org</code>.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />

  <h2>Limits and decisions</h2>
  <ul>
    <li>There is no
      <code>geocoding.autocomplete</code>. The
      <a href="https://operations.osmfoundation.org/policies/nominatim/">usage policy</a>
      of the public server does not permit search-as-you-type. Use
      <LinkTo @route="page" @models={{array "providers" "photon"}}>Photon</LinkTo>
      for that.</li>
    <li><code>forward</code>
      sends
      <code>limit</code>,
      <code>language</code>,
      <code>countries</code>
      and
      <code>bbox</code>. With
      <code>bbox</code>, the server gives only results in the bounds. The adapter does not send
      <code>proximity</code>.</li>
    <li><code>reverse</code>
      gives one place, or an empty list when the server cannot find an address.</li>
    <li>The id of a place is the OpenStreetMap type letter and id, for example
      <code>W37063023</code>. A category is the OpenStreetMap category and type, for example
      <code>leisure:park</code>.</li>
  </ul>

  <h2>Key</h2>
  <p>
    The provider needs no key. Obey the usage policy of the public server, or use your own server
    with
    <code>baseUrl</code>.
  </p>

  <h2>Example</h2>
  <p>The request starts when you submit the form. The example makes no request while you type.</p>
  <Example @title="Forward geocoding with Nominatim" @source={{source}}>
    <NominatimExample />
  </Example>
</template>
