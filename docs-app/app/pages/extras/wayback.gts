import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { Table } from '@ember-joinery/ember'
import Example from 'docs-app/components/example'
import Code from 'docs-app/components/code'
import WaybackExample from './examples/wayback.gts'
import waybackSource from './examples/wayback.gts?raw'
import WaybackSwipeExample from './examples/wayback-swipe.gts'
import waybackSwipeSource from './examples/wayback-swipe.gts?raw'

const INSTALL = `pnpm add @meridian-ts/wayback @meridian-ts/esri`

const COPY = `npx @meridian-ts/cli add wayback wayback-swipe`

const STYLES = `import '@meridian-ts/ember/theme.css'
import '@meridian-ts/wayback/theme.css'`

const OWN = `import type { ImageryTimeline } from '@meridian-ts/core'

// Your own dated tiles. changesAt and captureAt are optional.
const aerials: ImageryTimeline = {
  name: 'city-aerials',
  releases: async () => [
    {
      id: '2024',
      date: '2024-06-01',
      title: 'City aerials 2024',
      tiles: 'https://tiles.example.com/aerials/2024/{z}/{x}/{y}.jpg',
      tileSize: 256,
      maxzoom: 20,
      attribution: 'City of Example',
    },
    // … the newest first
  ],
}`

const PARTS = `<Wayback @map={{map}} @timeline={{timeline}} as |wb|>
  {{#if wb.error}}
    <p>Imagery dates are not available.</p>
  {{else}}
    <p>{{wb.releases.length}} dates. This is {{wb.release.date}}.</p>
  {{/if}}
</Wayback>`

<template>
  <p>
    <code>@meridian-ts/wayback</code>
    shows the satellite imagery of a past date on a Meridian map. The user steps through the dates
    and plays them, compares two dates with a swipe, and finds the dates when a place changed. The
    first source is
    <a href="https://livingatlas.arcgis.com/wayback/">Esri World Imagery Wayback</a>: about 200
    releases since February 2014, with no key.
  </p>
  <Code @code={{INSTALL}} @lang="bash" />
  <p>
    Or copy the source of the components into your app, so that you can change it (<LinkTo
      @route="page"
      @models={{array "start" "copy"}}
    >Copy the source</LinkTo>):
  </p>
  <Code @code={{COPY}} @lang="bash" />

  <p role="note">
    <strong>Warning:</strong>
    Wayback imagery is Esri content. The Esri terms require the attribution, and use with Esri
    software or an ArcGIS Online subscription. They do not permit commercial use of Living Atlas
    content, or a harvest, a cache or a redistribution of tiles. Meridian cannot decide if your use
    is permitted. Read the
    <a href="https://www.esri.com/content/dam/arcgisonline/docs/tou_summary.pdf">summary of the
      terms</a>
    before you ship. The attribution control of the map shows the Esri attribution of the release:
    keep it. Meridian does not prefetch or cache tiles.
  </p>

  <h2>Show a date</h2>
  <p>
    Put
    <code>&lt;Wayback&gt;</code>
    in the block of the map. Give it the
    <code>map</code>
    value of the block and a timeline:
    <code>esriWayback()</code>
    of
    <code>@meridian-ts/esri</code>. The component adds the imagery below the labels of the style.
    Keep the release id in your state with
    <code>@release</code>
    and
    <code>@onReleaseChange</code>, as you keep the camera with
    <code>@viewState</code>. With no
    <code>@release</code>, the map shows the newest release.
  </p>
  <p>
    The block gets
    <code>Timeline</code>
    and
    <code>Changes</code>, with the map, the timeline and the release already set. The example also
    has the change list: the releases in which the imagery at the map centre changed. Click the map
    to see the capture date of that point.
  </p>
  <Example @title="Timeline, playback and changes" @source={{waybackSource}}><WaybackExample
    /></Example>

  <h2>The timeline</h2>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Part</t.Head><t.Head scope="col">What it does</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell>Slider</t.Cell><t.Cell>One position for each release. The arrow keys step, and
          Home and End go to the first and the last step. Marked ticks are the changes at the map
          centre.</t.Cell></t.Row>
      <t.Row><t.Cell>Play</t.Cell><t.Cell>Steps to the next newer release each time the tiles in
          view load. It stops at the newest release.</t.Cell></t.Row>
      <t.Row><t.Cell>Speed</t.Cell><t.Cell>1×, 2× or 4×. Only the bar has it.</t.Cell></t.Row>
      <t.Row><t.Cell>Changes here only</t.Cell><t.Cell>The steps and the playback use only the
          releases with a change at the map centre.</t.Cell></t.Row>
    </t.Body>
  </Table>
  <p>
    <code>@variant="bar"</code>
    (the default) is a bar at the bottom of the map.
    <code>@variant="compact"</code>
    is a small control with a date list, for small maps and phones.
  </p>

  <h2>Compare two dates</h2>
  <p>
    <code>&lt;WaybackSwipe&gt;</code>
    shows a second map over the first, with the same camera, and clips it at a divider. Drag the
    divider, or focus it and use the arrow keys.
    <code>@left</code>
    and
    <code>@right</code>
    are release ids. With no ids, the left side is the oldest release and the right side is the
    newest. The second map exists only while the component renders.
  </p>
  <Example @title="Swipe compare" @source={{waybackSwipeSource}}><WaybackSwipeExample /></Example>

  <h2>Styles</h2>
  <p>
    The components render plain HTML with
    <code>meridian-wayback-*</code>
    classes. The optional theme gives them the look of the other Meridian controls, with the same
    <code>--meridian-*</code>
    custom properties.
  </p>
  <Code @code={{STYLES}} @lang="typescript" />

  <h2>The block</h2>
  <p>
    The block of
    <code>&lt;Wayback&gt;</code>
    also gets
    <code>releases</code>,
    <code>release</code>,
    <code>loading</code>,
    <code>error</code>
    and
    <code>select</code>. Use them to make your own controls.
  </p>
  <Code @code={{PARTS}} @lang="handlebars" />

  <h2>Your own imagery</h2>
  <p>
    The components take an
    <code>ImageryTimeline</code>
    of
    <code>@meridian-ts/core</code>. Make one for each set of dated tiles that you have, for example
    the aerial photographs of a city. Without
    <code>changesAt</code>, the change list and the "Changes here only" switch do not show. Without
    <code>captureAt</code>, a click on the map shows no capture details.
  </p>
  <Code @code={{OWN}} @lang="typescript" />
</template>
