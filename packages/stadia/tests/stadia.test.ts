import { expect } from 'vitest'
import { conformance } from '@meridian-ts/conformance'
import type { Isochrone, Matrix, Place, Route } from '@meridian-ts/core'
import { stadia } from '../src/index'
import geocode from './fixtures/geocode.json'
import empty from './fixtures/empty.json'
import route from './fixtures/route.json'
import isochrone from './fixtures/isochrone.json'
import matrix from './fixtures/matrix.json'
import elevation from './fixtures/elevation.json'
import timezone from './fixtures/timezone.json'

const KEY = 'stadia-test-key'
const API = 'https://api.stadiamaps.com'
const path = (url: string) => {
  const { origin, pathname } = new URL(url)
  return origin + pathname
}

const whiteHouse = (place: Place) =>
  expect(place).toMatchObject({
    id: 'openaddresses:address:us/dc/statewide:aa53d4bd0fe295be',
    name: '1600 Pennsylvania Avenue NW',
    label: '1600 Pennsylvania Avenue NW, Washington, DC, USA',
    location: { lat: 38.897675, lng: -77.036547 },
    address: {
      houseNumber: '1600',
      street: 'Pennsylvania Avenue NW',
      district: 'White House Grounds',
      city: 'Washington',
      county: 'District of Columbia',
      region: 'District of Columbia',
      regionCode: 'DC',
      postcode: '20500',
      country: 'United States',
      countryCode: 'US',
    },
  })

conformance({
  name: 'stadia',
  create: options => stadia({ apiKey: KEY, ...options }),
  key: KEY,
  supports: [
    'geocoding.forward',
    'geocoding.reverse',
    'geocoding.autocomplete',
    'places.search',
    'places.nearby',
    'places.details',
    'routing.directions',
    'routing.isochrone',
    'routing.matrix',
    'elevation.at',
    'timezone.at',
    'staticMap.url',
  ],
  cases: [
    {
      fn: 'geocoding.forward',
      args: ['1600 Pennsylvania Ave NW', { limit: 1, countries: ['US'] }],
      response: geocode,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(path(request.url)).toBe(`${API}/geocoding/v1/search`)
        expect(Object.fromEntries(url.searchParams)).toEqual({
          text: '1600 Pennsylvania Ave NW',
          size: '1',
          'boundary.country': 'US',
          api_key: KEY,
        })
      },
      result: (places: Place[]) => whiteHouse(places[0]!),
    },
    {
      fn: 'geocoding.autocomplete',
      args: ['1600 Penn'],
      response: geocode,
      empty,
      request: request => expect(path(request.url)).toBe(`${API}/geocoding/v1/autocomplete`),
      result: (places: Place[]) => whiteHouse(places[0]!),
    },
    {
      fn: 'geocoding.reverse',
      args: [{ lat: 38.897675, lng: -77.036547 }],
      response: geocode,
      empty,
      request: request => {
        expect(path(request.url)).toBe(`${API}/geocoding/v1/reverse`)
        expect(new URL(request.url).searchParams.get('point.lon')).toBe('-77.036547')
      },
      result: (places: Place[]) => whiteHouse(places[0]!),
    },
    {
      fn: 'places.search',
      args: ['white house'],
      response: geocode,
      empty,
      request: request => {
        expect(path(request.url)).toBe(`${API}/geocoding/v1/search`)
        expect(new URL(request.url).searchParams.get('layers')).toBe('venue')
      },
      result: (places: Place[]) => whiteHouse(places[0]!),
    },
    {
      fn: 'places.nearby',
      args: [{ lat: 38.897675, lng: -77.036547 }, { radius: 500 }],
      response: geocode,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(path(request.url)).toBe(`${API}/geocoding/v1/reverse`)
        expect(url.searchParams.get('layers')).toBe('venue')
        expect(url.searchParams.get('boundary.circle.radius')).toBe('0.5')
      },
      result: (places: Place[]) => whiteHouse(places[0]!),
    },
    {
      fn: 'places.details',
      args: ['openaddresses:address:us/dc/statewide:aa53d4bd0fe295be'],
      response: geocode,
      request: request => {
        expect(path(request.url)).toBe(`${API}/geocoding/v1/place`)
        expect(new URL(request.url).searchParams.get('ids')).toBe(
          'openaddresses:address:us/dc/statewide:aa53d4bd0fe295be',
        )
      },
      result: (place: Place) => whiteHouse(place),
    },
    {
      fn: 'routing.directions',
      args: [
        [
          { lat: 60.5347155, lng: -149.543469 },
          { lat: 60.5349908, lng: -149.5485806 },
        ],
      ],
      response: route,
      request: request => {
        expect(request.method).toBe('POST')
        expect(request.url).toBe(`${API}/route/v1?api_key=${KEY}`)
        expect(request.body).toEqual({
          locations: [
            { lat: 60.5347155, lon: -149.543469 },
            { lat: 60.5349908, lon: -149.5485806 },
          ],
          costing: 'auto',
          units: 'km',
        })
      },
      result: (routes: Route[]) => {
        // The documented example has `units: miles`: 0.176 miles is 283 metres.
        expect(routes[0]!.distance).toBe(283)
        expect(routes[0]!.duration).toBe(11.487)
        expect(routes[0]!.geometry.coordinates).toHaveLength(10)
        expect(routes[0]!.legs[0]!.steps.map(s => s.maneuver)).toEqual(['kStart', 'kDestination'])
        expect(routes[0]!.legs[0]!.steps[0]!.instruction).toBe('Drive west on AK 1/Seward Highway.')
      },
    },
    {
      fn: 'routing.isochrone',
      args: [
        { lat: 49.2827, lng: -123.1207 },
        { mode: 'walk', minutes: [5], meters: [300] },
      ],
      response: isochrone,
      request: request => {
        expect(request.url).toBe(`${API}/isochrone/v1?api_key=${KEY}`)
        expect(request.body).toMatchObject({ costing: 'pedestrian', polygons: true })
      },
      result: (features: Isochrone[]) =>
        expect(features.map(f => f.properties)).toEqual([
          { value: 300, metric: 'distance' },
          { value: 5, metric: 'time' },
        ]),
    },
    {
      fn: 'routing.matrix',
      args: [
        [{ lat: 40.744014, lng: -73.990508 }],
        [
          { lat: 40.744014, lng: -73.990508 },
          { lat: 40.739735, lng: -73.979713 },
          { lat: 40.752522, lng: -73.985015 },
          { lat: 40.750117, lng: -73.983704 },
          { lat: 40.750552, lng: -73.993519 },
        ],
        { mode: 'walk' },
      ],
      response: matrix,
      request: request => {
        expect(request.url).toBe(`${API}/matrix/v1?api_key=${KEY}`)
        expect(request.body).toMatchObject({
          sources: [{ lat: 40.744014, lon: -73.990508 }],
          costing: 'pedestrian',
        })
      },
      result: (result: Matrix) => {
        expect(result.durations).toEqual([[0, 806, 909, 792, 869]])
        expect(result.distances).toEqual([[0, 1115, 1278, 1112, 1220]])
      },
    },
    {
      fn: 'elevation.at',
      args: [[{ lat: 59.436884, lng: 24.742595 }]],
      response: elevation,
      request: request => {
        expect(request.url).toBe(`${API}/elevation/v1?api_key=${KEY}`)
        expect(request.body).toEqual({ shape: [{ lat: 59.436884, lon: 24.742595 }] })
      },
      result: (metres: number[]) => expect(metres).toEqual([37]),
    },
    {
      fn: 'timezone.at',
      args: [{ lat: 47.3769, lng: 8.5417 }],
      response: timezone,
      request: request =>
        expect(request.url).toBe(`${API}/tz/lookup/v1?lat=47.3769&lng=8.5417&api_key=${KEY}`),
      result: (zone: string) => expect(zone).toBe('Europe/Zurich'),
    },
    {
      fn: 'staticMap.url',
      args: [
        {
          center: { lat: 59.438484, lng: 24.742595 },
          zoom: 14,
          width: 600,
          height: 400,
          scale: 2,
          style: 'outdoors',
          markers: [[24.742595, 59.436884], { lat: 59.437485, lng: 24.74315 }],
        },
      ],
      result: (url: string) => {
        // On a proxy, the suite checks the start of the URL.
        const parsed = new URL(url)
        expect(parsed.pathname.endsWith('/static/outdoors.png')).toBe(true)
        expect(parsed.searchParams.get('size')).toBe('600x400@2x')
        expect(parsed.searchParams.get('center')).toBe('59.438484,24.742595')
        expect(parsed.searchParams.get('zoom')).toBe('14')
        expect(parsed.searchParams.getAll('m')).toEqual([
          '59.436884,24.742595',
          '59.437485,24.74315',
        ])
      },
    },
    {
      fn: 'staticMap.url',
      name: 'defaults',
      args: [{ center: [24.742595, 59.438484], zoom: 3, width: 300, height: 200 }],
      result: (url: string) =>
        expect(url).toBe(
          'https://tiles.stadiamaps.com/static/alidade_smooth.png' +
            `?size=300x200&center=59.438484%2C24.742595&zoom=3&api_key=${KEY}`,
        ),
    },
    {
      fn: 'staticMap.url',
      name: 'scale 1',
      args: [{ center: [24.742595, 59.438484], zoom: 3, width: 300, height: 200, scale: 1 }],
      result: (url: string) => expect(new URL(url).searchParams.get('size')).toBe('300x200'),
    },
  ],
})
