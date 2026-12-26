import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import Example from 'docs-app/components/example'
import Code from 'docs-app/components/code'
import DeckExample from './examples/deck.gts'
import deckSource from './examples/deck.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/deck @deck.gl/core @deck.gl/mapbox @deck.gl/layers`

const COPY = `npx @meridian-ts/cli add deck`

const TRIGGERS = `const radius = (city: City) => Math.sqrt(city.population) * this.scale

<deck.Layer
  @type={{ScatterplotLayer}}
  @data={{this.cities}}
  @props={{hash
    getRadius=this.radius
    updateTriggers=(hash getRadius=this.scale)
  }}
/>`

const PICK = `<deck.Layer
  @type={{ScatterplotLayer}}
  @data={{this.cities}}
  @props={{hash getPosition=this.position pickable=true onClick=this.showCity}}
/>`

<template>
  <p>
    <code>@meridian-ts/deck</code>
    puts
    <a href="https://deck.gl/">deck.gl</a>
    layers on a Meridian map. deck.gl draws a large number of points, lines and shapes on the GPU.
    The component loads
    <code>@deck.gl/mapbox</code>
    with a dynamic import. You import the layer classes that you use.
  </p>
  <Code @code={{INSTALL}} @lang="bash" />
  <p>
    Or copy the source of the components into your app, so that you can change it (<LinkTo
      @route="page"
      @models={{array "start" "copy"}}
    >Copy the source</LinkTo>):
  </p>
  <Code @code={{COPY}} @lang="bash" />

  <h2>The overlay and its layers</h2>
  <p>
    Put
    <code>&lt;Deck&gt;</code>
    in the block of the map. Give it the
    <code>map</code>
    value of the block. Each
    <code>&lt;deck.Layer&gt;</code>
    in its block is one layer of the overlay, in template sequence. A layer is on the overlay while
    its component is in the template.
  </p>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Argument</t.Head><t.Head
          scope="col"
        >Value</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>@type</code></t.Cell><t.Cell>A deck.gl layer class, for example
          <code>ScatterplotLayer</code>.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@data</code></t.Cell><t.Cell>The data of the layer.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@props</code></t.Cell><t.Cell>All other props of the layer: accessors,
          colours,
          <code>pickable</code>,
          <code>onClick</code>.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@id</code></t.Cell><t.Cell>The layer id. The default is a unique id.</t.Cell></t.Row>
    </t.Body>
  </Table>
  <Example @title="A ScatterplotLayer and an ArcLayer" @source={{deckSource}}>
    <DeckExample />
  </Example>

  <h2>How a change works</h2>
  <p>
    When an argument changes, the component makes a new layer object with the same id. This is the
    deck.gl method. deck.gl compares the props of the two objects and keeps the data on the GPU. The
    slider in the example changes
    <code>getRadius</code>, and deck.gl changes only the radius.
  </p>
  <p>
    Keep
    <code>@data</code>
    and the accessor functions stable. Define them one time, not in a getter that makes a new value
    for each render. When an accessor function reads a value that changes, tell deck.gl with
    <code>updateTriggers</code>.
  </p>
  <Code @code={{TRIGGERS}} @lang="handlebars" />

  <h2>Interleaved</h2>
  <p>
    By default, deck.gl draws in its own canvas above the map. With
    <code>@interleaved=\{{true}}</code>, deck.gl draws into the WebGL context of the map. Then a
    deck.gl layer can go between the layers of the style. Give it the
    <code>beforeId</code>
    prop with the id of a style layer. 3D shapes of the map and of deck.gl also hide each other
    correctly. The
    <a href="https://deck.gl/docs/api-reference/mapbox/mapbox-overlay">MapboxOverlay page</a>
    of the deck.gl documentation describes the two modes.
  </p>
  <p>
    The component reads
    <code>@interleaved</code>
    and
    <code>@options</code>
    one time, when the overlay starts. To change the mode later, render the component again, as the
    example does.
  </p>

  <h2>Clicks</h2>
  <p>
    Set
    <code>pickable</code>
    on a layer. Give it
    <code>onClick</code>
    or
    <code>onHover</code>. The handler gets the deck.gl picking information: its
    <code>object</code>
    is the item of your data.
  </p>
  <Code @code={{PICK}} @lang="handlebars" />
</template>
