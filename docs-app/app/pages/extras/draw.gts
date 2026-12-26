import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import Example from 'docs-app/components/example'
import Code from 'docs-app/components/code'
import DrawExample from './examples/draw.gts'
import drawSource from './examples/draw.gts?raw'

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
  <table>
    <thead><tr><th scope="col"><code>@mode</code></th><th scope="col">What the user does</th></tr></thead>
    <tbody>
      <tr><td><code>static</code></td><td>Nothing: the features show, and the map moves as usual.
          This is the default.</td></tr>
      <tr><td><code>select</code></td><td>Selects a feature, moves it, and moves, adds or removes
          its points.</td></tr>
      <tr><td><code>point</code></td><td>Clicks to add a point.</td></tr>
      <tr><td><code>linestring</code></td><td>Clicks for each point of a line, and clicks the last
          point again to complete it.</td></tr>
      <tr><td><code>polygon</code></td><td>Clicks for each corner, and clicks the first corner again
          to complete it.</td></tr>
      <tr><td><code>rectangle</code></td><td>Clicks two opposite corners.</td></tr>
      <tr><td><code>circle</code></td><td>Clicks the centre, and then clicks a point on the edge.</td></tr>
      <tr><td><code>freehand</code></td><td>Clicks to start, moves the pointer, and clicks to
          complete the shape.</td></tr>
    </tbody>
  </table>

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
  <table>
    <thead><tr><th scope="col">Argument</th><th scope="col">When</th></tr></thead>
    <tbody>
      <tr><td><code>@onChange</code></td><td>The features changed. It gets all the features.</td></tr>
      <tr><td><code>@onFinish</code></td><td>The user completed one feature. It gets that feature.</td></tr>
      <tr><td><code>@onSelect</code></td><td>The user selected a feature in the
          <code>select</code>
          mode.</td></tr>
      <tr><td><code>@onDeselect</code></td><td>No feature is selected now.</td></tr>
      <tr><td><code>@onReady</code></td><td>Terra Draw started. It gets the
          <code>TerraDraw</code>
          instance.</td></tr>
    </tbody>
  </table>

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
