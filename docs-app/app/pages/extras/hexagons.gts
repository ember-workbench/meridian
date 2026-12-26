import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import Example from 'docs-app/components/example'
import Code from 'docs-app/components/code'
import HexagonsExample from './examples/hexagons.gts'
import hexagonsSource from './examples/hexagons.gts?raw'

const INSTALL = `pnpm add @meridian-ts/deck @deck.gl/core @deck.gl/mapbox @deck.gl/layers @deck.gl/geo-layers h3-js`

const COPY = `npx @meridian-ts/cli add deck`

const POSITION = `interface Stop {
  name: string
  location: { lat: number; lng: number }
}

// The yielded component does not know the type of your data: the item is unknown here.
const location = (stop: unknown) => (stop as Stop).location

<template>
  <deck.HexCluster @data={{this.stops}} @getPosition={{location}} />
</template>`

const BINS = `import { latLngToCell } from 'h3-js'
import { binPoints, resolutionForZoom } from '@meridian-ts/deck'

const resolution = resolutionForZoom(10) // 7
const bins = binPoints(stops, stop => stop.location, resolution, latLngToCell)
// [{ hex: '8728de…', count: 12, points: [stop, stop, …] }, …]`

<template>
  <p>
    <code>&lt;deck.HexCluster&gt;</code>
    puts each point in a hexagon cell and draws the cells with a colour for the count. The cells
    come from
    <a href="https://h3geo.org/">H3</a>, a grid of hexagons that covers the planet. Use the
    component when the points are too many to show one by one.
  </p>
  <Code @code={{INSTALL}} @lang="bash" />
  <p>
    Or copy the source of the components into your app, so that you can change it (<LinkTo
      @route="page"
      @models={{array "start" "copy"}}
    >Copy the source</LinkTo>):
  </p>
  <Code @code={{COPY}} @lang="bash" />
  <p>
    The component loads
    <code>h3-js</code>
    and
    <code>@deck.gl/geo-layers</code>
    with a dynamic import.
  </p>

  <h2>The component</h2>
  <p>
    <code>&lt;Deck&gt;</code>
    gives
    <code>HexCluster</code>
    to its block. Give it the points as
    <code>@data</code>. The example has 5000 points from a generator with a seed, so it makes no
    request.
  </p>
  <Example @title="5000 points in hexagon cells" @source={{hexagonsSource}}>
    <HexagonsExample />
  </Example>

  <h2>The position of a point</h2>
  <p>
    By default, each item of
    <code>@data</code>
    is a coordinate in a form that Meridian accepts, for example
    <code>[lng, lat]</code>. For other data, give
    <code>@getPosition</code>: a function that gets one item and gives its coordinate.
  </p>
  <Code @code={{POSITION}} @lang="glimmer-ts" />

  <h2>Resolution</h2>
  <p>
    An H3 resolution is a number from 0 to 15. A larger number gives smaller cells. The
    <a href="https://h3geo.org/docs/core-library/restable/">H3 resolution table</a>
    gives the size of the cells at each resolution.
  </p>
  <ul>
    <li>
      With no
      <code>@resolution</code>, the resolution follows the zoom of the map. The component calculates
      the cells again when a zoom ends.
    </li>
    <li>
      With
      <code>@resolution</code>, the cells stay the same at each zoom.
    </li>
  </ul>

  <h2>3D columns</h2>
  <p>
    <code>@extruded=\{{true}}</code>
    makes each cell a column. The height of a column is its count multiplied by
    <code>@elevationScale</code>, in metres. The default scale is 100. Columns are visible only when
    the camera has a pitch, so the example changes the pitch of the map.
  </p>

  <h2>Clicks and the block</h2>
  <p>
    <code>@onClick</code>
    and
    <code>@onHover</code>
    get the bin of the cell. The bin has the H3 cell id in
    <code>hex</code>, the
    <code>count</code>
    and the
    <code>points</code>. The points are the items of your data. The type of the bin in these
    handlers is
    <code>HexBin&lt;unknown&gt;</code>.
    <code>@onHover</code>
    gets
    <code>undefined</code>
    when the pointer goes off the cells.
  </p>
  <p>
    The block gets
    <code>bins</code>,
    <code>max</code>
    (the largest count) and
    <code>resolution</code>. Use them for a legend. The example shows them in a
    <code>&lt;map.Control&gt;</code>.
  </p>

  <h2>Colours</h2>
  <p>
    <code>@colorRange</code>
    is an array of RGB colours from a low count to a high count. The component divides the range
    from zero to the largest count into equal steps, one for each colour.
    <code>@opacity</code>
    is 0.7 by default.
  </p>

  <h2>binPoints and resolutionForZoom</h2>
  <p>
    The component uses two functions that the package also exports. They are plain TypeScript. Thus
    you can use them with no map, for example on a server or for a table of counts.
  </p>
  <ul>
    <li>
      <code>binPoints(points, getPosition, resolution, cell)</code>
      puts each point in its H3 cell and gives an array of bins. The
      <code>cell</code>
      argument is
      <code>latLngToCell</code>
      from
      <code>h3-js</code>: the function does not import the library. The bins are in the sequence in
      which their first point came.
    </li>
    <li>
      <code>resolutionForZoom(zoom)</code>
      gives the H3 resolution that has cells of a useful size on screen at a zoom. It is the integer
      part of the zoom multiplied by 0.75, in the range 0 to 15. Zoom 10 gives 7.
    </li>
  </ul>
  <Code @code={{BINS}} @lang="typescript" />
</template>
