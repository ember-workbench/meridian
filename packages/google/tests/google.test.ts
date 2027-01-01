import { describe, expect, it } from 'vitest'
import { conformance, recordingFetch } from '@meridian-ts/conformance'
import { ProviderError, type Matrix, type Place, type Route } from '@meridian-ts/core'
import { google } from '../src/index'
import geocode from './fixtures/geocode.json'
import geocodeEmpty from './fixtures/geocode-empty.json'
import reverse from './fixtures/reverse.json'
import placesSearch from './fixtures/places-search.json'
import placesNearby from './fixtures/places-nearby.json'
import placesDetails from './fixtures/places-details.json'
import placesEmpty from './fixtures/places-empty.json'
import routes from './fixtures/routes.json'
import routesNoLegs from './fixtures/routes-no-legs.json'
import routeMatrix from './fixtures/route-matrix.json'
import elevation from './fixtures/elevation.json'
import timezone from './fixtures/timezone.json'
import geolocate from './fixtures/geolocate.json'

const KEY = 'TEST_KEY'
const param = (request: { url: string }, name: string) =>
  new URL(request.url).searchParams.get(name)
/** The recorded result, with a different country. */
const inCountry = (code: string) => {
  const [result] = geocode.results
  const components = result!.address_components.map(component =>
    component.types.includes('country') ? { ...component, short_name: code } : component,
  )
  return { ...result, address_components: components }
}
const PLACE_FIELDS = 'id,displayName,formattedAddress,location,viewport,types,addressComponents'
const PLACES_FIELDS = PLACE_FIELDS.split(',')
  .map(field => `places.${field}`)
  .join(',')

conformance({
  name: 'google',
  create: options => google({ apiKey: KEY, ...options }),
  key: KEY,
  supports: [
    'geocoding.forward',
    'geocoding.reverse',
    'places.search',
    'places.nearby',
    'places.details',
    'routing.directions',
    'routing.matrix',
    'elevation.at',
    'timezone.at',
    'staticMap.url',
    'ipLocation.locate',
  ],
  cases: [
    {
      fn: 'geocoding.forward',
      args: [
        'Washington',
        { limit: 1, language: 'en', bbox: [-84.72, 36.47, -65.9, 43.39], countries: ['us'] },
      ],
      response: geocode,
      empty: geocodeEmpty,
      request: request => {
        expect(request.url.startsWith('https://maps.googleapis.com/maps/api/geocode/json?')).toBe(
          true,
        )
        expect(param(request, 'address')).toBe('Washington')
        expect(param(request, 'language')).toBe('en')
        expect(param(request, 'bounds')).toBe('36.47,-84.72|43.39,-65.9')
        expect(param(request, 'components')).toBe('country:US')
        expect(param(request, 'key')).toBe(KEY)
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(1)
        expect(places[0]).toMatchObject({
          id: 'ChIJ-bDD5__lhVQRuvNfbGh4QpQ',
          name: 'Washington',
          label: 'Washington, USA',
          location: { lat: 47.7510741, lng: -120.7401385 },
          bbox: [-124.8489739, 45.543541, -116.91558, 49.0024442],
          categories: ['administrative_area_level_1', 'political'],
          address: {
            region: 'Washington',
            regionCode: 'WA',
            country: 'United States',
            countryCode: 'US',
          },
        })
      },
    },
    {
      fn: 'geocoding.forward',
      name: 'two countries',
      args: ['Washington', { countries: ['CA', 'us'] }],
      response: { ...geocode, results: [inCountry('GB'), ...geocode.results, inCountry('CA')] },
      // Google applies repeated country filters as AND, so the adapter filters the results.
      request: request => expect(param(request, 'components')).toBeNull(),
      result: (places: Place[]) =>
        expect(places.map(place => place.address?.countryCode)).toEqual(['US', 'CA']),
    },
    {
      fn: 'geocoding.reverse',
      args: [
        { lat: 40.714224, lng: -73.961452 },
        { limit: 1, language: 'en' },
      ],
      response: reverse,
      empty: geocodeEmpty,
      request: request => {
        expect(request.url.startsWith('https://maps.googleapis.com/maps/api/geocode/json?')).toBe(
          true,
        )
        expect(param(request, 'latlng')).toBe('40.714224,-73.961452')
        expect(param(request, 'language')).toBe('en')
      },
      result: (places: Place[]) => {
        expect(places[0]).toMatchObject({
          id: 'ChIJd8BlQ2BZwokRAFUEcm_qrcA',
          name: '277 Bedford Avenue',
          label: '277 Bedford Avenue, Brooklyn, NY 11211, USA',
          location: { lat: 40.714232, lng: -73.9612889 },
          bbox: [-73.96263788029151, 40.7128830197085, -73.9599399197085, 40.7155809802915],
          address: {
            houseNumber: '277',
            street: 'Bedford Avenue',
            district: 'Williamsburg',
            city: 'Brooklyn',
            county: 'Kings',
            region: 'New York',
            regionCode: 'NY',
            postcode: '11211',
            country: 'United States',
            countryCode: 'US',
          },
        })
      },
    },
    {
      fn: 'places.search',
      args: [
        'Spicy Vegetarian Food in Sydney, Australia',
        {
          limit: 2,
          language: 'en',
          proximity: [151.2, -33.87],
          categories: ['restaurant'],
          countries: ['AU'],
        },
      ],
      response: placesSearch,
      empty: placesEmpty,
      request: request => {
        expect(request.method).toBe('POST')
        expect(request.url.startsWith('https://places.googleapis.com/v1/places:searchText?')).toBe(
          true,
        )
        expect(param(request, 'fields')).toBe(PLACES_FIELDS)
        expect(param(request, 'key')).toBeNull()
        expect(request.headers['x-goog-api-key']).toBe(KEY)
        expect(request.body).toEqual({
          textQuery: 'Spicy Vegetarian Food in Sydney, Australia',
          pageSize: 2,
          languageCode: 'en',
          includedType: 'restaurant',
          locationBias: {
            circle: { center: { latitude: -33.87, longitude: 151.2 }, radius: 50000 },
          },
        })
      },
      result: (places: Place[]) => {
        // The second place of the fixture has no address components, so the country filter
        // removes it.
        expect(places).toHaveLength(1)
        expect(places[0]).toMatchObject({
          id: 'ChIJS8Y8Fj2uEmsRGAFKBuB7qPk',
          name: "Mother Chu's Vegetarian Kitchen",
          label: '367 Pitt St, Sydney NSW 2000, Australia',
          location: { lat: -33.8771, lng: 151.2076 },
          bbox: [151.2062, -33.8785, 151.2089, -33.8758],
          address: {
            houseNumber: '367',
            street: 'Pitt Street',
            city: 'Sydney',
            regionCode: 'NSW',
            postcode: '2000',
            countryCode: 'AU',
          },
        })
        expect(places[0]!.categories).toContain('vegetarian_restaurant')
      },
    },
    {
      fn: 'places.search',
      name: 'bbox',
      args: ['vegetarian food', { bbox: [-74.259087, 40.477398, -73.70018, 40.91618] }],
      response: placesSearch,
      request: request => {
        expect(request.body).toEqual({
          textQuery: 'vegetarian food',
          locationRestriction: {
            rectangle: {
              low: { latitude: 40.477398, longitude: -74.259087 },
              high: { latitude: 40.91618, longitude: -73.70018 },
            },
          },
        })
      },
      result: (places: Place[]) => expect(places).toHaveLength(2),
    },
    {
      fn: 'places.nearby',
      args: [[-122.3965, 37.7937], { radius: 500, categories: ['restaurant'], limit: 10 }],
      response: placesNearby,
      empty: placesEmpty,
      request: request => {
        expect(request.method).toBe('POST')
        expect(
          request.url.startsWith('https://places.googleapis.com/v1/places:searchNearby?'),
        ).toBe(true)
        expect(param(request, 'fields')).toBe(PLACES_FIELDS)
        expect(request.body).toEqual({
          includedTypes: ['restaurant'],
          maxResultCount: 10,
          locationRestriction: {
            circle: { center: { latitude: 37.7937, longitude: -122.3965 }, radius: 500 },
          },
        })
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(2)
        expect(places[1]).toMatchObject({
          name: 'Kokkari Estiatorio',
          label: '200 Jackson St, San Francisco, CA 94111, USA',
          location: { lat: 37.7969, lng: -122.3997 },
        })
      },
    },
    {
      fn: 'places.details',
      args: ['ChIJj61dQgK6j4AR4GeTYWZsKWw', { language: 'en' }],
      response: placesDetails,
      request: request => {
        const url = new URL(request.url)
        expect(request.method).toBe('GET')
        expect(url.origin + url.pathname).toBe(
          'https://places.googleapis.com/v1/places/ChIJj61dQgK6j4AR4GeTYWZsKWw',
        )
        expect(url.searchParams.get('fields')).toBe(PLACE_FIELDS)
        expect(url.searchParams.get('languageCode')).toBe('en')
        expect(request.headers['x-goog-api-key']).toBe(KEY)
      },
      result: (place: Place) => {
        expect(place).toMatchObject({
          id: 'ChIJj61dQgK6j4AR4GeTYWZsKWw',
          name: 'Googleplex',
          label: '1600 Amphitheatre Pkwy, Mountain View, CA 94043, USA',
          location: { lat: 37.4220541, lng: -122.0853242 },
        })
      },
    },
    {
      fn: 'routing.directions',
      args: [
        [[-122.0827784, 37.419734], { lat: 37.4185, lng: -122.081 }, [-122.079595, 37.41767]],
        { mode: 'walk', alternatives: true, language: 'en-US' },
      ],
      response: routes,
      request: request => {
        expect(request.method).toBe('POST')
        expect(
          request.url.startsWith('https://routes.googleapis.com/directions/v2:computeRoutes?'),
        ).toBe(true)
        expect(param(request, 'fields')).toContain('routes.polyline.encodedPolyline')
        expect(param(request, 'fields')).toContain('routes.legs.steps.navigationInstruction')
        expect(request.headers['x-goog-api-key']).toBe(KEY)
        expect(request.body).toEqual({
          origin: { location: { latLng: { latitude: 37.419734, longitude: -122.0827784 } } },
          destination: { location: { latLng: { latitude: 37.41767, longitude: -122.079595 } } },
          intermediates: [{ location: { latLng: { latitude: 37.4185, longitude: -122.081 } } }],
          travelMode: 'WALK',
          computeAlternativeRoutes: true,
          languageCode: 'en-US',
        })
      },
      result: (found: Route[]) => {
        expect(found).toHaveLength(1)
        const route = found[0]!
        expect(route.distance).toBe(772)
        expect(route.duration).toBe(165)
        // `ipkcFfichV…` with precision 5.
        expect(route.geometry.coordinates[0]).toEqual([-122.08292, 37.41973])
        expect(route.geometry.coordinates).toHaveLength(6)
        expect(route.legs).toEqual([
          {
            distance: 772,
            duration: 165,
            steps: [
              {
                instruction: 'Head south',
                distance: 450,
                duration: 90,
                maneuver: 'DEPART',
                location: { lat: 37.419734, lng: -122.0827784 },
              },
              {
                instruction: 'Turn left',
                distance: 322,
                duration: 75,
                maneuver: 'TURN_LEFT',
                location: { lat: 37.41767, lng: -122.08281 },
              },
            ],
          },
        ])
      },
    },
    {
      fn: 'routing.directions',
      name: 'the documentation example, which has no legs',
      args: [
        [
          [-122.0827784, 37.419734],
          [-122.079595, 37.41767],
        ],
      ],
      response: routesNoLegs,
      request: request => {
        const body = request.body as Record<string, unknown>
        expect(body.travelMode).toBe('DRIVE')
        expect(body).not.toHaveProperty('intermediates')
        expect(body).not.toHaveProperty('computeAlternativeRoutes')
      },
      result: (found: Route[]) => {
        expect(found[0]!.legs).toEqual([{ distance: 772, duration: 165, steps: [] }])
      },
    },
    {
      fn: 'routing.matrix',
      args: [
        [
          [-122.081356, 37.420761],
          [-122.097371, 37.403184],
        ],
        [
          [-122.086894, 37.420999],
          [-122.044651, 37.383047],
        ],
        { mode: 'bike' },
      ],
      response: routeMatrix,
      request: request => {
        expect(request.method).toBe('POST')
        expect(
          request.url.startsWith(
            'https://routes.googleapis.com/distanceMatrix/v2:computeRouteMatrix?',
          ),
        ).toBe(true)
        expect(param(request, 'fields')).toBe(
          'originIndex,destinationIndex,duration,distanceMeters,condition',
        )
        expect(request.body).toEqual({
          origins: [
            { waypoint: { location: { latLng: { latitude: 37.420761, longitude: -122.081356 } } } },
            { waypoint: { location: { latLng: { latitude: 37.403184, longitude: -122.097371 } } } },
          ],
          destinations: [
            { waypoint: { location: { latLng: { latitude: 37.420999, longitude: -122.086894 } } } },
            { waypoint: { location: { latLng: { latitude: 37.383047, longitude: -122.044651 } } } },
          ],
          travelMode: 'BICYCLE',
        })
      },
      result: (result: Matrix) => {
        expect(result.distances).toEqual([
          [822, 7259],
          [2919, 5598],
        ])
        expect(result.durations).toEqual([
          [160, 712],
          [361, 402],
        ])
      },
    },
    {
      fn: 'routing.matrix',
      name: 'no route',
      args: [[[-122.081356, 37.420761]], [[-122.086894, 37.420999]]],
      response: [{ originIndex: 0, destinationIndex: 0, condition: 'ROUTE_NOT_FOUND' }],
      result: (result: Matrix) => {
        expect(result.durations).toEqual([[null]])
        expect(result.distances).toEqual([[null]])
      },
    },
    {
      fn: 'elevation.at',
      args: [[[-104.9847034, 39.7391536], { lat: 36.455556, lng: -116.866667 }]],
      response: elevation,
      request: request => {
        expect(request.url.startsWith('https://maps.googleapis.com/maps/api/elevation/json?')).toBe(
          true,
        )
        expect(param(request, 'locations')).toBe('39.7391536,-104.9847034|36.455556,-116.866667')
      },
      result: (metres: number[]) => expect(metres).toEqual([1608.637939453125, -52.79492568969727]),
    },
    {
      fn: 'timezone.at',
      args: [[-119.682251, 39.603481]],
      response: timezone,
      request: request => {
        expect(request.url.startsWith('https://maps.googleapis.com/maps/api/timezone/json?')).toBe(
          true,
        )
        expect(param(request, 'location')).toBe('39.603481,-119.682251')
        // The API needs a time. The adapter sends the current time, in seconds.
        const timestamp = Number(param(request, 'timestamp'))
        expect(Number.isInteger(timestamp)).toBe(true)
        expect(Math.abs(timestamp - Date.now() / 1000)).toBeLessThan(60)
      },
      result: (zone: string) => expect(zone).toBe('America/Los_Angeles'),
    },
    {
      fn: 'staticMap.url',
      args: [
        {
          center: [-73.998672, 40.714728],
          zoom: 12,
          width: 400,
          height: 300,
          scale: 2,
          style: 'terrain',
          markers: [[-73.998672, 40.714728], { lat: 40.72, lng: -74 }],
        },
      ],
      result: (url: string) => {
        const parsed = new URL(url)
        expect(parsed.origin + parsed.pathname).toBe(
          'https://maps.googleapis.com/maps/api/staticmap',
        )
        expect(parsed.searchParams.get('center')).toBe('40.714728,-73.998672')
        expect(parsed.searchParams.get('zoom')).toBe('12')
        expect(parsed.searchParams.get('size')).toBe('400x300')
        expect(parsed.searchParams.get('scale')).toBe('2')
        expect(parsed.searchParams.get('maptype')).toBe('terrain')
        expect(parsed.searchParams.get('markers')).toBe('40.714728,-73.998672|40.72,-74')
        expect(parsed.searchParams.get('key')).toBe(KEY)
      },
    },
    {
      fn: 'ipLocation.locate',
      args: [],
      response: geolocate,
      request: request => {
        expect(request.method).toBe('POST')
        expect(request.url.startsWith('https://www.googleapis.com/geolocation/v1/geolocate?')).toBe(
          true,
        )
        expect(param(request, 'key')).toBe(KEY)
        expect(request.body).toEqual({ considerIp: true })
      },
      result: (place: Place) => {
        // The API gives a position and an accuracy only: the label is the coordinates.
        expect(place).toEqual({
          id: 'ip:37.7801129,-122.4168229',
          name: '37.7801129, -122.4168229',
          label: '37.7801129, -122.4168229',
          location: { lat: 37.7801129, lng: -122.4168229 },
          raw: geolocate,
        })
      },
    },
  ],
})

describe('google: a status that is not OK in an HTTP 200 response', () => {
  it('rejects with ProviderError', async () => {
    const body = { results: [], status: 'REQUEST_DENIED', error_message: 'The key is invalid.' }
    const provider = google({ apiKey: KEY, fetch: recordingFetch(body).fetch })
    const error = await provider.geocoding!.forward!('x').catch((e: unknown) => e)
    expect(error).toBeInstanceOf(ProviderError)
    expect((error as ProviderError).body).toEqual(body)
    expect((error as ProviderError).message).toContain('REQUEST_DENIED')
    await expect(provider.elevation!.at!([[0, 0]])).rejects.toBeInstanceOf(ProviderError)
    await expect(provider.timezone!.at!([0, 0])).rejects.toBeInstanceOf(ProviderError)
  })
})

describe('google: the paths with a proxy baseUrl', () => {
  it('keeps a different path for each service', async () => {
    const base = 'https://proxy.test/geo'
    const paths: string[] = []
    const call = async (body: unknown, run: (provider: ReturnType<typeof google>) => unknown) => {
      const { fetch, requests } = recordingFetch(body)
      await run(google({ apiKey: KEY, baseUrl: base, fetch }))
      paths.push(new URL(requests[0]!.url).pathname)
    }
    await call(geocode, p => p.geocoding!.forward!('x'))
    await call(placesSearch, p => p.places!.search!('x'))
    await call(placesNearby, p => p.places!.nearby!([0, 0]))
    await call(placesDetails, p => p.places!.details!('abc'))
    await call(routes, p =>
      p.routing!.directions!([
        [0, 0],
        [1, 1],
      ]),
    )
    await call(routeMatrix, p => p.routing!.matrix!([[0, 0]], [[1, 1]]))
    await call(elevation, p =>
      p.elevation!.at!([
        [0, 0],
        [1, 1],
      ]),
    )
    await call(timezone, p => p.timezone!.at!([0, 0]))
    await call(geolocate, p => p.ipLocation!.locate!())
    expect(paths).toEqual([
      '/geo/maps/api/geocode/json',
      '/geo/v1/places:searchText',
      '/geo/v1/places:searchNearby',
      '/geo/v1/places/abc',
      '/geo/directions/v2:computeRoutes',
      '/geo/distanceMatrix/v2:computeRouteMatrix',
      '/geo/maps/api/elevation/json',
      '/geo/maps/api/timezone/json',
      '/geo/geolocation/v1/geolocate',
    ])
  })
})

describe('google: the limits of the provider', () => {
  const create = (body: unknown) => google({ apiKey: KEY, fetch: recordingFetch(body).fetch })

  it('does not filter by an empty list of countries', async () => {
    const forward = create(geocode).geocoding!.forward!
    expect(await forward('x', { countries: [] })).toEqual(await forward('x'))
    const search = create(placesSearch).places!.search!
    expect(await search('x', { countries: [] })).toEqual(await search('x'))
  })

  it('makes a route from the parts that the response has', async () => {
    const polyline = { encodedPolyline: '' }
    const steps = [
      {},
      { navigationInstruction: {}, startLocation: { latLng: { latitude: 1, longitude: 2 } } },
    ]
    const provider = create({
      routes: [
        { polyline, legs: [{}, { steps }] },
        { polyline, legs: [], distanceMeters: 5, duration: '3s' },
      ],
    })
    const [first, second] = await provider.routing!.directions!([
      [0, 0],
      [1, 1],
    ])
    const step = { instruction: '', distance: 0, duration: 0 }
    expect(first).toMatchObject({ distance: 0, duration: 0 })
    expect(first!.legs).toStrictEqual([
      { distance: 0, duration: 0, steps: [] },
      { distance: 0, duration: 0, steps: [step, { ...step, location: { lat: 1, lng: 2 } }] },
    ])
    expect(second!.legs).toEqual([{ distance: 5, duration: 3, steps: [] }])
  })

  it('makes a matrix from elements with no zero values, and ignores an unknown index', async () => {
    const condition = 'ROUTE_EXISTS'
    const provider = create([
      { condition, destinationIndex: 1, duration: '4s', distanceMeters: 40 },
      { condition },
      { condition, originIndex: 7, duration: '9s' },
      { condition, destinationIndex: 2, duration: '9s' },
    ])
    const matrix = await provider.routing!.matrix!(
      [
        [0, 0],
        [0, 1],
      ],
      [
        [1, 1],
        [2, 2],
      ],
    )
    expect(matrix.durations).toEqual([
      [0, 4],
      [null, null],
    ])
    expect(matrix.distances).toEqual([
      [0, 40],
      [null, null],
    ])
  })

  it('gives a matrix of null for an empty body', async () => {
    const matrix = await create('null').routing!.matrix!([[0, 0]], [[1, 1]])
    expect(matrix).toEqual({ durations: [[null]], distances: [[null]], raw: null })
  })
})
