import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import StoreLocator from './examples/store-locator.gts'
import source from './examples/store-locator.gts?raw'

const STATE = `@tracked origin?: Place   // the place that the user searched
@tracked selected?: Store // the store of the open popup`

const ROWS = `get rows() {
  const { origin } = this
  if (!origin) return STORES.map(store => ({ store }))
  return STORES.map(store => ({ store, distance: metres(origin.location, store.location) }))
    .sort((a, b) => a.distance - b.distance)
}`

const SELECT = `select = (store: Store) => {
  this.selected = store
  document.getElementById(\`store-\${store.id}\`)?.scrollIntoView({ block: 'nearest' })
  this.map?.easeTo({ center: [store.location.lng, store.location.lat] })
}`

<template>
  <h2>The application</h2>
  <p>
    A list of stores and a map show the same data. Search for an area: the list sorts by distance
    from that place. Click a store in the list or on the map: its popup opens, and the list scrolls
    to it.
  </p>
  <Example @title="Store locator" @source={{source}}><StoreLocator /></Example>

  <h2>The state</h2>
  <p>
    The component has two tracked fields. The list, the markers and the popup read them. No code
    copies state into the map: the template is the state of the map.
  </p>
  <Code @code={{STATE}} @lang="typescript" />

  <h2>Search for an area</h2>
  <p>
    <code>&lt;PlaceAutocomplete&gt;</code>
    gives the selected
    <code>Place</code>
    to
    <code>search</code>. The handler keeps the place and moves the camera with the map instance from
    <code>@onLoad</code>. The red marker shows the place.
  </p>

  <h2>The distance</h2>
  <p>
    The
    <code>rows</code>
    getter adds the distance from the searched place to each store, and sorts the stores. The
    distance is a straight line. For the travel distance, use
    <code>routing.matrix</code>
    with the place as the origin and the stores as the destinations.
    <code>formatDistance</code>
    makes the text.
  </p>
  <Code @code={{ROWS}} @lang="typescript" />

  <h2>The list and the map in sync</h2>
  <p>
    A marker and a list item call the same
    <code>select</code>
    function. The popup is in the template only while a store is selected. The popup has
    <code>@closeOnClick=\{{false}}</code>, so a click on the map does not clear the selection.
  </p>
  <Code @code={{SELECT}} @lang="typescript" />

  <h2>More stores</h2>
  <p>
    A marker is a DOM element. For hundreds of stores, use
    <code>&lt;map.Cluster&gt;</code>
    or a circle layer in the place of the markers.
  </p>
</template>
