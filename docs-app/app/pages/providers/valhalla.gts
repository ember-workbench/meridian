import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { valhalla } from '@meridian-ts/valhalla'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import ValhallaExample from './examples/valhalla.gts'
import source from './examples/valhalla.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/valhalla`

const COPY = `npx @meridian-ts/cli add valhalla`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { valhalla } from '@meridian-ts/valhalla'

const provider = valhalla({ url: 'https://valhalla.example.com' })
export const meridian = defineMeridian({ routing: provider, elevation: provider })

const routes = await meridian.routing.directions([
  { lat: 49.2827, lng: -123.1207 },
  { lat: 49.2845, lng: -123.1162 },
])`

const PROVIDER = valhalla()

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
      <t.Row><t.Head scope="row"><code>url</code></t.Head><t.Cell>The root URL of your Valhalla
          server. The default is the public demo server,
          <code>https://valhalla1.openstreetmap.de</code>. Use the demo server only for tests.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your proxy.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />

  <h2>Limits and decisions</h2>
  <ul>
    <li>The modes
      <code>drive</code>,
      <code>walk</code>
      and
      <code>bike</code>
      are the Valhalla costing models
      <code>auto</code>,
      <code>pedestrian</code>
      and
      <code>bicycle</code>.</li>
    <li>With
      <code>alternatives: true</code>,
      <code>routing.directions</code>
      asks for one alternate route.</li>
    <li><code>routing.isochrone</code>
      gives one polygon for each value in
      <code>minutes</code>
      and
      <code>meters</code>. The default is one contour of 10 minutes.</li>
    <li><code>elevation.at</code>
      gives
      <code>NaN</code>
      for a coordinate that the server has no elevation data for.</li>
  </ul>

  <h2>Key</h2>
  <p>
    The provider needs no key. To use your own Valhalla server, pass its root URL as
    <code>url</code>.
  </p>

  <h2>Example</h2>
  <Example @title="A bicycle route with Valhalla" @source={{source}}><ValhallaExample /></Example>
</template>
