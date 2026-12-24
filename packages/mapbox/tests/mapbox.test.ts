import { describe, expect, it } from 'vitest'
import { conformance, recordingFetch } from '@meridian-ts/conformance'
import {
  MeridianError,
  type Isochrone,
  type Matrix,
  type Place,
  type Route,
} from '@meridian-ts/core'
import { mapbox } from '../src/index'
import geocode from './fixtures/geocode.json'
import searchboxForward from './fixtures/searchbox-forward.json'
import searchboxCategory from './fixtures/searchbox-category.json'
import searchboxReverse from './fixtures/searchbox-reverse.json'
import searchboxRetrieve from './fixtures/searchbox-retrieve.json'
import directions from './fixtures/directions.json'
import isochrone from './fixtures/isochrone.json'
import matrix from './fixtures/matrix.json'

const empty = { type: 'FeatureCollection', features: [] }
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/

conformance({
  name: 'mapbox',
  create: options => mapbox({ accessToken: 'TEST_KEY', ...options }),
  key: 'TEST_KEY',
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
        '974 2100 South, Salt Lake City',
        {
          limit: 2,
          language: 'en',
          proximity: [-111.9, 40.7],
          bbox: [-112.1, 40.6, -111.7, 40.9],
          countries: ['US', 'CA'],
        },
      ],
      response: geocode,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.origin + url.pathname).toBe('https://api.mapbox.com/search/geocode/v6/forward')
        expect(url.searchParams.get('q')).toBe('974 2100 South, Salt Lake City')
        expect(url.searchParams.get('access_token')).toBe('TEST_KEY')
        expect(url.searchParams.get('autocomplete')).toBe('false')
        expect(url.searchParams.get('limit')).toBe('2')
        expect(url.searchParams.get('language')).toBe('en')
        expect(url.searchParams.get('proximity')).toBe('-111.9,40.7')
        expect(url.searchParams.get('bbox')).toBe('-112.1,40.6,-111.7,40.9')
        expect(url.searchParams.get('country')).toBe('US,CA')
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(2)
        expect(places[0]).toMatchObject({
          id: 'dXJuOm1ieGFkcjo5ZDQzNzM1Mi0xZGZiLTRkNTItYWMxNC01MzllZjY5ODIwMmI',
          name: '974 2100 South',
          label: '974 2100 South, Salt Lake City, Utah 84106, United States',
          location: { lat: 40.725163, lng: -111.86313 },
          categories: ['address'],
          address: {
            houseNumber: '974',
            street: '2100 South',
            district: 'Fairmont',
            city: 'Salt Lake City',
            county: 'Salt Lake County',
            region: 'Utah',
            regionCode: 'US-UT',
            postcode: '84106',
            country: 'United States',
            countryCode: 'US',
          },
        })
      },
    },
    {
      fn: 'geocoding.autocomplete',
      args: ['974 21'],
      response: geocode,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/search/geocode/v6/forward')
        expect(url.searchParams.get('autocomplete')).toBe('true')
      },
      result: (places: Place[]) => expect(places[1]!.address!.city).toBe('South Salt Lake'),
    },
    {
      fn: 'geocoding.reverse',
      args: [
        { lat: 40.725163, lng: -111.86313 },
        { limit: 1, language: 'en' },
      ],
      response: geocode,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/search/geocode/v6/reverse')
        expect(url.searchParams.get('longitude')).toBe('-111.86313')
        expect(url.searchParams.get('latitude')).toBe('40.725163')
        expect(url.searchParams.get('language')).toBe('en')
        // Mapbox accepts a `limit` larger than 1 only with one `types` value.
        expect(url.searchParams.has('limit')).toBe(false)
      },
      result: (places: Place[]) => expect(places).toHaveLength(1),
    },
    {
      fn: 'places.search',
      args: [
        '34170 Gannon Terrace',
        { limit: 1, language: 'en', proximity: [-121.90662, 37.42827], countries: ['US'] },
      ],
      response: searchboxForward,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/search/searchbox/v1/forward')
        expect(url.searchParams.get('q')).toBe('34170 Gannon Terrace')
        expect(url.searchParams.get('limit')).toBe('1')
        expect(url.searchParams.get('proximity')).toBe('-121.90662,37.42827')
        expect(url.searchParams.get('country')).toBe('US')
        expect(url.searchParams.has('poi_category')).toBe(false)
      },
      result: (places: Place[]) => {
        expect(places[0]).toMatchObject({
          id: '{mapbox_id}',
          name: '34170 Gannon Terrace',
          label: '34170 Gannon Terrace, Fremont, California 94555, United States',
          location: { lat: 37.56153, lng: -122.059627 },
          distance: 20045,
          address: { houseNumber: '34170', street: 'Gannon Terrace', regionCode: 'US-CA' },
        })
      },
    },
    {
      fn: 'places.search',
      name: 'categories and bbox',
      args: ['coffee', { categories: ['cafe', 'coffee'], bbox: [-123, 37, -121, 39] }],
      response: searchboxForward,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.searchParams.get('poi_category')).toBe('cafe,coffee')
        expect(url.searchParams.get('bbox')).toBe('-123,37,-121,39')
      },
      result: (places: Place[]) => expect(places).toHaveLength(1),
    },
    {
      fn: 'places.nearby',
      name: 'one category',
      args: [[-122.41, 39], { categories: ['coffee'], radius: 55660, limit: 1, language: 'en' }],
      response: searchboxCategory,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/search/searchbox/v1/category/coffee')
        expect(url.searchParams.get('proximity')).toBe('-122.41,39')
        expect(url.searchParams.get('limit')).toBe('1')
        expect(url.searchParams.get('language')).toBe('en')
        // Mapbox accepts the radius in degrees.
        expect(Number(url.searchParams.get('radius'))).toBeCloseTo(0.5, 5)
      },
      result: (places: Place[]) => {
        expect(places[0]).toMatchObject({
          name: 'Starbucks',
          label: '15885 Dam Road, Clearlake, California 95422, United States',
          location: { lat: 38.9307594, lng: -122.6180785 },
          distance: 19568,
          categories: ['cafe', 'coffee', 'coffee_shop', 'food', 'food_and_drink'],
          address: { city: 'Clearlake', postcode: '95422', countryCode: 'US' },
        })
      },
    },
    {
      fn: 'places.nearby',
      name: 'no category',
      args: [
        { lat: 34.023653, lng: -118.471383 },
        { limit: 1, language: 'de' },
      ],
      response: searchboxReverse,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/search/searchbox/v1/reverse')
        expect(url.searchParams.get('longitude')).toBe('-118.471383')
        expect(url.searchParams.get('latitude')).toBe('34.023653')
        expect(url.searchParams.get('limit')).toBe('1')
        expect(url.searchParams.get('language')).toBe('de')
      },
      result: (places: Place[]) => {
        expect(places[0]!.name).toBe('1827 21st Street')
        expect(places[0]!.address).toMatchObject({ city: 'Santa Monica', region: 'Kalifornien' })
      },
    },
    {
      fn: 'places.details',
      args: ['dXJuOm1ieHBvaTo0ZTg2ZWFkNS1hOWMwLTQ3OWEtOTA5Mi1kMDVlNDQ3NDdlODk', { language: 'en' }],
      response: searchboxRetrieve,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe(
          '/search/searchbox/v1/retrieve/dXJuOm1ieHBvaTo0ZTg2ZWFkNS1hOWMwLTQ3OWEtOTA5Mi1kMDVlNDQ3NDdlODk',
        )
        expect(url.searchParams.get('language')).toBe('en')
        // Mapbox makes `session_token` mandatory for this endpoint.
        expect(url.searchParams.get('session_token')).toMatch(UUID)
      },
      result: (place: Place) => {
        expect(place).toMatchObject({
          name: 'Michigan Stadium',
          label: '1300 South Main Street, Ann Arbor, Michigan 48104, United States',
          location: { lat: 42.265884912011956, lng: -83.74874231395097 },
          categories: ['sports', 'stadium'],
          address: { houseNumber: '1300', city: 'Ann Arbor', district: 'South Main' },
        })
      },
    },
    {
      fn: 'routing.directions',
      args: [
        [[13.426579, 52.508068], { lat: 52.506902, lng: 13.427292 }],
        { mode: 'bike', alternatives: true, language: 'de' },
      ],
      response: directions,
      request: request => {
        const url = new URL(request.url)
        expect(decodeURIComponent(url.pathname)).toBe(
          '/directions/v5/mapbox/cycling/13.426579,52.508068;13.427292,52.506902',
        )
        expect(url.searchParams.get('geometries')).toBe('geojson')
        expect(url.searchParams.get('steps')).toBe('true')
        expect(url.searchParams.get('overview')).toBe('full')
        expect(url.searchParams.get('alternatives')).toBe('true')
        expect(url.searchParams.get('language')).toBe('de')
      },
      result: (routes: Route[]) => {
        expect(routes).toHaveLength(1)
        expect(routes[0]).toMatchObject({ distance: 830.4, duration: 88.4 })
        expect(routes[0]!.geometry.coordinates[0]).toEqual([-6.80897, 62.00008])
        expect(routes[0]!.legs[0]).toMatchObject({ distance: 580.039, duration: 99.824 })
        expect(routes[0]!.legs[0]!.steps[0]).toEqual({
          instruction: 'Turn left onto Adalbertstraße',
          distance: 236.9,
          duration: 59.1,
          location: { lat: 52.508812, lng: 13.424671 },
          maneuver: 'turn left',
        })
      },
    },
    {
      fn: 'routing.directions',
      name: 'default mode',
      args: [
        [
          [13.426579, 52.508068],
          [13.427292, 52.506902],
        ],
      ],
      response: directions,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname.startsWith('/directions/v5/mapbox/driving/')).toBe(true)
        expect(url.searchParams.has('alternatives')).toBe(false)
      },
      result: (routes: Route[]) => expect(routes).toHaveLength(1),
    },
    {
      fn: 'routing.isochrone',
      args: [
        { lat: 33.99038, lng: -118.22258 },
        { mode: 'walk', minutes: [10, 5] },
      ],
      response: isochrone,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/isochrone/v1/mapbox/walking/-118.22258,33.99038')
        // Mapbox accepts the contours only in increasing order.
        expect(url.searchParams.get('contours_minutes')).toBe('5,10')
        expect(url.searchParams.get('polygons')).toBe('true')
        expect(url.searchParams.has('contours_meters')).toBe(false)
      },
      result: (contours: Isochrone[]) => {
        expect(contours.map(c => c.properties)).toEqual([
          { value: 10, metric: 'time' },
          { value: 5, metric: 'time' },
        ])
        expect(contours[0]!.geometry.type).toBe('Polygon')
      },
    },
    {
      fn: 'routing.isochrone',
      name: 'metres',
      args: [[-118.22258, 33.99038], { meters: [1000] }],
      response: {
        type: 'FeatureCollection',
        features: [{ ...isochrone.features[0], properties: { contour: 1000, metric: 'distance' } }],
      },
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/isochrone/v1/mapbox/driving/-118.22258,33.99038')
        expect(url.searchParams.get('contours_meters')).toBe('1000')
        expect(url.searchParams.has('contours_minutes')).toBe(false)
      },
      result: (contours: Isochrone[]) => {
        expect(contours.map(c => c.properties)).toEqual([{ value: 1000, metric: 'distance' }])
      },
    },
    {
      fn: 'routing.matrix',
      args: [
        [
          [-122.418563, 37.751659],
          [-122.422969, 37.75529],
          [-122.426904, 37.759617],
        ],
        [
          [-122.418563, 37.751659],
          [-122.422969, 37.75529],
          [-122.426904, 37.759617],
        ],
        { mode: 'walk' },
      ],
      response: matrix,
      request: request => {
        const url = new URL(request.url)
        const point = '-122.418563,37.751659;-122.422969,37.75529;-122.426904,37.759617'
        expect(decodeURIComponent(url.pathname)).toBe(
          `/directions-matrix/v1/mapbox/walking/${point};${point}`,
        )
        expect(url.searchParams.get('annotations')).toBe('duration,distance')
        expect(url.searchParams.get('sources')).toBe('0;1;2')
        expect(url.searchParams.get('destinations')).toBe('3;4;5')
      },
      result: (result: Matrix) => {
        expect(result.durations).toEqual([
          [0, 573, 1169.5],
          [573, 0, 597],
          [1169.5, 597, 0],
        ])
        expect(result.distances[0]).toEqual([0, 2871.5, 5672.1])
        expect(result.raw).toBeDefined()
      },
    },
    {
      fn: 'staticMap.url',
      args: [{ center: [-87.0186, 32.4055], zoom: 14, width: 500, height: 300 }],
      result: (url: string) => {
        expect(url).toBe(
          'https://api.mapbox.com/styles/v1/mapbox/streets-v12/static/-87.0186,32.4055,14/500x300?access_token=TEST_KEY',
        )
      },
    },
    {
      fn: 'staticMap.url',
      name: 'scale, style and markers',
      args: [
        {
          center: { lat: 32.4055, lng: -87.0186 },
          zoom: 14,
          width: 500,
          height: 300,
          scale: 2,
          style: 'mapbox/light-v11',
          markers: [[-87.0186, 32.4055], { lat: 32.41, lng: -87.02 }],
        },
      ],
      result: (url: string) => {
        expect(new URL(url).pathname).toBe(
          '/styles/v1/mapbox/light-v11/static/pin-s(-87.0186,32.4055),pin-s(-87.02,32.41)/-87.0186,32.4055,14/500x300@2x',
        )
      },
    },
  ],
})

describe('mapbox: the limits of the provider', () => {
  it('uses a new session token for each places.details request', async () => {
    const { fetch, requests } = recordingFetch(searchboxRetrieve)
    const provider = mapbox({ accessToken: 'TEST_KEY', fetch })
    await provider.places!.details!('a')
    await provider.places!.details!('a')
    const tokens = requests.map(r => new URL(r.url).searchParams.get('session_token'))
    expect(tokens[0]).not.toBe(tokens[1])
  })

  it('rejects more than one category for places.nearby, and makes no request', async () => {
    const { fetch, requests } = recordingFetch(searchboxCategory)
    const provider = mapbox({ accessToken: 'TEST_KEY', fetch })
    await expect(
      provider.places!.nearby!([-122.41, 39], { categories: ['coffee', 'bar'] }),
    ).rejects.toThrow(MeridianError)
    expect(requests).toEqual([])
  })

  it('ignores an empty list of minutes or metres for routing.isochrone', async () => {
    const { fetch, requests } = recordingFetch(isochrone)
    const { routing } = mapbox({ accessToken: 'TEST_KEY', fetch })
    await routing!.isochrone!([0, 0], { minutes: [], meters: [300] })
    await routing!.isochrone!([0, 0], { minutes: [5], meters: [] })
    const contours = requests.map(r => {
      const { searchParams } = new URL(r.url)
      return [searchParams.get('contours_minutes'), searchParams.get('contours_meters')]
    })
    expect(contours).toEqual([
      [null, '300'],
      ['5', null],
    ])
  })

  it('rejects routing.isochrone with no minutes and no metres, and makes no request', async () => {
    const { fetch, requests } = recordingFetch(isochrone)
    const { routing } = mapbox({ accessToken: 'TEST_KEY', fetch })
    for (const options of [undefined, {}, { minutes: [] }, { minutes: [], meters: [] }]) {
      await expect(routing!.isochrone!([0, 0], options)).rejects.toThrow(MeridianError)
    }
    expect(requests).toEqual([])
  })
})

describe('mapbox: the place of a feature', () => {
  const place = async (properties: object) => {
    const feature = {
      geometry: { coordinates: [-111.8, 40.7] },
      properties: { mapbox_id: 'a', name: 'A', ...properties },
    }
    const { fetch } = recordingFetch({ features: [feature] })
    const places = await mapbox({ accessToken: 'TEST_KEY', fetch }).geocoding!.forward!('a')
    return places[0]!
  }

  it('makes a place from a feature with only a name', async () => {
    const plain = await place({})
    expect(plain).toMatchObject({ id: 'a', name: 'A', label: 'A', location: { lat: 40.7 } })
    expect(Object.values(plain.address!).filter(value => value !== undefined)).toEqual([])
    for (const key of ['bbox', 'categories', 'distance']) expect(plain).not.toHaveProperty(key)
  })

  it('makes the label from the name and the place, with no full address', async () => {
    expect((await place({ place_formatted: 'Utah' })).label).toBe('A, Utah')
    expect((await place({ place_formatted: 'Utah', full_address: 'F' })).label).toBe('F')
  })

  it('uses the street and the locality when the feature has no address and no neighborhood', async () => {
    const street = { name: 'Main St' }
    const locality = { name: 'L' }
    const country = { name: 'Canada', country_code: 'ca' }
    expect((await place({ context: { street, locality, country } })).address).toMatchObject({
      street: 'Main St',
      district: 'L',
      countryCode: 'CA',
    })
    const address = { street_name: 'Side St' }
    const neighborhood = { name: 'N' }
    expect(
      (await place({ context: { address, street, neighborhood, locality } })).address,
    ).toMatchObject({ street: 'Side St', district: 'N' })
  })

  it('uses the categories of the place of interest, else the feature type', async () => {
    expect((await place({ feature_type: 'poi', poi_category_ids: ['cafe'] })).categories).toEqual([
      'cafe',
    ])
    expect((await place({ feature_type: 'street' })).categories).toEqual(['street'])
  })

  it('keeps the bbox and a distance of zero', async () => {
    expect(await place({ bbox: [1, 2, 3, 4], distance: 0 })).toMatchObject({
      bbox: [1, 2, 3, 4],
      distance: 0,
    })
  })
})
