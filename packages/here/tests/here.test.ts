import { describe, expect, it } from 'vitest'
import { conformance, recordingFetch } from '@meridian-ts/conformance'
import {
  MeridianError,
  type Isochrone,
  type Matrix,
  type Place,
  type Route,
} from '@meridian-ts/core'
import { here } from '../src/index'
import geocode from './fixtures/geocode.json'
import revgeocode from './fixtures/revgeocode.json'
import autosuggest from './fixtures/autosuggest.json'
import discover from './fixtures/discover.json'
import browse from './fixtures/browse.json'
import lookup from './fixtures/lookup.json'
import routes from './fixtures/routes.json'
import isolines from './fixtures/isolines.json'
import isolinesTime from './fixtures/isolines-time.json'
import matrix from './fixtures/matrix.json'
import matrixTimes from './fixtures/matrix-times.json'
import empty from './fixtures/empty.json'

const KEY = 'TEST_KEY'
const param = (request: { url: string }, name: string) =>
  new URL(request.url).searchParams.get(name)

conformance({
  name: 'here',
  create: options => here({ apiKey: KEY, ...options }),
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
        '240 Washington St., Boston',
        { limit: 2, language: 'en', proximity: [-71.06, 42.36], countries: ['us', 'CA'] },
      ],
      response: geocode,
      empty,
      request: request => {
        expect(request.url.startsWith('https://geocode.search.hereapi.com/v1/geocode?')).toBe(true)
        expect(param(request, 'q')).toBe('240 Washington St., Boston')
        expect(param(request, 'limit')).toBe('2')
        expect(param(request, 'lang')).toBe('en')
        expect(param(request, 'at')).toBe('42.36,-71.06')
        expect(param(request, 'in')).toBe('countryCode:USA,CAN')
        expect(param(request, 'apiKey')).toBe(KEY)
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(2)
        expect(places[0]).toMatchObject({
          id: 'here:af:streetsection:YCY1nQWrJ5eBrHv075VVOD:CggIBCDns4LfAhABGgMyNDAoZA',
          name: '240 Washington St, Boston, MA 02108-4603, United States',
          label: '240 Washington St, Boston, MA 02108-4603, United States',
          location: { lat: 42.35814, lng: -71.05765 },
          bbox: [-71.05887, 42.35724, -71.05643, 42.35904],
          address: {
            houseNumber: '240',
            street: 'Washington St',
            district: 'Downtown Boston',
            city: 'Boston',
            county: 'Suffolk',
            region: 'Massachusetts',
            regionCode: 'MA',
            postcode: '02108-4603',
            country: 'United States',
            countryCode: 'US',
          },
        })
      },
    },
    {
      fn: 'geocoding.forward',
      name: 'bbox',
      args: ['240 Washington St., Boston', { bbox: [-71.1, 42.3, -71, 42.4] }],
      response: geocode,
      request: request => expect(param(request, 'in')).toBeNull(),
      // HERE has no bounds filter for `/geocode`, so the adapter filters the results.
      result: (places: Place[]) => {
        expect(places.map(place => place.address?.district)).toEqual(['Downtown Boston'])
      },
    },
    {
      fn: 'geocoding.reverse',
      args: [
        { lat: 50.1158056, lng: 8.6786751 },
        { limit: 3, language: 'en-US' },
      ],
      response: revgeocode,
      empty,
      request: request => {
        expect(request.url.startsWith('https://revgeocode.search.hereapi.com/v1/revgeocode?')).toBe(
          true,
        )
        expect(param(request, 'at')).toBe('50.1158056,8.6786751')
        expect(param(request, 'limit')).toBe('3')
        expect(param(request, 'lang')).toBe('en-US')
      },
      result: (places: Place[]) => {
        expect(places[0]).toMatchObject({
          name: 'Schillerstraße 15, 60313 Frankfurt am Main, Deutschland',
          location: { lat: 50.11581, lng: 8.67859 },
          distance: 4,
          address: { street: 'Schillerstraße', postcode: '60313', countryCode: 'DE' },
        })
      },
    },
    {
      fn: 'geocoding.autocomplete',
      args: ['berlin bran', { proximity: [13.3985138, 52.5199813], language: 'en', limit: 5 }],
      response: autosuggest,
      empty,
      request: request => {
        expect(
          request.url.startsWith('https://autosuggest.search.hereapi.com/v1/autosuggest?'),
        ).toBe(true)
        expect(param(request, 'q')).toBe('berlin bran')
        expect(param(request, 'at')).toBe('52.5199813,13.3985138')
        expect(param(request, 'lang')).toBe('en')
        expect(param(request, 'limit')).toBe('5')
      },
      result: (places: Place[]) => {
        // The fixture has 3 places and 1 query suggestion. A query suggestion has no position.
        expect(places).toHaveLength(3)
        expect(places[0]).toMatchObject({
          id: 'here:pds:place:276u33db-8ee2e0de906e459cbade0593986debe9',
          name: 'Brandenburg Gate',
          label: 'Brandenburg Gate, Pariser Platz 1, 10117 Berlin, Germany',
          location: { lat: 52.51628, lng: 13.37771 },
          distance: 1466,
          categories: ['300-3000-0025', '700-7460-0115'],
        })
      },
    },
    {
      fn: 'geocoding.autocomplete',
      name: 'bbox',
      args: [
        'berlin bran',
        { bbox: [13.08836, 52.33812, 13.761, 52.6755], proximity: [13.4, 52.5] },
      ],
      response: autosuggest,
      request: request => {
        // HERE permits only one of `at` and `in=bbox`.
        expect(param(request, 'in')).toBe('bbox:13.08836,52.33812,13.761,52.6755')
        expect(param(request, 'at')).toBeNull()
      },
      result: (places: Place[]) => expect(places).toHaveLength(3),
    },
    {
      fn: 'places.search',
      args: ['Statue of liberty', { limit: 2, proximity: { lat: 40.7307999, lng: -73.9973085 } }],
      response: discover,
      empty,
      request: request => {
        expect(request.url.startsWith('https://discover.search.hereapi.com/v1/discover?')).toBe(
          true,
        )
        expect(param(request, 'q')).toBe('Statue of liberty')
        expect(param(request, 'at')).toBe('40.7307999,-73.9973085')
        expect(param(request, 'limit')).toBe('2')
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(2)
        expect(places[0]).toMatchObject({
          name: 'Statue of Liberty-New York Access',
          location: { lat: 40.70267, lng: -74.01424 },
          distance: 3438,
          categories: ['300-3000-0025', '300-3000-0023', '300-3100-0000'],
          address: { city: 'New York', regionCode: 'NY', countryCode: 'US' },
        })
      },
    },
    {
      fn: 'places.search',
      name: 'categories and countries',
      args: [
        'Statue of liberty',
        { proximity: [-73.9973085, 40.7307999], categories: ['300-3000-0000'], countries: ['US'] },
      ],
      response: discover,
      request: request => expect(param(request, 'in')).toBe('countryCode:USA'),
      // HERE has no category filter for `/discover`, so the adapter filters the results.
      result: (places: Place[]) =>
        expect(places.map(place => place.name)).toEqual(['Statue of Liberty']),
    },
    {
      fn: 'places.nearby',
      args: [
        [3.57119, 47.80049],
        { limit: 2, radius: 2000, categories: ['700-7600-0000', '700-7600-0116'], language: 'fr' },
      ],
      response: browse,
      empty,
      request: request => {
        expect(request.url.startsWith('https://browse.search.hereapi.com/v1/browse?')).toBe(true)
        expect(param(request, 'at')).toBe('47.80049,3.57119')
        expect(param(request, 'in')).toBe('circle:47.80049,3.57119;r=2000')
        expect(param(request, 'categories')).toBe('700-7600-0000,700-7600-0116')
        expect(param(request, 'limit')).toBe('2')
        expect(param(request, 'lang')).toBe('fr')
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(2)
        expect(places[1]).toMatchObject({
          id: 'here:pds:place:250u06xc-f9bea569497c4bac907f478cd4d9cb0d',
          name: 'Total',
          distance: 926,
          categories: ['700-7600-0116', '700-7850-0000'],
        })
      },
    },
    {
      fn: 'places.details',
      args: ['here:pds:place:276u0vhj-b0bace6448ae4b0fbc1d5e323998a7d2', { language: 'de' }],
      response: lookup,
      request: request => {
        expect(request.url.startsWith('https://lookup.search.hereapi.com/v1/lookup?')).toBe(true)
        expect(param(request, 'id')).toBe(
          'here:pds:place:276u0vhj-b0bace6448ae4b0fbc1d5e323998a7d2',
        )
        expect(param(request, 'lang')).toBe('de')
      },
      result: (place: Place) => {
        expect(place).toMatchObject({
          id: 'here:pds:place:276u0vhj-b0bace6448ae4b0fbc1d5e323998a7d2',
          name: 'Flughafen Frankfurt-Hahn',
          label: 'Flughafen Frankfurt-Hahn, 55483 Lautzenhausen, Deutschland',
          location: { lat: 49.94802, lng: 7.27153 },
          categories: ['400-4000-4581'],
          address: {
            city: 'Lautzenhausen',
            county: 'Rhein-Hunsrück-Kreis',
            region: 'Rheinland-Pfalz',
            regionCode: 'RP',
            countryCode: 'DE',
          },
        })
      },
    },
    {
      fn: 'routing.directions',
      args: [
        [
          [13.3847, 52.5308],
          { lat: 52.5285, lng: 13.3766 },
          { lat: 52.527, lng: 13.372 },
          [13.3686, 52.5264],
        ],
        { mode: 'bike', alternatives: true, language: 'de' },
      ],
      response: routes,
      request: request => {
        const url = new URL(request.url)
        expect(request.url.startsWith('https://router.hereapi.com/v8/routes?')).toBe(true)
        expect(url.searchParams.get('origin')).toBe('52.5308,13.3847')
        expect(url.searchParams.get('destination')).toBe('52.5264,13.3686')
        expect(url.searchParams.getAll('via')).toEqual(['52.5285,13.3766', '52.527,13.372'])
        expect(url.searchParams.get('transportMode')).toBe('bicycle')
        expect(url.searchParams.get('return')).toBe('polyline,summary,actions,instructions')
        expect(url.searchParams.get('alternatives')).toBe('3')
        expect(url.searchParams.get('lang')).toBe('de')
        expect(url.searchParams.getAll('apiKey')).toEqual([KEY])
      },
      result: (found: Route[]) => {
        expect(found).toHaveLength(1)
        const route = found[0]!
        expect(route.distance).toBe(1200)
        expect(route.duration).toBe(126)
        // The departure and the arrival of the fixture, to 5 decimal places.
        expect(route.geometry.coordinates[0]![0]).toBeCloseTo(13.38464, 4)
        expect(route.geometry.coordinates[0]![1]).toBeCloseTo(52.531, 4)
        expect(route.geometry.coordinates.at(-1)![0]).toBeCloseTo(13.36865, 4)
        expect(route.geometry.coordinates.at(-1)![1]).toBeCloseTo(52.52639, 4)
        expect(route.legs).toHaveLength(1)
        expect(route.legs[0]).toMatchObject({ distance: 1200, duration: 126 })
        expect(route.legs[0]!.steps).toHaveLength(2)
        expect(route.legs[0]!.steps[0]).toMatchObject({
          instruction: 'Head toward Chausseestraße on Invalidenstraße. Go for 1.2 km.',
          duration: 126,
          maneuver: 'depart',
        })
        expect(route.legs[0]!.steps[0]!.location!.lat).toBeCloseTo(52.531, 4)
        expect(route.legs[0]!.steps[1]!.maneuver).toBe('arrive')
        // The documentation example has offset 78 for a polyline of 78 points: no location.
        expect(route.legs[0]!.steps[1]!.location).toBeUndefined()
      },
    },
    {
      fn: 'routing.directions',
      name: 'defaults',
      args: [
        [
          [13.3847, 52.5308],
          [13.3686, 52.5264],
        ],
      ],
      response: routes,
      request: request => {
        const url = new URL(request.url)
        expect(url.searchParams.get('transportMode')).toBe('car')
        expect(url.searchParams.has('via')).toBe(false)
        expect(url.searchParams.has('alternatives')).toBe(false)
      },
      result: (found: Route[]) => expect(found).toHaveLength(1),
    },
    {
      fn: 'routing.isochrone',
      args: [[13.37749, 52.51578], { meters: [1000, 2000] }],
      response: isolines,
      request: request => {
        expect(request.url.startsWith('https://isoline.router.hereapi.com/v8/isolines?')).toBe(true)
        expect(param(request, 'origin')).toBe('52.51578,13.37749')
        expect(param(request, 'transportMode')).toBe('car')
        expect(param(request, 'range[type]')).toBe('distance')
        expect(param(request, 'range[values]')).toBe('1000,2000')
      },
      result: (features: Isochrone[]) => {
        expect(features.map(feature => feature.properties)).toEqual([
          { value: 1000, metric: 'distance' },
          { value: 2000, metric: 'distance' },
        ])
        const { geometry } = features[0]!
        expect(geometry.type).toBe('Polygon')
        const ring = geometry.coordinates[0] as number[][]
        expect(ring.length).toBeGreaterThan(10)
        expect(ring[0]).toEqual(ring.at(-1))
        // Each point is `[lng, lat]`, and is less than 1500 m from the center in Berlin.
        for (const [lng, lat] of ring) {
          expect(Math.abs(lng! - 13.37749)).toBeLessThan(0.022)
          expect(Math.abs(lat! - 52.51578)).toBeLessThan(0.0135)
        }
      },
    },
    {
      fn: 'routing.isochrone',
      name: 'time',
      args: [
        { lat: 52.51578, lng: 13.37749 },
        { minutes: [10], mode: 'walk' },
      ],
      response: isolinesTime,
      request: request => {
        expect(param(request, 'transportMode')).toBe('pedestrian')
        expect(param(request, 'range[type]')).toBe('time')
        expect(param(request, 'range[values]')).toBe('600')
      },
      result: (features: Isochrone[]) => {
        expect(features.map(feature => feature.properties)).toEqual([{ value: 10, metric: 'time' }])
      },
    },
    {
      fn: 'routing.matrix',
      args: [
        [
          [-122.42, 37.76],
          [-74.09, 40.63],
          [-97.74, 30.26],
        ],
        [
          [-122.42, 37.76],
          [-74.09, 40.63],
          [-97.74, 30.26],
        ],
        { mode: 'drive' },
      ],
      response: matrix,
      request: request => {
        expect(request.method).toBe('POST')
        expect(request.url.startsWith('https://matrix.router.hereapi.com/v8/matrix?')).toBe(true)
        expect(param(request, 'async')).toBe('false')
        expect(request.body).toEqual({
          origins: [
            { lat: 37.76, lng: -122.42 },
            { lat: 40.63, lng: -74.09 },
            { lat: 30.26, lng: -97.74 },
          ],
          destinations: [
            { lat: 37.76, lng: -122.42 },
            { lat: 40.63, lng: -74.09 },
            { lat: 30.26, lng: -97.74 },
          ],
          regionDefinition: { type: 'world' },
          matrixAttributes: ['travelTimes', 'distances'],
          transportMode: 'car',
        })
      },
      result: (result: Matrix) => {
        expect(result.distances).toEqual([
          [0, 4708189, 2835632],
          [4702095, 0, 2829359],
          [2837455, 2835478, 0],
        ])
        // The documentation example asks for distances only.
        expect(result.durations).toEqual([
          [null, null, null],
          [null, null, null],
          [null, null, null],
        ])
      },
    },
    {
      fn: 'routing.matrix',
      name: 'travel times and an error code',
      args: [
        [
          [13.3849, 52.5309],
          [13.373, 52.5202],
        ],
        [
          [13.4133, 52.522],
          [13.3777, 52.5163],
        ],
        { mode: 'walk' },
      ],
      response: matrixTimes,
      request: request => {
        expect((request.body as { transportMode: string }).transportMode).toBe('pedestrian')
      },
      result: (result: Matrix) => {
        expect(result.durations).toEqual([
          [0, 362],
          [null, 341],
        ])
        expect(result.distances).toEqual([
          [0, 2835],
          [null, 2829],
        ])
      },
    },
    {
      fn: 'staticMap.url',
      args: [
        {
          center: [13.38662, 52.53086],
          zoom: 12,
          width: 800,
          height: 400,
          scale: 2,
          style: 'explore.night',
          markers: [[13.38662, 52.53086], { lat: 52.52, lng: 13.4 }],
        },
      ],
      result: (url: string) => {
        const parsed = new URL(url)
        expect(parsed.origin).toBe('https://image.maps.hereapi.com')
        expect(parsed.pathname).toBe('/mia/v3/base/mc/center:52.53086,13.38662;zoom=12/800x400/png')
        expect(parsed.searchParams.get('scale')).toBe('2')
        expect(parsed.searchParams.get('style')).toBe('explore.night')
        expect(parsed.searchParams.get('overlay')).toBe('point:52.53086,13.38662|52.52,13.4')
        expect(parsed.searchParams.get('apiKey')).toBe(KEY)
      },
    },
  ],
})

describe('here: the paths with a proxy baseUrl', () => {
  it('keeps a different path for each service', async () => {
    const { fetch, requests } = recordingFetch(routes)
    const provider = here({ apiKey: KEY, baseUrl: 'https://proxy.test/geo', fetch })
    await provider.routing!.directions!([
      [13.3847, 52.5308],
      [13.37, 52.528],
      [13.3686, 52.5264],
    ])
    expect(requests[0]!.url.startsWith('https://proxy.test/geo/v8/routes?')).toBe(true)
    expect(new URL(requests[0]!.url).searchParams.getAll('via')).toEqual(['52.528,13.37'])
    expect(provider.staticMap!.url!({ center: [0, 0], zoom: 1, width: 10, height: 10 })).toBe(
      'https://proxy.test/geo/mia/v3/base/mc/center:0,0;zoom=1/10x10/png',
    )
  })
})

describe('here: the search center', () => {
  it('throws when autocomplete or search has no proximity and no bbox', async () => {
    const { fetch, requests } = recordingFetch(empty)
    const provider = here({ apiKey: KEY, fetch })
    await expect(provider.geocoding!.autocomplete!('berlin')).rejects.toThrow(MeridianError)
    await expect(provider.places!.search!('pizza')).rejects.toThrow(/proximity/)
    expect(requests).toEqual([])
  })
})

describe('here: the filters of the adapter', () => {
  const at = { lat: 40.7, lng: -74 }
  const item = (lng: number) => ({
    id: String(lng),
    title: 'A',
    position: { lat: -17, lng },
    categories: [{ id: '100' }],
    address: { countryCode: 'FJI' },
  })
  const create = (...lngs: number[]) =>
    here({ apiKey: KEY, fetch: recordingFetch({ items: lngs.map(item) }).fetch })

  it('does not filter by an empty list of countries or categories', async () => {
    const provider = create(178)
    const options = { proximity: at, countries: [], categories: [] }
    expect(await provider.geocoding!.autocomplete!('a', options)).toHaveLength(1)
    expect(await provider.places!.search!('a', options)).toHaveLength(1)
  })

  it('filters the results by country, because the bounds replace the country filter', async () => {
    const items = [
      item(178),
      { ...item(179), title: 'B', address: { countryCode: 'NZL' } },
      { ...item(177), title: 'C', address: { countryCode: 'TON' } },
    ]
    const { fetch, requests } = recordingFetch({ items })
    const provider = here({ apiKey: KEY, fetch })
    const options = {
      bbox: [170, -20, 180, -10] as [number, number, number, number],
      countries: ['fj', 'TO'],
    }
    for (const search of [provider.geocoding!.autocomplete!, provider.places!.search!]) {
      expect((await search('a', options)).map(place => place.name)).toEqual(['A', 'C'])
      expect(param(requests.at(-1)!, 'in')).toBe('bbox:170,-20,180,-10')
    }
  })

  it('keeps the results in bounds that cross the 180th meridian', async () => {
    const found = await create(178, -179, 0, -160).geocoding!.forward!('a', {
      bbox: [170, -20, -170, -10],
    })
    expect(found.map(place => place.location.lng)).toEqual([178, -179])
  })
})

describe('here: the routes', () => {
  // `BF` is the header of a flexible polyline, and each `A` is a difference of zero.
  const line = (points: number) => `BF${'AA'.repeat(points)}`
  const summary = { duration: 1, length: 2 }
  const directions = (sections: object[]) =>
    here({
      apiKey: KEY,
      fetch: recordingFetch({ routes: [{ sections }] }).fetch,
    }).routing!.directions!([
      [0, 0],
      [1, 1],
    ])

  it('makes a route from a section with a very long line', async () => {
    const [route] = await directions([{ polyline: line(200_000), summary }])
    expect(route!.geometry.coordinates).toHaveLength(200_000)
  })

  it('makes a step from an action with only a duration, and with an unknown offset', async () => {
    const actions = [
      { action: 'depart', duration: 1 },
      { action: 'arrive', duration: 2, offset: 9 },
    ]
    const [route] = await directions([{ polyline: line(2), summary, actions }])
    expect(route!.legs[0]!.steps).toEqual([
      { instruction: '', distance: 0, duration: 1, maneuver: 'depart' },
      { instruction: '', distance: 0, duration: 2, maneuver: 'arrive' },
    ])
  })

  it('joins the sections, and makes a leg with no steps for a section with no actions', async () => {
    const section = { polyline: line(3), summary }
    const [route] = await directions([section, section])
    expect(route!.geometry.coordinates).toHaveLength(5)
    expect(route!.legs).toEqual([
      { distance: 2, duration: 1, steps: [] },
      { distance: 2, duration: 1, steps: [] },
    ])
    expect(route).toMatchObject({ distance: 4, duration: 2 })
  })
})

describe('here: the isochrones', () => {
  // `A` is a difference of 0, `C` of 0.00001 and `B` of -0.00001. The latitude is first.
  const open = 'BFAAACCA'
  const closed = 'BFAAACCABB'
  const isochrone = (polygons: object[], options: object = { minutes: [1] }) => {
    const { fetch, requests } = recordingFetch({
      isolines: [{ range: { type: 'time', value: 60 }, polygons }],
    })
    const result = here({ apiKey: KEY, fetch }).routing!.isochrone!([0, 0], options)
    return { result, requests }
  }
  const ring = [
    [0, 0],
    [0.00001, 0],
    [0.00001, 0.00001],
    [0, 0],
  ]

  it('closes an open ring, and keeps a closed ring', async () => {
    for (const outer of [open, closed]) {
      const [feature] = await isochrone([{ outer }]).result
      expect(feature!.geometry).toEqual({ type: 'Polygon', coordinates: [ring] })
    }
  })

  it('closes a ring whose last point has the longitude or the latitude of the first', async () => {
    for (const outer of ['BFAAACCB', 'BFAACCBA']) {
      const [feature] = await isochrone([{ outer }]).result
      expect(feature!.geometry.coordinates[0]).toHaveLength(4)
    }
  })

  it('makes holes from the inner rings, and a MultiPolygon from more than one polygon', async () => {
    const [feature] = await isochrone([{ outer: open, inner: [closed] }, { outer: open }]).result
    expect(feature!.geometry).toEqual({ type: 'MultiPolygon', coordinates: [[ring, ring], [ring]] })
  })

  it('makes one request for each range type that has values', async () => {
    const both = isochrone([{ outer: open }], { minutes: [2], meters: [5], mode: 'walk' })
    expect(await both.result).toHaveLength(2)
    expect(both.requests.map(r => new URL(r.url).searchParams.get('range[values]'))).toEqual([
      '120',
      '5',
    ])
    const none = isochrone([], { minutes: [], meters: [] })
    expect(await none.result).toEqual([])
    expect(none.requests).toEqual([])
  })
})
