import Example from 'docs-app/components/example'
import ControlsBuiltIn from './examples/controls-built-in.gts'
import controlsBuiltInSource from './examples/controls-built-in.gts?raw'
import ControlsPosition from './examples/controls-position.gts'
import controlsPositionSource from './examples/controls-position.gts?raw'
import ControlsCustom from './examples/controls-custom.gts'
import controlsCustomSource from './examples/controls-custom.gts?raw'
import ControlsPlugin from './examples/controls-plugin.gts'
import controlsPluginSource from './examples/controls-plugin.gts?raw'
import { Table } from '@ember-joinery/ember'

<template>
  <p>
    A control is a part of the user interface in a corner of the map. Each MapLibre control has a
    component. The block of
    <code>&lt;map.Control&gt;</code>
    is a control of your own.
  </p>

  <h2>The built-in controls</h2>
  <p>
    Each option of the MapLibre control is an argument. The options apply when Meridian makes the
    control.
  </p>
  <Example @title="Five controls with options" @source={{controlsBuiltInSource}}>
    <ControlsBuiltIn />
  </Example>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Component</t.Head><t.Head scope="col">Options, as arguments</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>map.NavigationControl</code></t.Cell><t.Cell><code>@showCompass</code>,
          <code>@showZoom</code>,
          <code>@visualizePitch</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>map.GeolocateControl</code></t.Cell><t.Cell><code
          >@positionOptions</code>,
          <code>@fitBoundsOptions</code>,
          <code>@trackUserLocation</code>,
          <code>@showAccuracyCircle</code>,
          <code>@showUserLocation</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>map.FullscreenControl</code></t.Cell><t.Cell><code
          >@container</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>map.ScaleControl</code></t.Cell><t.Cell><code>@maxWidth</code>,
          <code>@unit</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>map.AttributionControl</code></t.Cell><t.Cell><code>@compact</code>,
          <code>@customAttribution</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>map.TerrainControl</code></t.Cell><t.Cell><code>@source</code>,
          <code>@exaggeration</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>map.GlobeControl</code></t.Cell><t.Cell>No options</t.Cell></t.Row>
      <t.Row><t.Cell><code>map.LogoControl</code></t.Cell><t.Cell><code
          >@compact</code></t.Cell></t.Row>
    </t.Body>
  </Table>
  <p>
    The map adds an attribution control by default. To replace it with
    <code>&lt;map.AttributionControl&gt;</code>, set
    <code>attributionControl</code>
    to
    <code>false</code>
    in
    <code>@options</code>.
  </p>
  <p>
    An argument that starts with
    <code>@on</code>
    is a handler for the control event with that name. For example,
    <code>@onGeolocate</code>
    on
    <code>&lt;map.GeolocateControl&gt;</code>
    gets the
    <code>geolocate</code>
    event.
  </p>

  <h2>The position</h2>
  <p>
    <code>@position</code>
    is
    <code>top-left</code>,
    <code>top-right</code>,
    <code>bottom-left</code>
    or
    <code>bottom-right</code>. When it changes, the control moves.
  </p>
  <Example @title="@position" @source={{controlsPositionSource}}><ControlsPosition /></Example>

  <h2>A custom control</h2>
  <p>
    The block of
    <code>&lt;map.Control&gt;</code>
    renders in an element with the class
    <code>maplibregl-ctrl</code>, in the corner that
    <code>@position</code>
    gives.
  </p>
  <Example @title="A control from a block" @source={{controlsCustomSource}}>
    <ControlsCustom />
  </Example>

  <h2>A control from a plugin</h2>
  <p>
    A MapLibre plugin gives a control class: an object with
    <code>onAdd</code>
    and
    <code>onRemove</code>. Make the control in
    <code>@create</code>. The function gets the
    <code>maplibre-gl</code>
    module and the map.
    <code>@onCreate</code>
    gets the control after it is on the map.
  </p>
  <Example @title="@create" @source={{controlsPluginSource}}><ControlsPlugin /></Example>
</template>
