import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import RealEstateSearch from './examples/real-estate-search.gts'
import source from './examples/real-estate-search.gts?raw'

const FILTER = `get priceFilter(): FilterSpecification {
  return ['<=', ['get', 'price'], this.maxPrice]
}

<source.Layer @type="circle" @filter={{this.priceFilter}} … />`

const HOVER = `get hoverFilter(): FilterSpecification {
  return ['==', ['get', 'id'], this.hovered ?? '']
}`

const MILLWORK = `// app/schemas/listing.ts
import { valueField } from '@millwork-ts/warp-drive'
import { withDefaults } from '@warp-drive/core/reactive'

export const ListingSchema = withDefaults({
  type: 'listing',
  fields: [
    { kind: 'field', name: 'title' },
    { kind: 'field', name: 'price' },
    { kind: 'field', name: 'beds' },
    // The \`latlng\` codec of Millwork gives a frozen { lat, lng } value.
    valueField('location', 'latlng'),
  ],
})`

const USE = `{{#each this.listings as |listing|}}
  <map.Marker @lngLat={{listing.location}} />
{{/each}}

// The same value is an argument of each provider function.
const [place] = await meridian.geocoding.reverse(listing.location)`

<template>
  <h2>The application</h2>
  <p>
    A list of listings and a map show the same data. The price control filters the two. A listing
    under the pointer, or with the focus, has a highlight on the map. A circle under the pointer has
    a highlight in the list.
  </p>
  <Example @title="Real estate search" @source={{source}}><RealEstateSearch /></Example>

  <h2>The data</h2>
  <p>
    Each listing is a plain object. Its
    <code>location</code>
    is a value object of the shape
    <code>{ lat, lng }</code>.
    <code>toLngLat</code>
    changes it into the
    <code>[lng, lat]</code>
    position of a GeoJSON point.
  </p>

  <h2>The price filter</h2>
  <p>
    The source has all listings, and its data does not change. The
    <code>@filter</code>
    argument of the layer selects the circles. When the price changes, Meridian calls
    <code>setFilter</code>
    on the layer. The list uses the same number in a getter.
  </p>
  <Code @code={{FILTER}} @lang="typescript" />

  <h2>The highlight</h2>
  <p>
    The
    <code>hovered</code>
    field has the id of one listing. A second layer shows only that listing, with a larger circle.
    The list buttons set the field on
    <code>mouseenter</code>
    and
    <code>focus</code>. The
    <code>@onMouseMove</code>
    argument of the first layer sets the field from the feature under the pointer.
  </p>
  <Code @code={{HOVER}} @lang="typescript" />

  <h2>The same listing as a WarpDrive record</h2>
  <p>
    <a href="https://ember-workbench.dev/millwork/">Millwork</a>
    (<code>@millwork-ts/*</code>) gives value objects to WarpDrive records. With its
    <code>latlng</code>
    codec, the
    <code>location</code>
    of a record is a frozen
    <code>{ lat, lng }</code>
    object. This guide does not install Millwork, so this part is code only.
  </p>
  <Code @code={{MILLWORK}} @lang="typescript" />
  <p>
    The coordinate types of Meridian are structural: an object with
    <code>lat</code>
    and
    <code>lng</code>
    is a valid coordinate. Thus the record value works with no bridge and no dependency between the
    two libraries. The example above does not change.
  </p>
  <Code @code={{USE}} @lang="handlebars" />
</template>
