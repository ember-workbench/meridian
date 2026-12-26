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
import { esri } from '../src/index'
import candidates from './fixtures/find-address-candidates.json'
import reverseGeocode from './fixtures/reverse-geocode.json'
import nearPoint from './fixtures/near-point.json'
import withinExtent from './fixtures/within-extent.json'
import place from './fixtures/place.json'
import route from './fixtures/route.json'
import serviceArea from './fixtures/service-area.json'
import odCostMatrix from './fixtures/od-cost-matrix.json'
import elevation from './fixtures/elevation.json'
import emptyCandidates from './fixtures/empty-candidates.json'
import emptyReverse from './fixtures/empty-reverse.json'
import emptyPlaces from './fixtures/empty-places.json'
import error from './fixtures/error.json'

const KEY = 'TEST_KEY'
const GEOCODE = 'https://geocode-api.arcgis.com/arcgis/rest/services/World/GeocodeServer'
const PLACES = 'https://places-api.arcgis.com/arcgis/rest/services/places-service/v1'
const ROUTE = 'https://route-api.arcgis.com/arcgis/rest/services/World'
const ELEVATION = 'https://elevation-api.arcgis.com/arcgis/rest/services/elevation-service/v1'

/** Checks the host, or the service prefix on the proxy, and gives the query parameters. */
const target = (url: string, host: string, service: string, path: string) => {
  const proxied = url.startsWith('https://proxy.test/geo')
  expect(url.split('?')[0]).toBe(proxied ? `https://proxy.test/geo/${service}${path}` : host + path)
  const params = new URL(url).searchParams
  expect(params.get('f')).toBe('json')
  if (!proxied) expect(params.get('token')).toBe(KEY)
  return params
}

conformance({
  name: 'esri',
  create: options => esri({ apiKey: KEY, ...options }),
  key: KEY,
  supports: [
    'geocoding.forward',
    'geocoding.reverse',
    'places.search',
    'places.nearby',
    'places.details',
    'routing.directions',
    'routing.isochrone',
    'routing.matrix',
    'elevation.at',
  ],
  cases: [
    {
      fn: 'geocoding.forward',
      args: [
        '380 New York Street, Redlands, CA 92373',
        {
          limit: 2,
          language: 'en',
          proximity: [-117.196, 34.056],
          bbox: [-117.3, 34, -117.1, 34.1],
          countries: ['USA'],
        },
      ],
      response: candidates,
      empty: emptyCandidates,
      request: request => {
        const params = target(request.url, GEOCODE, 'geocode', '/findAddressCandidates')
        expect(request.method).toBe('GET')
        expect(params.get('SingleLine')).toBe('380 New York Street, Redlands, CA 92373')
        expect(params.get('maxLocations')).toBe('2')
        expect(params.get('langCode')).toBe('en')
        expect(params.get('location')).toBe('-117.196,34.056')
        expect(params.get('searchExtent')).toBe('-117.3,34,-117.1,34.1')
        expect(params.get('sourceCountry')).toBe('USA')
        expect(params.get('outFields')).toBe('*')
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(1)
        expect(places[0]).toMatchObject({
          id: 'AQFV9QAAmeQBAJUBBAAAAAAMD05FVyBZT1JLIFNUUkVFVBUDMzgwZgNFTkc',
          name: '380 New York St',
          label: '380 New York St, Redlands, CA, 92373, USA',
          location: { lat: 34.057241819826, lng: -117.194835113918 },
          bbox: [-117.195835113918, 34.056241819826, -117.193835113918, 34.058241819826],
          address: {
            houseNumber: '380',
            street: 'New York St',
            city: 'Redlands',
            county: 'San Bernardino County',
            region: 'California',
            regionCode: 'CA',
            postcode: '92373',
            country: 'United States',
          },
        })
        // ArcGIS gives an alpha-3 country code. The adapter does not change it to alpha-2.
        expect(places[0]!.address!.countryCode).toBeUndefined()
        expect(places[0]!.categories).toBeUndefined()
      },
    },
    {
      fn: 'geocoding.reverse',
      args: [{ lat: 34.038232, lng: -117.205525 }, { language: 'en' }],
      response: reverseGeocode,
      empty: emptyReverse,
      request: request => {
        const params = target(request.url, GEOCODE, 'geocode', '/reverseGeocode')
        expect(params.get('location')).toBe('-117.205525,34.038232')
        expect(params.get('langCode')).toBe('en')
      },
      result: (places: Place[]) => {
        expect(places).toHaveLength(1)
        expect(places[0]).toMatchObject({
          id: '-117.205525,34.038232',
          name: 'InlandPsych',
          label: 'InlandPsych, 255 Terracina Blvd, Ste 204, Redlands, CA, 92373, USA',
          location: { lat: 34.038232, lng: -117.205525 },
          categories: ['Doctor'],
          address: {
            houseNumber: '255',
            street: 'Terracina Blvd',
            city: 'Redlands',
            regionCode: 'CA',
            postcode: '92373',
            country: 'United States',
          },
        })
      },
    },
    {
      fn: 'places.search',
      name: 'near a point',
      args: ['esri', { proximity: [-117.205, 34.056], categories: ['a', 'b'], limit: 5 }],
      response: nearPoint,
      empty: emptyPlaces,
      request: request => {
        const params = target(request.url, PLACES, 'places', '/places/near-point')
        expect(params.get('searchText')).toBe('esri')
        expect(params.get('x')).toBe('-117.205')
        expect(params.get('y')).toBe('34.056')
        expect(params.get('categoryIds')).toBe('a,b')
        expect(params.get('pageSize')).toBe('5')
      },
      result: (places: Place[]) => expect(places[0]!.name).toBe('Esri International'),
    },
    {
      fn: 'places.search',
      name: 'in bounds',
      args: ['esri', { bbox: [-117.2, 34.05, -117.19, 34.06], proximity: [-117.205, 34.056] }],
      response: withinExtent,
      empty: emptyPlaces,
      request: request => {
        const params = target(request.url, PLACES, 'places', '/places/within-extent')
        expect(params.get('searchText')).toBe('esri')
        expect(params.get('xmin')).toBe('-117.2')
        expect(params.get('ymin')).toBe('34.05')
        expect(params.get('xmax')).toBe('-117.19')
        expect(params.get('ymax')).toBe('34.06')
        expect(params.has('x')).toBe(false)
      },
      result: (places: Place[]) => {
        expect(places[0]).toMatchObject({
          id: '2da082218b6f7538e52250999c8f8ef1',
          name: 'Esri International',
          label: 'Esri International',
          location: { lat: 34.057289, lng: -117.194769 },
          categories: ['Technology Business'],
        })
        expect(places[0]!.distance).toBeUndefined()
      },
    },
    {
      fn: 'places.nearby',
      args: [
        [-117.205, 34.056],
        { radius: 250, categories: ['63be6904847c3692a84b9b90'], limit: 3 },
      ],
      response: nearPoint,
      empty: emptyPlaces,
      request: request => {
        const params = target(request.url, PLACES, 'places', '/places/near-point')
        expect(params.get('x')).toBe('-117.205')
        expect(params.get('y')).toBe('34.056')
        expect(params.get('radius')).toBe('250')
        expect(params.get('categoryIds')).toBe('63be6904847c3692a84b9b90')
        expect(params.get('pageSize')).toBe('3')
        expect(params.has('searchText')).toBe(false)
      },
      result: (places: Place[]) => {
        expect(places[0]).toMatchObject({
          id: '2da082218b6f7538e52250999c8f8ef1',
          name: 'Esri International',
          location: { lat: 34.057289, lng: -117.194769 },
          distance: 50,
        })
      },
    },
    {
      fn: 'places.details',
      args: ['2880ba4b89db36eb3470e4c557f81a5c'],
      response: place,
      request: request => {
        const params = target(
          request.url,
          PLACES,
          'places',
          '/places/2880ba4b89db36eb3470e4c557f81a5c',
        )
        expect(params.get('requestedFields')).toBe('name,categories,address,location')
      },
      result: (result: Place) => {
        expect(result).toMatchObject({
          id: '2880ba4b89db36eb3470e4c557f81a5c',
          name: 'Esri Building N',
          label: 'Esri Building N, 380 New York St, Redlands, CA, 92373',
          location: { lat: 34.057289, lng: -117.194769 },
          categories: ['Office'],
          address: {
            street: '380 New York St',
            city: 'Redlands',
            region: 'CA',
            postcode: '92373',
            countryCode: 'US',
          },
        })
      },
    },
    {
      fn: 'routing.directions',
      args: [
        [[-122.68782, 45.51238], { lat: 45.522054, lng: -122.690176 }, [-122.614995, 45.526201]],
        { language: 'es' },
      ],
      response: route,
      request: request => {
        const params = target(request.url, ROUTE, 'route', '/Route/NAServer/Route_World/solve')
        expect(params.get('stops')).toBe(
          '-122.68782,45.51238;-122.690176,45.522054;-122.614995,45.526201',
        )
        expect(params.get('directionsLanguage')).toBe('es')
        expect(params.get('directionsLengthUnits')).toBe('esriNAUMeters')
        expect(params.has('travelMode')).toBe(false)
      },
      result: (result: Route[]) => {
        expect(result).toHaveLength(1)
        const first = result[0]!
        expect(first.geometry.coordinates).toEqual([
          [-122.68838, 45.51262],
          [-122.69019, 45.52206],
        ])
        // `Total_Kilometers` is 8.837. `totalTime` is 14.758 minutes.
        expect(first.distance).toBeCloseTo(8837, 6)
        expect(first.duration).toBeCloseTo(885.48, 6)
        expect(first.legs).toHaveLength(1)
        expect(first.legs[0]!.distance).toBe(first.distance)
        // The fixture is from a request with lengths in miles. The adapter asks for metres,
        // so it does not change the length. It changes the time from minutes to seconds.
        expect(first.legs[0]!.steps).toEqual([
          {
            instruction: 'Salga desde Location 1',
            distance: 0,
            duration: 0,
            maneuver: 'esriDMTDepart',
          },
          {
            instruction: 'Vaya hacia el noreste',
            distance: 0.024,
            duration: 0.054 * 60,
            maneuver: 'esriDMTStraight',
          },
        ])
      },
    },
    {
      fn: 'routing.directions',
      name: 'walk',
      args: [
        [
          [-122.68782, 45.51238],
          [-122.690176, 45.522054],
        ],
        { mode: 'walk' },
      ],
      response: route,
      request: request => {
        const mode = JSON.parse(new URL(request.url).searchParams.get('travelMode')!) as {
          name: string
          impedanceAttributeName: string
        }
        expect(mode).toMatchObject({ name: 'Walking Time', impedanceAttributeName: 'WalkTime' })
      },
      result: (result: Route[]) => expect(result).toHaveLength(1),
    },
    {
      fn: 'routing.isochrone',
      args: [[-122.253, 37.757], { minutes: [5, 10, 15] }],
      response: serviceArea,
      request: request => {
        const params = target(
          request.url,
          ROUTE,
          'route',
          '/ServiceAreas/NAServer/ServiceArea_World/solveServiceArea',
        )
        expect(params.get('facilities')).toBe('-122.253,37.757')
        expect(params.get('defaultBreaks')).toBe('5,10,15')
        expect(params.get('splitPolygonsAtBreaks')).toBe('false')
        expect(params.has('impedanceAttributeName')).toBe(false)
      },
      result: (result: Isochrone[]) => {
        expect(result.map(feature => feature.properties)).toEqual([
          { value: 15, metric: 'time' },
          { value: 10, metric: 'time' },
          { value: 5, metric: 'time' },
        ])
        expect(result[2]!.geometry.type).toBe('Polygon')
      },
    },
    {
      fn: 'routing.isochrone',
      name: 'distance',
      args: [[-122.253, 37.757], { meters: [5000, 10000, 15000] }],
      response: serviceArea,
      request: request => {
        const params = new URL(request.url).searchParams
        expect(params.get('defaultBreaks')).toBe('5,10,15')
        expect(params.get('impedanceAttributeName')).toBe('Kilometers')
      },
      result: (result: Isochrone[]) =>
        expect(result.map(feature => feature.properties)).toEqual([
          { value: 15000, metric: 'distance' },
          { value: 10000, metric: 'distance' },
          { value: 5000, metric: 'distance' },
        ]),
    },
    {
      fn: 'routing.matrix',
      args: [
        [
          [-117.16, 32.71],
          [-118.24, 34.05],
        ],
        [
          [-117.16, 32.71],
          [-118.24, 34.05],
        ],
      ],
      response: odCostMatrix,
      request: request => {
        const params = target(
          request.url,
          ROUTE,
          'route',
          '/OriginDestinationCostMatrix/NAServer/OriginDestinationCostMatrix_World/solveODCostMatrix',
        )
        const points = {
          features: [
            { geometry: { x: -117.16, y: 32.71 }, attributes: { ObjectID: 1 } },
            { geometry: { x: -118.24, y: 34.05 }, attributes: { ObjectID: 2 } },
          ],
        }
        expect(JSON.parse(params.get('origins')!)).toEqual(points)
        expect(JSON.parse(params.get('destinations')!)).toEqual(points)
        expect(params.get('outputType')).toBe('esriNAODOutputSparseMatrix')
      },
      result: (matrix: Matrix) => {
        // The fixture gives minutes and kilometres.
        expect(matrix.durations).toEqual([
          [0, 157.0376430630198 * 60],
          [158.82792954092292 * 60, 0],
        ])
        expect(matrix.distances).toEqual([
          [0, 199.88236253353011 * 1000],
          [199.82084445930158 * 1000, 0],
        ])
      },
    },
    {
      fn: 'elevation.at',
      args: [[[31.134167, 29.979167], { lat: 29.976111, lng: 31.130833 }, [31.128333, 29.9725]]],
      response: elevation,
      request: request => {
        const proxied = request.url.startsWith('https://proxy.test/geo')
        expect(request.url).toBe(
          `${proxied ? 'https://proxy.test/geo/elevation' : ELEVATION}/elevation/at-many-points`,
        )
        expect(request.method).toBe('POST')
        expect(request.body).toEqual({
          f: 'json',
          coordinates: [
            [31.134167, 29.979167],
            [31.130833, 29.976111],
            [31.128333, 29.9725],
          ],
        })
        // The token in the body is deprecated: the key goes in a header.
        if (!proxied) expect(request.headers['x-esri-authorization']).toBe(`Bearer ${KEY}`)
      },
      result: (metres: number[]) => expect(metres).toEqual([82.2, 89.6, 74]),
    },
  ],
})

describe('esri: the behaviour of ArcGIS', () => {
  const create = (body: unknown) => {
    const { fetch, requests } = recordingFetch(body)
    return { provider: esri({ apiKey: KEY, fetch }), requests }
  }

  it('changes an error in an HTTP 200 body into a ProviderError', async () => {
    const { provider } = create(error)
    const calls = [
      provider.geocoding!.forward!('x'),
      provider.geocoding!.reverse!([0, 0]),
      provider.routing!.directions!([
        [0, 0],
        [1, 1],
      ]),
      provider.routing!.isochrone!([0, 0], { minutes: [5] }),
      provider.routing!.matrix!([[0, 0]], [[1, 1]]),
      provider.elevation!.at!([[0, 0]]),
    ]
    for (const call of calls) {
      const failure = await call.catch((e: unknown) => e)
      expect(failure).toBeInstanceOf(ProviderError)
      expect(failure).toMatchObject({ provider: 'esri', status: 498, body: error })
    }
  })

  it('has no autocomplete, because a suggestion has no position', () => {
    expect(esri({ apiKey: KEY }).geocoding).not.toHaveProperty('autocomplete')
  })

  it('makes one polygon for each clockwise ring, with its holes', async () => {
    const outer = [
      [0, 0],
      [0, 4],
      [4, 4],
      [4, 0],
      [0, 0],
    ]
    const hole = [
      [1, 1],
      [2, 1],
      [2, 2],
      [1, 2],
      [1, 1],
    ]
    const island = outer.map(([x, y]) => [x! + 10, y!])
    const { provider } = create({
      saPolygons: {
        features: [{ attributes: { ToBreak: 5 }, geometry: { rings: [outer, hole, island] } }],
      },
    })
    const [feature] = await provider.routing!.isochrone!([0, 0], { minutes: [5] })
    expect(feature!.geometry).toEqual({
      type: 'MultiPolygon',
      coordinates: [[outer, hole], [island]],
    })
  })

  it('gives null in the matrix for a pair that the response does not have', async () => {
    const { provider } = create({
      odCostMatrix: {
        costAttributeNames: ['WalkTime', 'Miles', 'Kilometers'],
        '1': { '2': [3, 1, 2] },
      },
    })
    const matrix = await provider.routing!.matrix!(
      [[0, 0]],
      [
        [1, 1],
        [2, 2],
      ],
      { mode: 'walk' },
    )
    expect(matrix.durations).toEqual([[null, 180]])
    expect(matrix.distances).toEqual([[null, 2000]])
  })

  it('rejects the calls that the services cannot do', async () => {
    const { provider, requests } = create(emptyPlaces)
    const stops: [number, number][] = [
      [0, 0],
      [1, 1],
    ]
    // The documentation gives no bicycle travel mode.
    await expect(provider.routing!.directions!(stops, { mode: 'bike' })).rejects.toThrow(
      MeridianError,
    )
    // The adapter has the walking mode for time only.
    await expect(
      provider.routing!.isochrone!([0, 0], { mode: 'walk', meters: [500] }),
    ).rejects.toThrow(MeridianError)
    await expect(provider.routing!.isochrone!([0, 0])).rejects.toThrow(MeridianError)
    // The Places service searches near a point or in an extent only.
    await expect(provider.places!.search!('coffee')).rejects.toThrow(MeridianError)
    expect(requests).toEqual([])
  })

  it('removes the house number from the street, and no other digits', async () => {
    const street = async (AddNum: string, StAddr: string) => {
      const attributes = { AddNum, StAddr }
      const candidate = { address: 'a', location: { x: 1, y: 2 }, attributes }
      const { provider } = create({ candidates: [candidate] })
      return (await provider.geocoding!.forward!('x'))[0]!.address!.street
    }
    expect(await street('380', '380 New York St')).toBe('New York St')
    expect(await street('1', 'Straße des 17. Juni 1')).toBe('Straße des 17. Juni')
    expect(await street('5', 'Calle Mayor 5, 2')).toBe('Calle Mayor , 2')
    expect(await street('5', '5')).toBeUndefined()
  })
})

describe('esri: the parts that a response can omit', () => {
  const create = (body: unknown) => {
    const { fetch, requests } = recordingFetch(body)
    return { provider: esri({ apiKey: KEY, fetch }), requests }
  }
  const candidate = async (attributes: object, rest: object = {}) => {
    const { provider } = create({ candidates: [{ location: { x: 1, y: 2 }, attributes, ...rest }] })
    return (await provider.geocoding!.forward!('x'))[0]!
  }
  const placeOf = async (item: object) => {
    const { provider } = create({ results: [{ placeId: 'p', location: { x: 1, y: 2 }, ...item }] })
    return (await provider.places!.nearby!([0, 0]))[0]!
  }

  it('selects the label of a geocode result', async () => {
    const LongLabel = 'long'
    const Match_addr = 'match'
    expect((await candidate({ LongLabel, Match_addr }, { address: 'a' })).label).toBe('long')
    expect((await candidate({ LongLabel: '', Match_addr }, { address: 'a' })).label).toBe('a')
    expect((await candidate({ Match_addr })).label).toBe('match')
    expect((await candidate({})).label).toBe('1,2')
  })

  it('makes a geocode result from only a position', async () => {
    const plain = await candidate({})
    expect(plain).toMatchObject({ id: '1,2', name: '1,2', location: { lat: 2, lng: 1 } })
    for (const key of ['bbox', 'categories']) expect(plain).not.toHaveProperty(key)
    expect(await candidate({ MatchID: 'm', ShortLabel: 's' })).toMatchObject({ id: 'm', name: 's' })
  })

  it('makes a place from only an id and a position', async () => {
    const plain = await placeOf({})
    expect(plain).toMatchObject({ id: 'p', name: '', label: 'p' })
    for (const key of ['address', 'categories', 'distance']) expect(plain).not.toHaveProperty(key)
    const full = { name: 'N', address: { locality: 'L', region: {} }, distance: 0, categories: [] }
    expect(await placeOf(full)).toMatchObject({
      name: 'N',
      label: 'N, L',
      address: { city: 'L' },
      distance: 0,
      categories: [],
    })
  })

  it('rejects with ProviderError for a place with no location', async () => {
    await expect(placeOf({ location: undefined })).rejects.toThrow(ProviderError)
  })

  it('uses the directions for the length of a route with no kilometres', async () => {
    const feature = { attributes: {}, geometry: { paths: [[[0, 0]], [[1, 1]]] } }
    const directions = { summary: { totalLength: 7, totalTime: 2 }, features: [] }
    const { provider } = create({
      routes: { features: [feature, feature] },
      directions: [directions],
    })
    const [first, second] = await provider.routing!.directions!([
      [0, 0],
      [1, 1],
    ])
    expect(first).toMatchObject({ distance: 7, duration: 120, raw: { directions } })
    expect(first!.geometry.coordinates).toEqual([
      [0, 0],
      [1, 1],
    ])
    expect(second).toMatchObject({ distance: 0, duration: 0 })
    expect(second!.legs).toEqual([{ distance: 0, duration: 0, steps: [] }])
  })

  it('uses the minutes, and not the metres, for an isochrone with the two', async () => {
    const { provider, requests } = create(serviceArea)
    await provider.routing!.isochrone!([0, 0], { mode: 'walk', minutes: [5], meters: [9000] })
    await provider.routing!.isochrone!([0, 0], { minutes: [], meters: [9000] })
    const breaks = requests.map(r => new URL(r.url).searchParams.get('defaultBreaks'))
    expect(breaks).toEqual(['5', '9'])
    await expect(provider.routing!.isochrone!([0, 0], { minutes: [], meters: [] })).rejects.toThrow(
      MeridianError,
    )
  })
})
