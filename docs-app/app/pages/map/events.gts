import { get } from '@ember/helper'
import Example from 'docs-app/components/example'
import MapEvents from './examples/map-events.gts'
import mapEventsSource from './examples/map-events.gts?raw'
import LayerEvents from './examples/layer-events.gts'
import layerEventsSource from './examples/layer-events.gts?raw'
import Cursor from './examples/cursor.gts'
import cursorSource from './examples/cursor.gts?raw'
import { Table } from '@ember-joinery/ember'

// Argument, MapLibre event. The camera events are in a different table.
const POINTER = [
  ['@onClick', 'click'],
  ['@onDblClick', 'dblclick'],
  ['@onMouseDown', 'mousedown'],
  ['@onMouseUp', 'mouseup'],
  ['@onMouseMove', 'mousemove'],
  ['@onMouseOver', 'mouseover'],
  ['@onMouseOut', 'mouseout'],
  ['@onContextMenu', 'contextmenu'],
  ['@onTouchStart', 'touchstart'],
  ['@onTouchEnd', 'touchend'],
  ['@onTouchMove', 'touchmove'],
  ['@onTouchCancel', 'touchcancel'],
]

const CAMERA = [
  ['@onMoveStart', 'movestart'],
  ['@onMove', 'move'],
  ['@onMoveEnd', 'moveend'],
  ['@onDragStart', 'dragstart'],
  ['@onDrag', 'drag'],
  ['@onDragEnd', 'dragend'],
  ['@onZoomStart', 'zoomstart'],
  ['@onZoom', 'zoom'],
  ['@onZoomEnd', 'zoomend'],
  ['@onRotateStart', 'rotatestart'],
  ['@onRotate', 'rotate'],
  ['@onRotateEnd', 'rotateend'],
  ['@onPitchStart', 'pitchstart'],
  ['@onPitch', 'pitch'],
  ['@onPitchEnd', 'pitchend'],
]

const OTHER = [
  ['@onWheel', 'wheel'],
  ['@onBoxZoomStart', 'boxzoomstart'],
  ['@onBoxZoomEnd', 'boxzoomend'],
  ['@onBoxZoomCancel', 'boxzoomcancel'],
  ['@onResize', 'resize'],
  ['@onRender', 'render'],
  ['@onIdle', 'idle'],
  ['@onError', 'error'],
  ['@onData', 'data'],
  ['@onStyleData', 'styledata'],
  ['@onSourceData', 'sourcedata'],
]

const LAYER = [
  ['@onClick', 'click'],
  ['@onDblClick', 'dblclick'],
  ['@onMouseDown', 'mousedown'],
  ['@onMouseUp', 'mouseup'],
  ['@onMouseMove', 'mousemove'],
  ['@onMouseEnter', 'mouseenter'],
  ['@onMouseLeave', 'mouseleave'],
  ['@onContextMenu', 'contextmenu'],
]

<template>
  <p>
    Each MapLibre event has an argument. The handler gets the event object of MapLibre. You can add,
    change or remove a handler at any time.
  </p>

  <h2>Map events</h2>
  <Example @title="Click, context menu and move end" @source={{mapEventsSource}}>
    <MapEvents />
  </Example>

  <h3>Pointer and touch events</h3>
  <p>The event has <code>lngLat</code> and <code>point</code>.</p>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Argument</t.Head><t.Head scope="col">MapLibre event</t.Head></t.Row></t.Header>
    <t.Body>
      {{#each POINTER as |row|}}
        <t.Row><t.Cell><code>{{get row 0}}</code></t.Cell><t.Cell><code>{{get
                row
                1
              }}</code></t.Cell></t.Row>
      {{/each}}
    </t.Body>
  </Table>

  <h3>Camera events</h3>
  <p>
    Meridian adds
    <code>viewState</code>
    to each of these events: the camera at that moment.
  </p>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Argument</t.Head><t.Head scope="col">MapLibre event</t.Head></t.Row></t.Header>
    <t.Body>
      {{#each CAMERA as |row|}}
        <t.Row><t.Cell><code>{{get row 0}}</code></t.Cell><t.Cell><code>{{get
                row
                1
              }}</code></t.Cell></t.Row>
      {{/each}}
    </t.Body>
  </Table>

  <h3>Other events</h3>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Argument</t.Head><t.Head scope="col">MapLibre event</t.Head></t.Row></t.Header>
    <t.Body>
      {{#each OTHER as |row|}}
        <t.Row><t.Cell><code>{{get row 0}}</code></t.Cell><t.Cell><code>{{get
                row
                1
              }}</code></t.Cell></t.Row>
      {{/each}}
      <t.Row><t.Cell><code>@onLoad</code></t.Cell><t.Cell><code>style.load</code>, the first time.
          The handler gets the map instance.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@onRemove</code></t.Cell><t.Cell><code>remove</code></t.Cell></t.Row>
    </t.Body>
  </Table>
  <p>
    With no
    <code>@onError</code>, Meridian writes each map error to the console.
  </p>

  <h2>Layer events</h2>
  <p>
    A layer has its own event arguments. The handler runs only when the pointer is on a feature of
    that layer. The event has
    <code>features</code>: the features of the layer at that point.
  </p>
  <Example @title="Click and hover on a layer" @source={{layerEventsSource}}>
    <LayerEvents />
  </Example>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Argument</t.Head><t.Head scope="col">MapLibre event</t.Head></t.Row></t.Header>
    <t.Body>
      {{#each LAYER as |row|}}
        <t.Row><t.Cell><code>{{get row 0}}</code></t.Cell><t.Cell><code>{{get
                row
                1
              }}</code></t.Cell></t.Row>
      {{/each}}
    </t.Body>
  </Table>

  <h2>The cursor</h2>
  <p>
    <code>@cursor</code>
    on a layer is the CSS cursor while the pointer is on a feature of that layer. The example above
    uses it.
    <code>@cursor</code>
    on the map is the cursor of the full map.
  </p>
  <Example @title="@cursor on the map" @source={{cursorSource}}><Cursor /></Example>
</template>
