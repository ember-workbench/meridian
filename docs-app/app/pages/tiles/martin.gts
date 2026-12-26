import Code from 'docs-app/components/code'
import { Table } from '@ember-joinery/ember'

const TILEJSON = `<MeridianMap @mapStyle={{STYLE}} as |map|>
  {{! The TileJSON of the "points" source. It gives the tile URL and the zoom range. }}
  <map.Source @type="vector" @url="http://localhost:3000/points" as |source|>
    <source.Layer @type="circle" @sourceLayer="points" @paint={{hash circle-color="#dc2626"}} />
  </map.Source>
</MeridianMap>`

const TILES = `const TILES = ['http://localhost:3000/points/{z}/{x}/{y}']

<template>
  <MeridianMap @mapStyle={{STYLE}} as |map|>
    <map.Source @type="vector" @tiles={{TILES}} @maxzoom={{14}} as |source|>
      <source.Layer @type="circle" @sourceLayer="points" @paint={{hash circle-color="#dc2626"}} />
    </map.Source>
  </MeridianMap>
</template>`

const COMPOSITE = `<map.Source @type="vector" @url="http://localhost:3000/points,lines" as |source|>
  <source.Layer @type="line" @sourceLayer="lines" @paint={{hash line-color="#2563eb"}} />
  <source.Layer @type="circle" @sourceLayer="points" @paint={{hash circle-color="#dc2626"}} />
</map.Source>`

const STYLE = `<MeridianMap @mapStyle="http://localhost:3000/style/maplibre_demo" />`

const SOURCE = '{sourceID}'
const SOURCE_TILES = '{sourceID}/{z}/{x}/{y}'
const COMPOSITE_SOURCE = '{source1},…,{sourceN}'
const STYLE_SOURCE = 'style/{style}'

<template>
  <p>
    <a href="https://maplibre.org/martin/">Martin</a>
    is a tile server from the MapLibre project. It makes vector tiles from PostGIS tables and
    functions. It also serves MBTiles and PMTiles files. Its default port is 3000.
  </p>

  <h2>The endpoints</h2>
  <p>
    The
    <a href="https://maplibre.org/martin/using/">endpoint list</a>
    of Martin gives these URLs.
  </p>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">URL</t.Head><t.Head
          scope="col"
        >Content</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>/catalog</code></t.Cell><t.Cell>The list of all sources</t.Cell></t.Row>
      <t.Row><t.Cell><code>/{{SOURCE}}</code></t.Cell><t.Cell>The TileJSON of one source</t.Cell></t.Row>
      <t.Row><t.Cell><code>/{{SOURCE_TILES}}</code></t.Cell><t.Cell>The tiles of one source</t.Cell></t.Row>
      <t.Row><t.Cell><code>/{{COMPOSITE_SOURCE}}</code></t.Cell><t.Cell>The TileJSON of a composite
          source</t.Cell></t.Row>
      <t.Row><t.Cell><code>/{{STYLE_SOURCE}}</code></t.Cell><t.Cell>A style that Martin serves</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>A source from its TileJSON</h2>
  <p>
    Give the TileJSON URL to
    <code>@url</code>. For a table source, the name of the source layer is the name of the table.
    For a function source, it is the name of the function.
  </p>
  <Code @code={{TILEJSON}} @lang="handlebars" />

  <h2>A source from the tile URL</h2>
  <p>
    You can also give the tile URL template to
    <code>@tiles</code>. Then MapLibre does not request the TileJSON, so set the zoom range.
  </p>
  <Code @code={{TILES}} @lang="glimmer-ts" />

  <h2>Composite sources</h2>
  <p>
    Put a comma between source names to get them in one tile. Thus the map makes fewer requests.
    Each source is a source layer with the name of that source. The
    <a href="https://maplibre.org/martin/using-with-maplibre/">MapLibre page</a>
    of the Martin documentation shows this.
  </p>
  <Code @code={{COMPOSITE}} @lang="handlebars" />

  <h2>A style from Martin</h2>
  <p>
    Martin can serve style files. Give the style URL to
    <code>@mapStyle</code>.
  </p>
  <Code @code={{STYLE}} @lang="handlebars" />

  <h2>CORS</h2>
  <p>
    The browser requests the tiles from the origin of your application. If Martin is on a different
    origin, make sure that it sends CORS headers for your origin.
  </p>
</template>
