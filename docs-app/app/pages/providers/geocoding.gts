import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Geocoding from './examples/geocoding.gts'
import geocodingSource from './examples/geocoding.gts?raw'
import { Table } from '@ember-joinery/ember'

const CALLS = `// Text to places.
const places = await meridian.geocoding.forward('Stanley Park, Vancouver', {
  limit: 5,
  language: 'en',
  proximity: { lat: 49.28, lng: -123.12 },
  countries: ['CA'],
})

// A coordinate to places.
const [here] = await meridian.geocoding.reverse({ lat: 49.2827, lng: -123.1207 })

// Incomplete text to places, for a search box.
const suggestions = await meridian.geocoding.autocomplete('stanl', { limit: 5, signal })`

const PLACE = `interface Place {
  id: string // the id of the provider
  name: string // "Stanley Park"
  label: string // "Stanley Park, Vancouver, BC, Canada"
  location: { lat: number; lng: number }
  bbox?: [west: number, south: number, east: number, north: number]
  address?: Address // houseNumber, street, district, city, county, region, regionCode,
  //                    postcode, country, countryCode
  categories?: string[] // the category names of the provider, without change
  distance?: number // metres from the search origin, when the provider gives it
  raw: unknown // the object of the provider for this result, without change
}`

<template>
  <h2>The three functions</h2>
  <p>
    The
    <code>geocoding</code>
    capability has three functions. Each one gives a list of
    <code>Place</code>
    objects. An empty list means that the provider found no place.
  </p>
  <Code @code={{CALLS}} @lang="typescript" />
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Function</t.Head><t.Head scope="col">Input</t.Head><t.Head
          scope="col"
        >Options</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row>
        <t.Head scope="row"><code>forward(query, options)</code></t.Head>
        <t.Cell>Complete text, for example an address.</t.Cell>
        <t.Cell><code>limit</code>,
          <code>language</code>,
          <code>proximity</code>,
          <code>bbox</code>,
          <code>countries</code>,
          <code>signal</code></t.Cell>
      </t.Row>
      <t.Row>
        <t.Head scope="row"><code>reverse(lngLat, options)</code></t.Head>
        <t.Cell>A coordinate in a <code>LngLatLike</code> form.</t.Cell>
        <t.Cell><code>limit</code>, <code>language</code>, <code>signal</code></t.Cell>
      </t.Row>
      <t.Row>
        <t.Head scope="row"><code>autocomplete(text, options)</code></t.Head>
        <t.Cell>Incomplete text that the user types.</t.Cell>
        <t.Cell>The options of <code>forward</code>.</t.Cell>
      </t.Row>
    </t.Body>
  </Table>

  <h2>The options</h2>
  <ul>
    <li><code>limit</code>: the largest number of places.</li>
    <li><code>language</code>: a BCP 47 language tag, for example <code>en</code>.</li>
    <li><code>proximity</code>: results near this coordinate come first.</li>
    <li><code>bbox</code>: only results in these bounds, as
      <code>[west, south, east, north]</code>.</li>
    <li><code>countries</code>: ISO 3166-1 alpha-2 codes, for example <code>['CA']</code>.</li>
  </ul>
  <p>
    A provider does not always have a parameter for each option. The page of each adapter tells you
    what the adapter does in that condition. Not all providers have
    <code>autocomplete</code>: see the
    <LinkTo @route="page" @models={{array "providers" "support-table"}}>support table</LinkTo>.
  </p>

  <h2>The place</h2>
  <p>
    Each adapter changes the response of its provider into the same
    <code>Place</code>. The
    <code>location</code>
    is always
    <code>{ lat, lng }</code>. The
    <code>raw</code>
    field has the object of the provider, for the data that
    <code>Place</code>
    does not have.
  </p>
  <Code @code={{PLACE}} @lang="typescript" />

  <h2>Example</h2>
  <p>
    The form calls
    <code>forward</code>, and each result is a marker. A click on the map calls
    <code>reverse</code>, and the result is a popup.
  </p>
  <Example @title="Forward and reverse geocoding with Photon" @source={{geocodingSource}}>
    <Geocoding />
  </Example>
</template>
