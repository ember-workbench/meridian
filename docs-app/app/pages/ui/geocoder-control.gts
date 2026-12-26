import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import GeocoderControl from './examples/geocoder-control.gts'
import source from './examples/geocoder-control.gts?raw'
import { Table } from '@ember-joinery/ember'

const BASIC = `<MeridianMap @mapStyle={{this.style}} as |map|>
  <map.GeocoderControl
    aria-label="Search a place"
    @provider={{meridian.geocoding}}
    @position="top-left"
  />
</MeridianMap>`

<template>
  <h2>A search box in the map</h2>
  <p>
    <code>&lt;map.GeocoderControl&gt;</code>
    is a
    <LinkTo @route="page" @models={{array "ui" "place-autocomplete"}}><code
      >&lt;PlaceAutocomplete&gt;</code></LinkTo>
    in a map control. When the user selects a place, the camera moves to it. A place with bounds
    fills the view. A place with no bounds becomes the center, at
    <code>@zoom</code>.
  </p>
  <Code @code={{BASIC}} @lang="handlebars" />
  <Example @title="The geocoder control and its arguments" @source={{source}}>
    <GeocoderControl />
  </Example>

  <h2>Arguments</h2>
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Argument</t.Head><t.Head scope="col">Function</t.Head><t.Head
          scope="col"
        >Default</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row><t.Head scope="row"><code>@provider</code>,
          <code>@search</code>,
          <code>@options</code>,
          <code>@debounce</code>,
          <code>@minLength</code></t.Head><t.Cell>The same as for
          <code>&lt;PlaceAutocomplete&gt;</code>.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@position</code></t.Head><t.Cell>The corner of the map:
          <code>top-left</code>,
          <code>top-right</code>,
          <code>bottom-left</code>
          or
          <code>bottom-right</code>.</t.Cell><t.Cell>The MapLibre default</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@zoom</code></t.Head><t.Cell>The zoom for a place that has no
          bounds.</t.Cell><t.Cell>14</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@marker</code></t.Head><t.Cell><code>false</code>: no marker
          at the selected place.</t.Cell><t.Cell>A marker</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@animate</code></t.Head><t.Cell><code>false</code>: the
          camera jumps.</t.Cell><t.Cell>The camera flies</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@onSelect</code></t.Head><t.Cell>Gets the selected
          <code>Place</code>, after the camera move starts.</t.Cell><t.Cell /></t.Row>
    </t.Body>
  </Table>
  <p>
    The control has the
    <code>:option</code>
    block of
    <code>&lt;PlaceAutocomplete&gt;</code>. Attributes go to the
    <code>&lt;input&gt;</code>
    element. The default accessible name of the input is "Search places". Pass
    <code>aria-label</code>
    to change it.
  </p>
</template>
