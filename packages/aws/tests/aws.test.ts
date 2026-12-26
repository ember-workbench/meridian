import { describe, expect, it } from 'vitest'
import { conformance, recordingFetch } from '@meridian-ts/conformance'
import {
  MeridianError,
  ProviderError,
  type Isochrone,
  type Matrix,
  type Place,
  type Route,
} from '@meridian-ts/core'
import { aws } from '../src/index'
import geocode from './fixtures/geocode.json'
import reverseGeocode from './fixtures/reverse-geocode.json'
import suggest from './fixtures/suggest.json'
import searchText from './fixtures/search-text.json'
import searchNearby from './fixtures/search-nearby.json'
import place from './fixtures/place.json'
import routes from './fixtures/routes.json'
import isolines from './fixtures/isolines.json'
import routeMatrix from './fixtures/route-matrix.json'
import empty from './fixtures/empty.json'

const KEY = 'TEST_KEY'
const PLACES = 'https://places.geo.eu-central-1.amazonaws.com'
const ROUTES = 'https://routes.geo.eu-central-1.amazonaws.com'

/** The request goes to the provider host, or to the same service prefix on the proxy. */
const expectTarget = (url: string, host: string, service: string, path: string) => {
  const proxied = url.startsWith('https://proxy.test/geo')
  expect(url.split('?')[0]).toBe(proxied ? `https://proxy.test/geo/${service}${path}` : host + path)
}

conformance({
  name: 'aws',
  create: options => aws({ apiKey: KEY, region: 'eu-central-1', ...options }),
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
    'staticMap.url',
  ],
  cases: [
    {
      fn: 'geocoding.forward',
      args: [
        '510 W Georgia St, Vancouver, BC',
        { limit: 2, language: 'en', proximity: [-123.1, 49.3], countries: ['ca'] },
      ],
      response: geocode,
      empty,
      request: request => {
        expectTarget(request.url, PLACES, 'places', '/v2/geocode')
        expect(request.method).toBe('POST')
        expect(request.body).toEqual({
          QueryText: '510 W Georgia St, Vancouver, BC',
          MaxResults: 2,
          Language: 'en',
          BiasPosition: [-123.1, 49.3],
          Filter: { IncludeCountries: ['CA'] },
        })
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(1)
        expect(places[0]).toMatchObject({
          id: '<Redacted>',
          name: '510 W Georgia St, Vancouver, BC V6B 0M3, Canada',
          label: '510 W Georgia St, Vancouver, BC V6B 0M3, Canada',
          location: { lat: 49.28126, lng: -123.11694 },
          bbox: [-123.11832, 49.28036, -123.11556, 49.28216],
          address: {
            houseNumber: '510',
            street: 'W Georgia St',
            district: 'Downtown Vancouver',
            city: 'Vancouver',
            county: 'Metro Vancouver',
            region: 'British Columbia',
            regionCode: 'BC',
            postcode: 'V6B 0M3',
            country: 'Canada',
            countryCode: 'CA',
          },
        })
      },
    },
    {
      fn: 'geocoding.reverse',
      args: [
        { lat: 49.28126, lng: -123.11694 },
        { limit: 1, language: 'en' },
      ],
      response: reverseGeocode,
      empty,
      request: request => {
        expectTarget(request.url, PLACES, 'places', '/v2/reverse-geocode')
        expect(request.body).toEqual({
          QueryPosition: [-123.11694, 49.28126],
          MaxResults: 1,
          Language: 'en',
        })
      },
      result: (places: Place[]) => {
        expect(places[0]).toMatchObject({
          name: '510 W Georgia St, Vancouver, BC V6B 0M3, Canada',
          location: { lat: 49.28126, lng: -123.11694 },
          distance: 0,
          bbox: [-123.11813, 49.27786, -123.11076, 49.28246],
        })
      },
    },
    {
      fn: 'geocoding.autocomplete',
      args: ['hote', { limit: 5, proximity: [2.2982750966095398, 48.856078089325294] }],
      response: suggest,
      empty,
      request: request => {
        expectTarget(request.url, PLACES, 'places', '/v2/suggest')
        expect(request.body).toEqual({
          QueryText: 'hote',
          MaxResults: 5,
          BiasPosition: [2.2982750966095398, 48.856078089325294],
          AdditionalFeatures: ['Core'],
        })
      },
      // The fixture has one `Place` item and one `Query` item. A `Query` item has no position.
      result: (places: Place[]) => {
        expect(places).toHaveLength(1)
        expect(places[0]).toMatchObject({
          id: 'Redacted',
          name: 'Hôtel de Matignon (Hôtel Matignon)',
          label: 'Hôtel de Matignon, 57 Rue de Varenne, 75007 Paris, France',
          location: { lat: 48.85471, lng: 2.32072 },
          distance: 1650,
          address: { city: 'Paris', countryCode: 'FR' },
        })
        expect(places[0]!.categories).toContain('Tourist Attraction')
      },
    },
    {
      fn: 'geocoding.autocomplete',
      name: 'bbox',
      args: ['hote', { bbox: [2.2, 48.8, 2.4, 48.9], proximity: [2.3, 48.85] }],
      response: suggest,
      // The API accepts only one of `BiasPosition` and `Filter.BoundingBox`.
      request: request =>
        expect(request.body).toEqual({
          QueryText: 'hote',
          Filter: { BoundingBox: [2.2, 48.8, 2.4, 48.9] },
          AdditionalFeatures: ['Core'],
        }),
      result: (places: Place[]) => expect(places).toHaveLength(1),
    },
    {
      fn: 'places.search',
      args: ['Stanley Park', { proximity: [-123.11336, 49.26038], limit: 3 }],
      response: searchText,
      empty,
      request: request => {
        expectTarget(request.url, PLACES, 'places', '/v2/search-text')
        expect(request.body).toEqual({
          QueryText: 'Stanley Park',
          MaxResults: 3,
          BiasPosition: [-123.11336, 49.26038],
        })
      },
      result: (places: Place[]) => {
        expect(places[0]).toMatchObject({
          name: 'Stanley Park',
          label: 'Stanley Park, Stanley Park Dr, Vancouver, BC V6G, Canada',
          location: { lat: 49.29716, lng: -123.13593 },
          distance: 4405,
          categories: ['Park-Recreation Area', 'Tourist Attraction'],
        })
      },
    },
    {
      fn: 'places.nearby',
      args: [
        [55.30884, 25.26951],
        { radius: 500, categories: ['department_store'], limit: 2, language: 'ar' },
      ],
      response: searchNearby,
      empty,
      request: request => {
        expectTarget(request.url, PLACES, 'places', '/v2/search-nearby')
        expect(request.body).toEqual({
          QueryPosition: [55.30884, 25.26951],
          QueryRadius: 500,
          MaxResults: 2,
          Language: 'ar',
          Filter: { IncludeCategories: ['department_store'] },
        })
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(2)
        expect(places[0]).toMatchObject({
          name: 'هما',
          location: { lat: 25.26951, lng: 55.30884 },
          categories: ['Department Store'],
          address: { countryCode: 'AE' },
        })
        expect(places[1]!.bbox).toEqual([54.64906, 24.62308, 55.7371, 25.36995])
      },
    },
    {
      fn: 'places.details',
      args: ['AQAAAFUAcrFHu947', { language: 'en' }],
      response: place,
      request: request => {
        expectTarget(request.url, PLACES, 'places', '/v2/place/AQAAAFUAcrFHu947')
        expect(request.method).toBe('GET')
        expect(new URL(request.url).searchParams.get('language')).toBe('en')
      },
      result: (result: Place) => {
        expect(result).toMatchObject({
          name: 'London Eye',
          label: 'London Eye, County Hall, Westminster Bridge Road, London, SE1 7, United Kingdom',
          location: { lat: 51.50336, lng: -0.11953 },
          address: { city: 'London', region: 'England', postcode: 'SE1 7', countryCode: 'GB' },
        })
      },
    },
    {
      fn: 'routing.directions',
      args: [
        [
          [-123.118105, 49.282423],
          [-123.07, 49.26],
          [-123.020098, 49.232872],
        ],
        { mode: 'walk', alternatives: true, language: 'en' },
      ],
      response: routes,
      request: request => {
        expectTarget(request.url, ROUTES, 'routes', '/v2/routes')
        expect(request.body).toEqual({
          Origin: [-123.118105, 49.282423],
          Destination: [-123.020098, 49.232872],
          Waypoints: [{ Position: [-123.07, 49.26] }],
          TravelMode: 'Pedestrian',
          MaxAlternatives: 2,
          Languages: ['en'],
          LegGeometryFormat: 'Simple',
          LegAdditionalFeatures: ['Summary', 'TravelStepInstructions'],
        })
      },
      result: (result: Route[]) => {
        expect(result).toHaveLength(1)
        const route = result[0]!
        expect(route.geometry.coordinates).toEqual([
          [-123.1180883, 49.2824349],
          [-123.0203051, 49.2328499],
        ])
        // The documentation example has no summary: the totals are the sums of the steps.
        expect(route.distance).toBe(1288 + 262 + 1356 + 7092 + 65 + 50)
        expect(route.duration).toBe(102 + 24 + 134 + 568 + 26 + 18)
        expect(route.legs).toHaveLength(1)
        expect(route.legs[0]!.steps).toHaveLength(7)
        expect(route.legs[0]!.steps[1]).toEqual({
          instruction: '',
          distance: 262,
          duration: 24,
          maneuver: 'Ramp',
        })
      },
    },
    {
      fn: 'routing.isochrone',
      args: [[-123.11679620827039, 49.28147612192166], { minutes: [10, 20], mode: 'drive' }],
      response: isolines,
      request: request => {
        expectTarget(request.url, ROUTES, 'routes', '/v2/isolines')
        expect(request.body).toEqual({
          Origin: [-123.11679620827039, 49.28147612192166],
          Thresholds: { Time: [600, 1200] },
          TravelMode: 'Car',
          IsolineGeometryFormat: 'Simple',
        })
      },
      result: (result: Isochrone[]) => {
        expect(result).toHaveLength(3)
        // The fixture has thresholds of 500, 1000 and 1500 seconds.
        expect(result.map(feature => feature.properties)).toEqual([
          { value: 500 / 60, metric: 'time' },
          { value: 1000 / 60, metric: 'time' },
          { value: 25, metric: 'time' },
        ])
        expect(result[0]!.geometry.type).toBe('Polygon')
        expect(result[0]!.geometry.coordinates[0]).toHaveLength(5)
      },
    },
    {
      fn: 'routing.isochrone',
      name: 'distance',
      args: [[-123.1, 49.28], { meters: [1000] }],
      response: isolines,
      request: request =>
        expect(request.body).toMatchObject({ Thresholds: { Distance: [1000] }, TravelMode: 'Car' }),
      result: (result: Isochrone[]) => expect(result).toHaveLength(3),
    },
    {
      fn: 'routing.matrix',
      args: [
        [
          [-123.11679620827039, 49.28147612192166],
          [-123.11179620827039, 49.3014761219],
        ],
        [[-123.112317039, 49.28897192166]],
      ],
      response: routeMatrix,
      request: request => {
        expectTarget(request.url, ROUTES, 'routes', '/v2/route-matrix')
        expect(request.body).toEqual({
          Origins: [
            { Position: [-123.11679620827039, 49.28147612192166] },
            { Position: [-123.11179620827039, 49.3014761219] },
          ],
          Destinations: [{ Position: [-123.112317039, 49.28897192166] }],
          TravelMode: 'Car',
          RoutingBoundary: { Unbounded: true },
        })
      },
      result: (matrix: Matrix) => {
        expect(matrix.distances).toEqual([[1907], [5629]])
        expect(matrix.durations).toEqual([[343], [954]])
      },
    },
    {
      fn: 'staticMap.url',
      args: [
        {
          center: [-123.1156126, 49.2767046],
          zoom: 15,
          width: 1024,
          height: 512,
          scale: 2,
          style: 'Satellite',
          markers: [[-123.1121, 49.27678], { lat: 49.28, lng: -123.12 }],
        },
      ],
      result: (result: string) => {
        const url = new URL(result)
        expect(url.pathname.endsWith('/v2/static/map@2x')).toBe(true)
        expect(url.searchParams.get('center')).toBe('-123.1156126,49.2767046')
        expect(url.searchParams.get('zoom')).toBe('15')
        expect(url.searchParams.get('width')).toBe('1024')
        expect(url.searchParams.get('height')).toBe('512')
        expect(url.searchParams.get('style')).toBe('Satellite')
        expect(url.searchParams.get('compact-overlay')).toBe(
          'point:-123.1121,49.27678|point:-123.12,49.28',
        )
        if (!result.startsWith('https://proxy.test')) {
          expect(url.origin).toBe('https://maps.geo.eu-central-1.amazonaws.com')
        } else {
          expect(url.pathname).toBe('/geo/maps/v2/static/map@2x')
        }
      },
    },
  ],
})

describe('aws: the limits of the provider', () => {
  const create = (body: unknown) => {
    const { fetch, requests } = recordingFetch(body)
    return { provider: aws({ apiKey: KEY, region: 'eu-central-1', fetch }), requests }
  }

  it('gives null in the matrix for a pair that has an error', async () => {
    const { provider } = create({
      ErrorCount: 1,
      RouteMatrix: [
        [
          { Distance: 0, Duration: 0, Error: 'NoRoute' },
          { Distance: 5, Duration: 7 },
        ],
      ],
    })
    const matrix = await provider.routing!.matrix!(
      [[0, 0]],
      [
        [1, 1],
        [2, 2],
      ],
    )
    expect(matrix.distances).toEqual([[null, 5]])
    expect(matrix.durations).toEqual([[null, 7]])
  })

  it('uses the summaries and the instructions when the response has them', async () => {
    const { provider } = create({
      Routes: [
        {
          Summary: { Distance: 900, Duration: 90 },
          Legs: [
            {
              Geometry: {
                LineString: [
                  [0, 0],
                  [1, 1],
                  [2, 2],
                ],
              },
              PedestrianLegDetails: {
                Summary: { Overview: { Distance: 800, Duration: 80 } },
                TravelSteps: [
                  {
                    Type: 'Turn',
                    Distance: 5,
                    Duration: 6,
                    Instruction: 'Turn left',
                    GeometryOffset: 1,
                  },
                ],
              },
            },
          ],
        },
      ],
    })
    const [route] = await provider.routing!.directions!([
      [0, 0],
      [2, 2],
    ])
    expect(route).toMatchObject({ distance: 900, duration: 90 })
    expect(route!.legs[0]).toMatchObject({ distance: 800, duration: 80 })
    expect(route!.legs[0]!.steps[0]).toEqual({
      instruction: 'Turn left',
      distance: 5,
      duration: 6,
      maneuver: 'Turn',
      location: { lat: 1, lng: 1 },
    })
  })

  it('makes a MultiPolygon for an isoline with more than one shape', async () => {
    const ring = [
      [0, 0],
      [1, 0],
      [1, 1],
      [0, 0],
    ]
    const { provider } = create({
      Isolines: [
        { DistanceThreshold: 1000, Geometries: [{ Polygon: [ring] }, { Polygon: [ring] }] },
      ],
    })
    const [feature] = await provider.routing!.isochrone!([0, 0], { meters: [1000] })
    expect(feature).toEqual({
      type: 'Feature',
      geometry: { type: 'MultiPolygon', coordinates: [[ring], [ring]] },
      properties: { value: 1000, metric: 'distance' },
    })
  })

  it('rejects the calls that the API cannot do', async () => {
    const { provider, requests } = create(empty)
    const from: [number, number][] = [
      [0, 0],
      [1, 1],
    ]
    // Amazon Location has no bicycle travel mode.
    await expect(provider.routing!.directions!(from, { mode: 'bike' })).rejects.toThrow(
      MeridianError,
    )
    // SearchText needs a bias position or a bounding box.
    await expect(provider.places!.search!('coffee')).rejects.toThrow(MeridianError)
    // An isoline request needs thresholds of one type.
    await expect(provider.routing!.isochrone!([0, 0])).rejects.toThrow(MeridianError)
    expect(requests).toEqual([])
  })

  it('leaves out a result that has no position', async () => {
    const { provider } = create({
      ResultItems: [
        { PlaceId: 'a', Title: 'A' },
        { PlaceId: 'b', Title: 'B', Position: [1, 2] },
      ],
    })
    const results = await Promise.all([
      provider.geocoding!.forward!('x'),
      provider.geocoding!.reverse!([1, 2]),
      provider.places!.search!('x', { proximity: [1, 2] }),
      provider.places!.nearby!([1, 2]),
    ])
    expect(results.map(places => places.map(place => place.id))).toEqual([
      ['b'],
      ['b'],
      ['b'],
      ['b'],
    ])
  })

  it('rejects with ProviderError when a place has no position', async () => {
    const { provider } = create({ PlaceId: 'a', Title: 'A' })
    await expect(provider.places!.details!('a')).rejects.toThrow(ProviderError)
  })

  it('makes a route from a leg with a very long line', async () => {
    const LineString = Array.from({ length: 200_000 }, (_, i) => [i / 200_000, 0])
    const { provider } = create({ Routes: [{ Legs: [{ Geometry: { LineString } }] }] })
    const [route] = await provider.routing!.directions!([
      [0, 0],
      [1, 0],
    ])
    expect(route!.geometry.coordinates).toHaveLength(200_000)
  })

  it('makes a place from a result with only a position, or with only a label', async () => {
    const { provider } = create({
      ResultItems: [{ Position: [1, 2] }, { Position: [1, 2], Address: { Label: 'L' } }],
    })
    const [plain, labelled] = await provider.geocoding!.forward!('x')
    expect(plain).toMatchObject({ id: '1,2', name: '', label: '', location: { lat: 2, lng: 1 } })
    for (const key of ['bbox', 'categories', 'distance']) expect(plain).not.toHaveProperty(key)
    expect(labelled).toMatchObject({ name: 'L', label: 'L' })
  })

  it('uses the title as the label of a result with no address label', async () => {
    const { provider } = create({ ResultItems: [{ Position: [1, 2], Title: 'T' }] })
    expect((await provider.geocoding!.forward!('x'))[0]).toMatchObject({ name: 'T', label: 'T' })
  })

  it('sends the countries and the bounds in one filter', async () => {
    const { provider, requests } = create(empty)
    const options = { bbox: [1, 2, 3, 4] as [number, number, number, number], countries: ['ca'] }
    await provider.places!.search!('x', { ...options, proximity: [1, 2] })
    await provider.geocoding!.autocomplete!('x', options)
    await provider.geocoding!.autocomplete!('x', { countries: [] })
    const Filter = { BoundingBox: [1, 2, 3, 4], IncludeCountries: ['CA'] }
    expect(requests.map(r => r.body)).toEqual([
      { QueryText: 'x', Filter },
      { QueryText: 'x', Filter, AdditionalFeatures: ['Core'] },
      { QueryText: 'x', AdditionalFeatures: ['Core'] },
    ])
  })

  it('sends the minutes, and not the metres, for an isochrone with the two', async () => {
    const { provider, requests } = create(isolines)
    await provider.routing!.isochrone!([0, 0], { minutes: [1], meters: [5] })
    await provider.routing!.isochrone!([0, 0], { minutes: [], meters: [5] })
    expect(requests.map(r => (r.body as { Thresholds: unknown }).Thresholds)).toEqual([
      { Time: [60] },
      { Distance: [5] },
    ])
  })

  it('makes a leg of a ferry, and a step with no distance and no known position', async () => {
    const { provider } = create({
      Routes: [
        {
          Legs: [
            {
              FerryLegDetails: { TravelSteps: [{ Type: 'Sail', Duration: 6, GeometryOffset: 3 }] },
            },
            {},
          ],
        },
      ],
    })
    const [route] = await provider.routing!.directions!([
      [0, 0],
      [2, 2],
    ])
    expect(route!.legs).toEqual([
      {
        distance: 0,
        duration: 6,
        steps: [{ instruction: '', distance: 0, duration: 6, maneuver: 'Sail' }],
      },
      { distance: 0, duration: 0, steps: [] },
    ])
    expect(route!.geometry.coordinates).toEqual([])
  })

  it('makes an empty polygon from an isoline shape with no polygon', async () => {
    const { provider } = create({ Isolines: [{ TimeThreshold: 60, Geometries: [{}] }] })
    const [feature] = await provider.routing!.isochrone!([0, 0], { minutes: [1] })
    expect(feature!.geometry).toEqual({ type: 'Polygon', coordinates: [] })
  })
})
