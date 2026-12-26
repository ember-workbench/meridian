import { LatticeGrid } from '@ember-lattice/ember'
import { toLatLng, toLngLat, type LngLatLike } from '@meridian-ts/core'

// The shape of a Millwork `geohash` value. Meridian reads its `lat` and `lng`.
const geohash = { lat: 49.2847, lng: -123.1201, error: { lat: 0.0027, lng: 0.0055 }, precision: 6 }

const FORMS: { code: string; value: LngLatLike }[] = [
  { code: '{ lat: 49.28, lng: -123.12 }', value: { lat: 49.28, lng: -123.12 } },
  { code: '{ lat: 49.28, lon: -123.12 }', value: { lat: 49.28, lon: -123.12 } },
  {
    code: '{ latitude: 49.28, longitude: -123.12 }',
    value: { latitude: 49.28, longitude: -123.12 },
  },
  { code: '[-123.12, 49.28]', value: [-123.12, 49.28] },
  { code: 'a Millwork geohash value', value: geohash },
]

// The value of a cell: the result of the function of the column for the argument of the row.
const lngLat = ({ value }: { value: LngLatLike }) => JSON.stringify(toLngLat(value))
const latLng = ({ value }: { value: LngLatLike }) => JSON.stringify(toLatLng(value))

<template>
  <div class="lattice-frame" style="--rows: 5">
    <LatticeGrid @data={{FORMS}} @label="Coordinate forms" as |g|>
      <g.Column @id="code" @label="Argument" />
      <g.Column @id="toLngLat" @label="toLngLat" @value={{lngLat}} />
      <g.Column @id="toLatLng" @label="toLatLng" @value={{latLng}} />
    </LatticeGrid>
  </div>
</template>
