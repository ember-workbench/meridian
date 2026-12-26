import Code from 'docs-app/components/code'
import { Table } from '@ember-joinery/ember'

const REACT = `<Map
  initialViewState={{ longitude: -123.12, latitude: 49.28, zoom: 11 }}
  mapStyle="https://tiles.openfreemap.org/styles/liberty"
  onClick={onClick}
>
  <Source id="stops" type="geojson" data={stops}>
    <Layer id="dots" type="circle" paint={paint} />
  </Source>
  <Marker longitude={-123.12} latitude={49.28} />
  <NavigationControl position="top-right" />
</Map>`

const EMBER = `<MeridianMap
  @initialViewState={{hash lng=-123.12 lat=49.28 zoom=11}}
  @mapStyle="https://tiles.openfreemap.org/styles/liberty"
  @onClick={{this.onClick}}
  as |map|
>
  <map.Source @id="stops" @type="geojson" @data={{this.stops}} as |source|>
    <source.Layer @id="dots" @type="circle" @paint={{this.paint}} />
  </map.Source>
  <map.Marker @lngLat={{hash lng=-123.12 lat=49.28}} />
  <map.NavigationControl @position="top-right" />
</MeridianMap>`

<template>
  <p>
    Meridian is a port of
    <a href="https://visgl.github.io/react-maplibre/">@vis.gl/react-maplibre</a>. Each part of that
    API has an equivalent in Meridian. Most examples port line by line.
  </p>
  <h2>The same map in the two libraries</h2>
  <Code @code={{REACT}} @lang="jsx" />
  <Code @code={{EMBER}} @lang="handlebars" />

  <h2>API table</h2>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">React</t.Head><t.Head scope="col">Meridian</t.Head><t.Head
          scope="col"
        >Note</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>&lt;Map&gt;</code></t.Cell><t.Cell><code>&lt;MeridianMap as |map|&gt;</code></t.Cell><t.Cell
        >The name
          <code>Map</code>
          hides the JavaScript global in a
          <code>.gts</code>
          file.</t.Cell></t.Row>
      <t.Row><t.Cell><code>&lt;Source&gt;</code></t.Cell><t.Cell><code>&lt;map.Source as
            |source|&gt;</code></t.Cell><t.Cell>The id is optional.</t.Cell></t.Row>
      <t.Row><t.Cell><code>&lt;Layer&gt;</code></t.Cell><t.Cell><code>&lt;source.Layer&gt;</code>,
          <code>&lt;map.Layer @source=…&gt;</code></t.Cell><t.Cell><code>source.Layer</code>
          has the source already.</t.Cell></t.Row>
      <t.Row><t.Cell><code>interactiveLayerIds</code> and <code>onClick</code></t.Cell><t.Cell><code
          >@onClick</code>
          on the layer</t.Cell><t.Cell>The event has <code>features</code>.</t.Cell></t.Row>
      <t.Row><t.Cell><code>&lt;Marker&gt;</code></t.Cell><t.Cell><code>&lt;map.Marker @lngLat=…&gt;</code></t.Cell><t.Cell
        >The block is the marker.</t.Cell></t.Row>
      <t.Row><t.Cell><code>&lt;Popup&gt;</code></t.Cell><t.Cell><code>&lt;map.Popup @lngLat=…&gt;</code></t.Cell><t.Cell
        >The block is the content.</t.Cell></t.Row>
      <t.Row><t.Cell><code>&lt;NavigationControl&gt;</code> and the other controls</t.Cell><t.Cell
        ><code>&lt;map.NavigationControl&gt;</code>,
          <code>GeolocateControl</code>,
          <code>FullscreenControl</code>,
          <code>ScaleControl</code>,
          <code>AttributionControl</code>,
          <code>TerrainControl</code>,
          <code>LogoControl</code>,
          <code>GlobeControl</code></t.Cell><t.Cell>Each option is an argument.</t.Cell></t.Row>
      <t.Row><t.Cell><code>useControl</code></t.Cell><t.Cell><code>&lt;map.Control @create=…&gt;</code>,
          or
          <code>&lt;map.Control&gt;</code>
          with a block</t.Cell><t.Cell>The block is a custom control.</t.Cell></t.Row>
      <t.Row><t.Cell><code>useMap</code>, <code>MapProvider</code>, <code>ref</code></t.Cell><t.Cell
        ><code>map.instance</code>,
          <code>@onLoad</code></t.Cell><t.Cell>No service. Pass the instance where you need it.</t.Cell></t.Row>
      <t.Row><t.Cell><code>initialViewState</code></t.Cell><t.Cell><code
          >@initialViewState</code></t.Cell><t.Cell><code>lng</code>
          and
          <code>lat</code>, or
          <code>longitude</code>
          and
          <code>latitude</code>.</t.Cell></t.Row>
      <t.Row><t.Cell><code>viewState</code> and <code>onMove</code></t.Cell><t.Cell><code
          >@viewState</code>
          and
          <code>@onMove</code></t.Cell><t.Cell>The event has
          <code>viewState</code>.</t.Cell></t.Row>
      <t.Row><t.Cell><code>mapLib</code></t.Cell><t.Cell><code>@mapLib</code></t.Cell><t.Cell
        >Default: a dynamic import of
          <code>maplibre-gl</code>.</t.Cell></t.Row>
      <t.Row><t.Cell><code>terrain</code>,
          <code>sky</code>,
          <code>projection</code>,
          <code>light</code></t.Cell><t.Cell>The same arguments</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Cell>Other map options</t.Cell><t.Cell><code>@options</code></t.Cell><t.Cell>They
          apply one time.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Differences</h2>
  <ul>
    <li>Coordinates accept
      <code>{ lat, lng }</code>,
      <code>{ lat, lon }</code>,
      <code>{ latitude, longitude }</code>
      and
      <code>[lng, lat]</code>.</li>
    <li>In controlled mode, the state can refuse a camera move. In that case, Meridian puts the
      camera back after the move event. The React library stops the move before it shows.</li>
    <li>There is no
      <code>styleDiffing</code>. A change of
      <code>@mapStyle</code>
      loads the new style. Then the components of the template add their sources and layers again.</li>
    <li>The block of
      <code>&lt;MeridianMap&gt;</code>
      renders after the style loads. Use the
      <code>:loading</code>
      block to show something before that.</li>
  </ul>
</template>
