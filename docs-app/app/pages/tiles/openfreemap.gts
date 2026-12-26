import Example from 'docs-app/components/example'
import Code from 'docs-app/components/code'
import OpenFreeMap from './examples/openfreemap.gts'
import openFreeMapSource from './examples/openfreemap.gts?raw'
import { Table } from '@ember-joinery/ember'

const USAGE = `<MeridianMap
  @mapStyle="https://tiles.openfreemap.org/styles/liberty"
  @initialViewState={{hash lng=-123.12 lat=49.28 zoom=12}}
/>`

<template>
  <p>
    <a href="https://openfreemap.org/">OpenFreeMap</a>
    gives vector tiles and styles of the full planet from OpenStreetMap data. It is free, it needs
    no key and it has no request limit. The examples in this guide use it.
  </p>

  <h2>The style URL</h2>
  <p>
    A style is one URL. Give it to
    <code>@mapStyle</code>. The style has the tile source, the fonts and the icons, so there is no
    other setup.
  </p>
  <Code @code={{USAGE}} @lang="handlebars" />

  <h2>The styles</h2>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Style</t.Head><t.Head scope="col">URL</t.Head><t.Head
          scope="col"
        >Use</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row>
        <t.Cell>Liberty</t.Cell>
        <t.Cell><code>https://tiles.openfreemap.org/styles/liberty</code></t.Cell>
        <t.Cell>A general map with colour. It has 3D buildings.</t.Cell>
      </t.Row>
      <t.Row>
        <t.Cell>Bright</t.Cell>
        <t.Cell><code>https://tiles.openfreemap.org/styles/bright</code></t.Cell>
        <t.Cell>A general map with strong colours.</t.Cell>
      </t.Row>
      <t.Row>
        <t.Cell>Positron</t.Cell>
        <t.Cell><code>https://tiles.openfreemap.org/styles/positron</code></t.Cell>
        <t.Cell>A light grey map. Use it below your data.</t.Cell>
      </t.Row>
      <t.Row>
        <t.Cell>Dark</t.Cell>
        <t.Cell><code>https://tiles.openfreemap.org/styles/dark</code></t.Cell>
        <t.Cell>A dark map. Most examples in this guide use it.</t.Cell>
      </t.Row>
    </t.Body>
  </Table>
  <p>
    The
    <a href="https://openfreemap.org/quick_start/">OpenFreeMap quick start guide</a>
    shows each style.
  </p>
  <Example @title="The four styles" @source={{openFreeMapSource}}><OpenFreeMap /></Example>

  <h2>Attribution</h2>
  <p>
    You must show the attribution: OpenFreeMap, OpenMapTiles and OpenStreetMap. The style has this
    text. MapLibre shows it in the attribution control at the bottom right of the map. Do not hide
    that control. If you use
    <code>&lt;map.AttributionControl&gt;</code>
    with your own text, keep the text of the style.
  </p>

  <h2>Your own server</h2>
  <p>
    The public server has no service agreement. For a product that must stay available, you can run
    OpenFreeMap on your own server. You can also use a different tile server. The other pages of
    this section show each one.
  </p>
</template>
