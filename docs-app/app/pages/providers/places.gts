import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Places from './examples/places.gts'
import placesSource from './examples/places.gts?raw'
import { Table } from '@ember-joinery/ember'

const CALLS = `// Places that match the text.
const cafes = await meridian.places.search('coffee', {
  proximity: { lat: 49.28, lng: -123.12 },
  limit: 10,
})

// Places around a coordinate.
const near = await meridian.places.nearby({ lat: 49.28, lng: -123.12 }, { radius: 500 })

// One place, from the id of a result of the same provider.
const place = await meridian.places.details(cafes[0].id)`

<template>
  <h2>The three functions</h2>
  <p>
    The
    <code>places</code>
    capability finds points of interest: shops, restaurants, parks.
    <code>search</code>
    and
    <code>nearby</code>
    give a list of
    <code>Place</code>
    objects.
    <code>details</code>
    gives one
    <code>Place</code>.
  </p>
  <Code @code={{CALLS}} @lang="typescript" />
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Function</t.Head><t.Head scope="col">Options</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row>
        <t.Head scope="row"><code>search(text, options)</code></t.Head>
        <t.Cell>The options of
          <code>geocoding.forward</code>, and
          <code>categories</code></t.Cell>
      </t.Row>
      <t.Row>
        <t.Head scope="row"><code>nearby(lngLat, options)</code></t.Head>
        <t.Cell><code>radius</code>
          in metres,
          <code>categories</code>,
          <code>limit</code>,
          <code>language</code>,
          <code>signal</code></t.Cell>
      </t.Row>
      <t.Row>
        <t.Head scope="row"><code>details(id, options)</code></t.Head>
        <t.Cell><code>language</code>, <code>signal</code></t.Cell>
      </t.Row>
    </t.Body>
  </Table>

  <h2>Rules</h2>
  <ul>
    <li>An id belongs to one provider. Give
      <code>details</code>
      an id that came from the same provider.</li>
    <li><code>categories</code>
      are the category names or ids of the provider, in options and in results. Meridian does not
      change them.</li>
    <li><code>distance</code>
      is in metres. A result has it only when the provider gives it.</li>
    <li>Some providers need a search center for
      <code>search</code>:
      <code>proximity</code>
      or
      <code>bbox</code>. The page of each adapter says so.</li>
  </ul>

  <h2>Example</h2>
  <Example @title="Search for a place with Amazon Location" @source={{placesSource}} @map={{false}}>
    <:default><Places /></:default>
    <:note>Recorded response. Add your key to call the live API:
      <code>aws({ apiKey: 'YOUR_API_KEY', region: 'eu-central-1' })</code>.</:note>
  </Example>
</template>
