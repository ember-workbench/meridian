import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { array, fn, hash } from '@ember/helper'
import type * as GeoJSON from 'geojson'
import type { FilterSpecification, Map as MapLibreMap, MapLayerMouseEvent } from 'maplibre-gl'
import { toLngLat } from '@meridian-ts/core'
import { Button, Label, Slider } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { htmlSafe } from '@ember/template'
import { MAP_STYLE } from 'docs-app/lib/demo'

interface Listing {
  id: string
  title: string
  price: number
  beds: number
  /** A value object with `lat` and `lng`. A Millwork `latlng` value has this shape. */
  location: { readonly lat: number; readonly lng: number }
}

// Example data. These listings are not real.
const LISTINGS: Listing[] = [
  {
    id: 'a',
    title: 'Loft in Gastown',
    price: 749_000,
    beds: 1,
    location: { lat: 49.2838, lng: -123.1065 },
  },
  {
    id: 'b',
    title: 'Condo in Yaletown',
    price: 899_000,
    beds: 2,
    location: { lat: 49.2749, lng: -123.1225 },
  },
  {
    id: 'c',
    title: 'House in Kitsilano',
    price: 2_450_000,
    beds: 4,
    location: { lat: 49.2664, lng: -123.1602 },
  },
  {
    id: 'd',
    title: 'Townhouse in Mount Pleasant',
    price: 1_390_000,
    beds: 3,
    location: { lat: 49.2609, lng: -123.1052 },
  },
  {
    id: 'e',
    title: 'Studio in the West End',
    price: 529_000,
    beds: 0,
    location: { lat: 49.2861, lng: -123.1352 },
  },
  {
    id: 'f',
    title: 'Condo on Commercial Drive',
    price: 679_000,
    beds: 2,
    location: { lat: 49.2688, lng: -123.0697 },
  },
  {
    id: 'g',
    title: 'House in Kerrisdale',
    price: 3_100_000,
    beds: 5,
    location: { lat: 49.2329, lng: -123.1581 },
  },
  {
    id: 'h',
    title: 'Condo in Fairview',
    price: 815_000,
    beds: 2,
    location: { lat: 49.2642, lng: -123.1287 },
  },
]

// `toLngLat` reads each value object, so the listings become GeoJSON with no other code.
const FEATURES: GeoJSON.FeatureCollection = {
  type: 'FeatureCollection',
  features: LISTINGS.map(({ id, price, location }) => ({
    type: 'Feature',
    properties: { id, price },
    geometry: { type: 'Point', coordinates: toLngLat(location) },
  })),
}

const MONEY = new Intl.NumberFormat('en-CA', {
  style: 'currency',
  currency: 'CAD',
  maximumFractionDigits: 0,
})
const money = (value: number) => MONEY.format(value)

// The accessible name of the thumb of a slider.
const thumbLabel = (name: string) => () => name

export default class RealEstateSearch extends Component {
  @tracked maxPrice = 1_500_000
  @tracked hovered?: string
  map?: MapLibreMap

  onLoad = (map: MapLibreMap) => (this.map = map)

  get listings() {
    return LISTINGS.filter(listing => listing.price <= this.maxPrice)
  }

  // MapLibre applies the filter on the GPU. The source data does not change.
  get priceFilter(): FilterSpecification {
    return ['<=', ['get', 'price'], this.maxPrice]
  }

  get hoverFilter(): FilterSpecification {
    return ['==', ['get', 'id'], this.hovered ?? '']
  }

  setMaxPrice = ([price]: number[]) => (this.maxPrice = price!)
  hover = (id: string) => (this.hovered = id)
  leave = () => (this.hovered = undefined)

  // The pointer on a circle highlights the same listing in the list.
  hoverFeature = (event: MapLayerMouseEvent) => {
    const id: unknown = event.features?.[0]?.properties.id
    this.hovered = typeof id === 'string' ? id : undefined
  }

  show = (listing: Listing) => this.map?.easeTo({ center: toLngLat(listing.location), zoom: 14 })

  itemStyle = (listing: Listing) => {
    const color = listing.id === this.hovered ? '#b42318' : 'transparent'
    return htmlSafe(
      'display: block; width: 100%; height: auto; padding: 0.5rem; text-align: left; ' +
        `white-space: normal; border: 2px solid ${color}`,
    )
  }

  <template>
    <div class="panel">
      <Label>Maximum price
        <Slider
          @min={{500000}}
          @max={{3200000}}
          @step={{50000}}
          @value={{array this.maxPrice}}
          @onValueChange={{this.setMaxPrice}}
          @getThumbLabel={{thumbLabel "Maximum price"}}
          style="width: 10rem"
        />
      </Label>
      <span role="status">{{money this.maxPrice}}: {{this.listings.length}} listings</span>
    </div>
    <div class="split" style="--split: 17rem minmax(0, 1fr)">
      <ul style="max-height: 26rem; overflow: auto; margin: 0; padding: 0.5rem; list-style: none">
        {{#each this.listings key="id" as |listing|}}
          <li style="margin-bottom: 0.4rem">
            <Button
              @variant="ghost"
              type="button"
              style={{this.itemStyle listing}}
              {{on "mouseenter" (fn this.hover listing.id)}}
              {{on "mouseleave" this.leave}}
              {{on "focus" (fn this.hover listing.id)}}
              {{on "blur" this.leave}}
              {{on "click" (fn this.show listing)}}
            >
              <strong>{{listing.title}}</strong><br />
              {{money listing.price}},
              {{listing.beds}}
              bedrooms
            </Button>
          </li>
        {{/each}}
      </ul>
      <MeridianMap
        @mapStyle={{MAP_STYLE}}
        @initialViewState={{hash lng=-123.118 lat=49.265 zoom=11.3}}
        @onLoad={{this.onLoad}}
        as |map|
      >
        <map.Source @type="geojson" @data={{FEATURES}} as |source|>
          <source.Layer
            @type="circle"
            @filter={{this.priceFilter}}
            @paint={{hash
              circle-radius=8
              circle-color="#2563eb"
              circle-stroke-width=2
              circle-stroke-color="#ffffff"
            }}
            @cursor="pointer"
            @onMouseMove={{this.hoverFeature}}
            @onMouseLeave={{this.leave}}
          />
          <source.Layer
            @type="circle"
            @filter={{this.hoverFilter}}
            @paint={{hash
              circle-radius=13
              circle-color="#b42318"
              circle-stroke-width=3
              circle-stroke-color="#ffffff"
            }}
          />
        </map.Source>
      </MeridianMap>
    </div>
  </template>
}
