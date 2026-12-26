import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import Example from 'docs-app/components/example'
import Code from 'docs-app/components/code'
import DrawExample from './examples/draw.gts'
import drawSource from './examples/draw.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/draw terra-draw terra-draw-maplibre-gl-adapter`

const COPY = `npx @meridian-ts/cli add draw`

const MODES = `import { Draw } from '@meridian-ts/draw'
import type * as TerraDrawLib from 'terra-draw'

// Only the modes that the application uses, with their options.
const modes = (lib: typeof TerraDrawLib) => [
  new lib.TerraDrawSelectMode({
    flags: { polygon: { feature: { draggable: true, coordinates: { draggable: true } } } },
  }),
  new lib.TerraDrawPolygonMode(),
]

<template>
  <MeridianMap @mapStyle={{STYLE}} as |map|>
    <Draw @map={{map}} @mode="polygon" @modes={{modes}} />
  </MeridianMap>
</template>`

const INSTANCE = `<Draw @map={{map}} @onReady={{this.keepDraw}} as |draw|>
  {{! draw.instance is the TerraDraw object. It is undefined until the library loads. }}
</Draw>`

<template>
  <p>
    <code>@meridian-ts/draw</code>
    adds draw and edit tools to a Meridian map. It uses
    <a href="https://github.com/JamesLMilner/terra-draw">Terra Draw</a>. The component loads the
    library with a dynamic import when the first
    <code>&lt;Draw&gt;</code>
    renders.
  </p>
  <Code @code={{INSTALL}} @lang="bash" />
  <p>
    Or copy the source of the component into your app, so that you can change it (<LinkTo
      @route="page"
      @models={{array "start" "copy"}}
    >Copy the source</LinkTo>):
  </p>
  <Code @code={{COPY}} @lang="bash" />

  <h2>The component</h2>
  <p>
    Put
    <code>&lt;Draw&gt;</code>
    in the block of the map. Give it the
    <code>map</code>
    value of the block. The component has no toolbar. You make the toolbar. You set
    <code>@mode</code>.
  </p>
  <Example @title="Draw, select and edit" @source={{drawSource}}><DrawExample /></Example>

  <h2>Modes</h2>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col"><code>@mode</code></t.Head><t.Head scope="col">What the
          user does</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>static</code></t.Cell><t.Cell>Nothing: the features show, and the map
          moves as usual. This is the default.</t.Cell></t.Row>
      <t.Row><t.Cell><code>select</code></t.Cell><t.Cell>Selects a feature, moves it, and moves,
          adds or removes its points.</t.Cell></t.Row>
      <t.Row><t.Cell><code>point</code></t.Cell><t.Cell>Clicks to add a point.</t.Cell></t.Row>
      <t.Row><t.Cell><code>linestring</code></t.Cell><t.Cell>Clicks for each point of a line, and
          clicks the last point again to complete it.</t.Cell></t.Row>
      <t.Row><t.Cell><code>polygon</code></t.Cell><t.Cell>Clicks for each corner, and clicks the
          first corner again to complete it.</t.Cell></t.Row>
      <t.Row><t.Cell><code>rectangle</code></t.Cell><t.Cell>Clicks two opposite corners.</t.Cell></t.Row>
      <t.Row><t.Cell><code>circle</code></t.Cell><t.Cell>Clicks the centre, and then clicks a point
          on the edge.</t.Cell></t.Row>
      <t.Row><t.Cell><code>freehand</code></t.Cell><t.Cell>Clicks to start, moves the pointer, and
          clicks to complete the shape.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Features in, features out</h2>
  <p>
    <code>@features</code>
    is the array of GeoJSON features to show. When a new array comes, the component compares the
    features by
    <code>id</code>. It adds the new features, draws the changed features again and removes the
    features that are not in the array. A feature that did not change keeps its selection. The shape
    that the user draws now stays, so a change from a peer does not stop it. A feature with no
    <code>id</code>
    is added again each time.
    <code>@onChange</code>
    gets all the features after the user or the code changes them. Store that array. Give it back as
    <code>@features</code>. The component knows the array, and does not draw it again.
  </p>
  <p>
    While the user draws,
    <code>@onChange</code>
    gets a new array one time for each turn of the event loop. It does not get a new array for each
    pointer event. Each feature has
    <code>properties.mode</code>: the mode that made it.
  </p>

  <h2>Events</h2>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Argument</t.Head><t.Head
          scope="col"
        >When</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>@onChange</code></t.Cell><t.Cell>The features changed. It gets all the
          features.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@onFinish</code></t.Cell><t.Cell>The user completed one feature. It gets
          that feature.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@onSelect</code></t.Cell><t.Cell>The user selected a feature in the
          <code>select</code>
          mode.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@onDeselect</code></t.Cell><t.Cell>No feature is selected now.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@onReady</code></t.Cell><t.Cell>Terra Draw started. It gets the
          <code>TerraDraw</code>
          instance.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>The block</h2>
  <p>
    The block of
    <code>&lt;Draw&gt;</code>
    gets
    <code>clear</code>,
    <code>remove</code>,
    <code>mode</code>
    and
    <code>instance</code>.
    <code>clear</code>
    removes all the features.
    <code>remove</code>
    takes an array of feature ids. The example puts its Clear button in a
    <code>&lt;map.Control&gt;</code>, because the block content goes into the map element.
  </p>
  <Code @code={{INSTANCE}} @lang="handlebars" />

  <h2>Your own modes</h2>
  <p>
    By default the component makes all the modes in the table.
    <code>@modes</code>
    is a function that gets the Terra Draw module and gives the modes. Use it to set the options of
    a mode, or to load fewer modes. The component reads it one time.
  </p>
  <Code @code={{MODES}} @lang="glimmer-ts" />
</template>
