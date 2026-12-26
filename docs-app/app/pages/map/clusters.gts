import Example from 'docs-app/components/example'
import ClusterLayers from './examples/cluster-layers.gts'
import clusterLayersSource from './examples/cluster-layers.gts?raw'
import ClusterMarkers from './examples/cluster-markers.gts'
import clusterMarkersSource from './examples/cluster-markers.gts?raw'
import { Table } from '@ember-joinery/ember'

<template>
  <p>
    <code>&lt;map.Cluster&gt;</code>
    groups points that are near each other. It is a GeoJSON source with the cluster option of
    MapLibre.
    <code>@data</code>
    is the points, or the URL of them.
  </p>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Argument</t.Head><t.Head
          scope="col"
        >Meaning</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>@radius</code></t.Cell><t.Cell>The cluster radius in pixels. Default 50.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@maxZoom</code></t.Cell><t.Cell>Above this zoom, the map shows no
          clusters.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@minPoints</code></t.Cell><t.Cell>The minimum number of points in a
          cluster.</t.Cell></t.Row>
      <t.Row><t.Cell><code>@properties</code></t.Cell><t.Cell>Aggregate values for each cluster: the
          <code>clusterProperties</code>
          of the MapLibre style specification.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Clusters as layers</h2>
  <p>
    <code>cluster.Layer</code>
    is a layer of the cluster source. A cluster feature has the property
    <code>point_count</code>. Use it in a filter to draw clusters and single points in different
    layers.
  </p>
  <Example @title="Three layers, and a click that opens a cluster" @source={{clusterLayersSource}}>
    <ClusterLayers />
  </Example>

  <h2>Clusters as markers</h2>
  <p>
    <code>cluster.clusters</code>
    and
    <code>cluster.points</code>
    are the clusters and the single points in view. They change when the camera stops. Render them
    with
    <code>\{{#each}}</code>
    and markers when you want HTML content.
  </p>
  <Example @title="Markers for clusters and points" @source={{clusterMarkersSource}}>
    <ClusterMarkers />
  </Example>

  <h2>Open a cluster</h2>
  <p>
    <code>cluster.expand</code>
    takes one item of
    <code>cluster.clusters</code>. It moves the camera to the zoom where that cluster divides. The
    two examples above call it from a click.
  </p>
  <p>
    Each item of
    <code>cluster.clusters</code>
    has
    <code>id</code>,
    <code>location</code>,
    <code>count</code>
    and
    <code>properties</code>. Each item of
    <code>cluster.points</code>
    has
    <code>location</code>,
    <code>properties</code>
    and
    <code>feature</code>.
  </p>
</template>
