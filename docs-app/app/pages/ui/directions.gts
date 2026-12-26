import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import WithAutocomplete from './examples/directions-autocomplete.gts'
import autocompleteSource from './examples/directions-autocomplete.gts?raw'
import WithClicks from './examples/directions-clicks.gts'
import clicksSource from './examples/directions-clicks.gts?raw'
import { Table } from '@ember-joinery/ember'

const BASIC = `<MeridianMap @mapStyle={{this.style}} as |map|>
  <map.Directions @provider={{meridian.routing}} @waypoints={{this.waypoints}} @mode="walk" as |d|>
    <map.Control @position="top-left">
      {{#if d.route}}
        <DirectionsSteps @route={{d.route}} />
      {{/if}}
    </map.Control>
  </map.Directions>
</MeridianMap>`

const FORMAT = `import { formatDistance, formatDuration } from '@meridian-ts/ember'

formatDistance(234) // "234 m"
formatDistance(1234) // "1.2 km"
formatDistance(23456) // "23 km"
formatDuration(40) // "1 min"
formatDuration(600) // "10 min"
formatDuration(5400) // "1 h 30 min"`

<template>
  <h2>A route on the map</h2>
  <p>
    <code>&lt;map.Directions&gt;</code>
    asks the provider for a route between the waypoints. It draws the selected route as a line, and
    yields the routes. The request runs again when the waypoints or the mode change. With fewer than
    two waypoints, there is no request and no line.
  </p>
  <Code @code={{BASIC}} @lang="handlebars" />
  <p>
    The block renders in the map element. Thus put its HTML into a
    <code>&lt;map.Control&gt;</code>. For a panel that is not in the map, do the request with the
    <code>query</code>
    resource. Draw the geometry with
    <code>&lt;map.Source&gt;</code>. The delivery tracker application does this.
  </p>

  <h2>Arguments</h2>
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Argument</t.Head><t.Head scope="col">Function</t.Head><t.Head
          scope="col"
        >Default</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row><t.Head scope="row"><code>@provider</code></t.Head><t.Cell>An object with
          <code>directions</code>, for example
          <code>meridian.routing</code>.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@waypoints</code></t.Head><t.Cell>Two or more coordinates in
          a
          <code>LngLatLike</code>
          form.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@mode</code></t.Head><t.Cell><code>drive</code>,
          <code>walk</code>
          or
          <code>bike</code>.</t.Cell><t.Cell>The default of the provider</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@alternatives</code></t.Head><t.Cell>Ask the provider for
          more than one route.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@language</code></t.Head><t.Cell>The language of the
          instructions.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@paint</code></t.Head><t.Cell>The paint of the route line.</t.Cell><t.Cell
        >A blue line</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@id</code></t.Head><t.Cell>The id of the route source.</t.Cell><t.Cell
        >A unique id</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@beforeId</code></t.Head><t.Cell>The id of the layer that the
          route goes below.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@debounce</code></t.Head><t.Cell>Milliseconds to wait for
          more waypoint changes.</t.Cell><t.Cell>0</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>The yielded value</h2>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Property</t.Head><t.Head
          scope="col"
        >Value</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Head scope="row"><code>routes</code></t.Head><t.Cell>All routes of the provider.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>route</code></t.Head><t.Cell>The selected route. The line
          shows this route.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>selectedIndex</code></t.Head><t.Cell>The index of the
          selected route.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>select(index)</code></t.Head><t.Cell>Selects a route. New
          routes select the first one again.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>isLoading</code>, <code>error</code></t.Head><t.Cell>The
          state of the request.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Waypoints from two search boxes</h2>
  <p>
    Each search box sets one end of the route. The
    <code>@mode</code>
    argument comes from the select. The steps are the default form of
    <code>&lt;DirectionsSteps&gt;</code>: the instruction and the distance of each step.
  </p>
  <Example @title="Two search boxes and a mode switch" @source={{autocompleteSource}}>
    <WithAutocomplete />
  </Example>
  <p>
    Give
    <code>@waypoints</code>
    the same array while the waypoints are the same. A new array starts a new request.
  </p>

  <h2>Waypoints from map clicks, and alternatives</h2>
  <p>
    Each click adds a waypoint. With
    <code>@alternatives</code>, the provider can give more than one route. Each button calls
    <code>select</code>
    with the index of a route, and the line changes to that route.
  </p>
  <Example @title="Map clicks, alternative routes and custom steps" @source={{clicksSource}}>
    <WithClicks />
  </Example>

  <h2>The steps</h2>
  <p>
    <code>&lt;DirectionsSteps @route=…&gt;</code>
    renders the steps of all legs of one route as an ordered list. Attributes go to the
    <code>&lt;ol&gt;</code>
    element. With a block, the block renders each step: it gets the step and its index. A step has
    <code>instruction</code>,
    <code>distance</code>,
    <code>duration</code>, and, when the provider gives them,
    <code>location</code>
    and
    <code>maneuver</code>. Each list item has a
    <code>data-maneuver</code>
    attribute for an icon in your CSS.
  </p>

  <h2>Format a distance and a duration</h2>
  <p>
    A route has metres and seconds.
    <code>formatDistance</code>
    and
    <code>formatDuration</code>
    change them into short text. They are also helpers in a template.
  </p>
  <Code @code={{FORMAT}} @lang="typescript" />
</template>
