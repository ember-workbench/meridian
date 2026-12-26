import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { photon } from '@meridian-ts/photon'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import PhotonExample from './examples/photon.gts'
import source from './examples/photon.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/photon`

const COPY = `npx @meridian-ts/cli add photon`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { photon } from '@meridian-ts/photon'

export const meridian = defineMeridian({ geocoding: photon() })

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')`

const PROVIDER = photon()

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
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your own Photon server, or
          your proxy. The default is
          <code>https://photon.komoot.io</code>.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />

  <h2>Limits and decisions</h2>
  <ul>
    <li>Photon is for search-as-you-type. Thus
      <code>autocomplete</code>
      and
      <code>forward</code>
      are the same request.</li>
    <li>The two functions send
      <code>limit</code>,
      <code>language</code>,
      <code>proximity</code>
      and
      <code>bbox</code>. Photon has no country filter, so the adapter filters the results by
      <code>countries</code>.</li>
    <li><code>reverse</code>
      sends
      <code>limit</code>
      and
      <code>language</code>.</li>
    <li>A category is the OpenStreetMap key and value, for example
      <code>leisure:park</code>.</li>
  </ul>

  <h2>Key</h2>
  <p>
    The provider needs no key. To use your own server or a proxy, pass
    <code>baseUrl</code>.
  </p>

  <h2>Example</h2>
  <p>
    The search box is
    <code>&lt;map.GeocoderControl&gt;</code>. It calls
    <code>geocoding.autocomplete</code>
    while you type.
  </p>
  <Example @title="Search-as-you-type with Photon" @source={{source}}><PhotonExample /></Example>
</template>
