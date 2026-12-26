import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn, hash } from '@ember/helper'
import type { Map as MapLibreMap } from 'maplibre-gl'
import { defineMeridian, type LatLng, type Place } from '@meridian-ts/core'
import { Button, Label } from '@ember-joinery/ember'
import { formatDistance, MeridianMap, PlaceAutocomplete } from '@meridian-ts/ember'
import { photon } from '@meridian-ts/photon'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { KEYLESS } from 'docs-app/pages/providers/recorded'

// `KEYLESS.photon` is `{}` in the browser, so the example calls the public Photon server.
const meridian = defineMeridian({ geocoding: photon(KEYLESS.photon) })

interface Store {
  id: string
  name: string
  address: string
  location: LatLng
}

// Example data. These stores are not real.
const STORES: Store[] = [
  {
    id: 'gastown',
    name: 'Gastown',
    address: '12 Water St',
    location: { lat: 49.2843, lng: -123.1089 },
  },
  {
    id: 'yaletown',
    name: 'Yaletown',
    address: '1100 Mainland St',
    location: { lat: 49.2757, lng: -123.1211 },
  },
  {
    id: 'kitsilano',
    name: 'Kitsilano',
    address: '2200 W 4th Ave',
    location: { lat: 49.2681, lng: -123.1569 },
  },
  {
    id: 'mount-pleasant',
    name: 'Mount Pleasant',
    address: '2500 Main St',
    location: { lat: 49.2625, lng: -123.1008 },
  },
  {
    id: 'west-end',
    name: 'West End',
    address: '1000 Denman St',
    location: { lat: 49.2872, lng: -123.1412 },
  },
  {
    id: 'commercial',
    name: 'Commercial Drive',
    address: '1500 Commercial Dr',
    location: { lat: 49.2706, lng: -123.0695 },
  },
  {
    id: 'kerrisdale',
    name: 'Kerrisdale',
    address: '2100 W 41st Ave',
    location: { lat: 49.2341, lng: -123.1554 },
  },
  {
    id: 'lonsdale',
    name: 'Lonsdale',
    address: '100 Lonsdale Ave',
    location: { lat: 49.3116, lng: -123.0789 },
  },
]

const NEAR = { limit: 5, proximity: { lat: 49.28, lng: -123.12 } }
const RADIANS = Math.PI / 180

/** The distance between two coordinates in metres (the haversine formula). */
function metres(a: LatLng, b: LatLng): number {
  const h =
    Math.sin(((b.lat - a.lat) * RADIANS) / 2) ** 2 +
    Math.cos(a.lat * RADIANS) *
      Math.cos(b.lat * RADIANS) *
      Math.sin(((b.lng - a.lng) * RADIANS) / 2) ** 2
  return 2 * 6_371_000 * Math.asin(Math.sqrt(h))
}

export default class StoreLocator extends Component {
  @tracked origin?: Place
  @tracked selected?: Store
  map?: MapLibreMap

  onLoad = (map: MapLibreMap) => (this.map = map)

  // With a searched place, each store has its distance, and the nearest store comes first.
  get rows(): { store: Store; distance?: number }[] {
    const { origin } = this
    if (!origin) return STORES.map(store => ({ store }))
    return STORES.map(store => ({ store, distance: metres(origin.location, store.location) })).sort(
      (a, b) => a.distance - b.distance,
    )
  }

  search = (place: Place) => {
    this.origin = place
    this.selected = undefined
    this.map?.flyTo({ center: [place.location.lng, place.location.lat], zoom: 12 })
  }

  // A click on a marker and a click on a list item do the same thing.
  select = (store: Store) => {
    this.selected = store
    document.getElementById(`store-${store.id}`)?.scrollIntoView({ block: 'nearest' })
    this.map?.easeTo({ center: [store.location.lng, store.location.lat] })
  }

  close = () => (this.selected = undefined)
  isSelected = (store: Store) => (store === this.selected ? 'true' : 'false')

  <template>
    <div class="panel">
      <Label for="store-search">Find stores near</Label>
      <PlaceAutocomplete
        id="store-search"
        placeholder="An address or a place"
        @provider={{meridian.geocoding}}
        @options={{NEAR}}
        @onSelect={{this.search}}
      />
      <span role="status">{{if this.origin "Sorted by distance." "All stores."}}</span>
    </div>
    <div class="split" style="--split: 16rem minmax(0, 1fr)">
      <ul style="max-height: 26rem; overflow: auto; margin: 0; padding: 0.5rem; list-style: none">
        {{#each this.rows key="store" as |row|}}
          <li id="store-{{row.store.id}}" style="margin-bottom: 0.4rem">
            <Button
              @variant="outline"
              type="button"
              style="display: block; width: 100%; height: auto; padding: 0.5rem; text-align: left; white-space: normal"
              aria-pressed={{this.isSelected row.store}}
              {{on "click" (fn this.select row.store)}}
            >
              <strong>{{row.store.name}}</strong><br />
              {{row.store.address}}
              {{#if row.distance}}<br />{{formatDistance row.distance}}{{/if}}
            </Button>
          </li>
        {{/each}}
      </ul>
      <MeridianMap
        @mapStyle={{MAP_STYLE}}
        @initialViewState={{hash lng=-123.115 lat=49.272 zoom=11}}
        @onLoad={{this.onLoad}}
        as |map|
      >
        {{#each STORES as |store|}}
          <map.Marker @lngLat={{store.location}} @onClick={{fn this.select store}} />
        {{/each}}
        {{#if this.origin}}
          <map.Marker @lngLat={{this.origin.location}} @color="#b42318" />
        {{/if}}
        {{#if this.selected}}
          {{! A click on the map does not close the popup: the store stays selected in the list. }}
          <map.Popup
            @lngLat={{this.selected.location}}
            @offset={{30}}
            @closeOnClick={{false}}
            @onClose={{this.close}}
          >
            <strong>{{this.selected.name}}</strong><br />{{this.selected.address}}
          </map.Popup>
        {{/if}}
      </MeridianMap>
    </div>
  </template>
}
