import { describe, expect, it } from 'vitest'
import {
  defineMeridian,
  ProviderError,
  supportsOf,
  type AdapterOptions,
  type CapabilityFunction,
  type CapabilityName,
  type ImageryRelease,
  type ImageryTimeline,
  type Isochrone,
  type LngLatLike,
  type Matrix,
  type Place,
  type Provider,
  type Route,
} from '@meridian-ts/core'

export interface RecordedRequest {
  url: string
  method: string
  headers: Record<string, string>
  body: unknown
}

export interface ConformanceCase {
  /** The function, for example `geocoding.forward`. */
  fn: CapabilityFunction
  /** A name for the test, when a function has more than one case. */
  name?: string
  /** The arguments, without the last `{ signal }` options. Options go in the last object. */
  args: unknown[]
  /** The recorded response body of the provider. Not used for `staticMap.url`. */
  response?: unknown
  /** Checks the request that the adapter made: the URL, the method and the body. */
  request?: (request: RecordedRequest) => void
  /** Checks the values of the result. The suite checks its shape. */
  result: (result: never) => void
  /** A recorded response with no results. The adapter must give `[]`. */
  empty?: unknown
}

export interface ConformanceOptions {
  name: string
  /** Makes the provider. The suite passes `fetch`, and `baseUrl` for the proxy test. */
  create: (options: AdapterOptions) => Provider
  /**
   * The key that `create` gives to the adapter. The suite checks that each request has it,
   * and that no request to a proxy `baseUrl` has it. Omit it for a provider with no key.
   */
  key?: string
  /** Each function that the adapter has. Each one needs a case. */
  supports: CapabilityFunction[]
  cases: ConformanceCase[]
}

/** A `fetch` that gives one response and records each request. It obeys the abort signal. */
export function recordingFetch(body: unknown, status = 200) {
  const requests: RecordedRequest[] = []
  const signals: (AbortSignal | undefined)[] = []
  const fetch = (async (input: string | URL | Request, init: RequestInit = {}) => {
    signals.push(init.signal ?? undefined)
    init.signal?.throwIfAborted()
    const text = typeof init.body === 'string' ? init.body : undefined
    let parsed: unknown = text
    try {
      parsed = text === undefined ? undefined : JSON.parse(text)
    } catch {
      // Not JSON: keep the text.
    }
    requests.push({
      url: String(input),
      method: init.method ?? 'GET',
      headers: Object.fromEntries(new Headers(init.headers).entries()),
      body: parsed,
    })
    return new Response(typeof body === 'string' ? body : JSON.stringify(body), { status })
  }) as typeof globalThis.fetch
  return { fetch, requests, signals }
}

const PROXY = 'https://proxy.test/geo'

function call(provider: Provider, fn: CapabilityFunction, args: unknown[], signal?: AbortSignal) {
  const [capability, name] = fn.split('.') as [CapabilityName, string]
  const meridian = defineMeridian({ [capability]: provider })
  const target = (meridian[capability] as unknown as Record<string, (...a: unknown[]) => unknown>)[
    name
  ]!
  if (!signal) return target(...args)
  // The options are the last argument when it is a plain object that is not a coordinate.
  const last = args.at(-1)
  const hasOptions =
    args.length > 1 &&
    last !== null &&
    typeof last === 'object' &&
    !Array.isArray(last) &&
    !('lat' in last)
  return hasOptions
    ? target(...args.slice(0, -1), { ...(last as object), signal })
    : target(...args, { signal })
}

const isCoordinate = (lng: unknown, lat: unknown) =>
  typeof lng === 'number' &&
  typeof lat === 'number' &&
  Number.isFinite(lng) &&
  Number.isFinite(lat) &&
  lat >= -90 &&
  lat <= 90 &&
  lng >= -180 &&
  lng <= 180

function checkPlace(place: Place) {
  expect(typeof place.id, 'place.id').toBe('string')
  expect(place.id, 'place.id').not.toBe('')
  expect(typeof place.name, 'place.name').toBe('string')
  expect(typeof place.label, 'place.label').toBe('string')
  expect(place.label, 'place.label').not.toBe('')
  expect(isCoordinate(place.location.lng, place.location.lat), 'place.location').toBe(true)
  expect(Object.keys(place.location).sort(), 'place.location keys').toEqual(['lat', 'lng'])
  expect(place.raw, 'place.raw').toBeDefined()
  if (place.bbox) {
    const [west, south, east, north] = place.bbox
    expect(south, 'bbox south <= north').toBeLessThanOrEqual(north)
    expect(west, 'bbox west <= east').toBeLessThanOrEqual(east)
    expect(isCoordinate(west, south) && isCoordinate(east, north), 'bbox order').toBe(true)
  }
  if (place.address?.countryCode) expect(place.address.countryCode).toMatch(/^[A-Z]{2}$/)
}

function checkRoute(route: Route) {
  expect(route.geometry.type).toBe('LineString')
  expect(route.geometry.coordinates.length).toBeGreaterThanOrEqual(2)
  for (const [lng, lat] of route.geometry.coordinates) {
    expect(isCoordinate(lng, lat), `route coordinate [${lng}, ${lat}] is [lng, lat]`).toBe(true)
  }
  expect(route.distance).toBeGreaterThan(0)
  expect(route.duration).toBeGreaterThan(0)
  expect(route.legs.length).toBeGreaterThanOrEqual(1)
  for (const leg of route.legs) {
    expect(typeof leg.distance).toBe('number')
    expect(typeof leg.duration).toBe('number')
    for (const step of leg.steps) {
      expect(typeof step.instruction).toBe('string')
      expect(typeof step.distance).toBe('number')
      expect(typeof step.duration).toBe('number')
    }
  }
  expect(route.raw).toBeDefined()
}

type Check = (result: unknown, args: unknown[]) => void

const checkPlaces: Check = result => {
  expect(Array.isArray(result)).toBe(true)
  expect((result as Place[]).length).toBeGreaterThan(0)
  ;(result as Place[]).forEach(checkPlace)
}

const checkOnePlace: Check = result => checkPlace(result as Place)

function checkIsochrone(feature: Isochrone) {
  expect(feature.type).toBe('Feature')
  expect(['Polygon', 'MultiPolygon']).toContain(feature.geometry.type)
  expect(['time', 'distance']).toContain(feature.properties.metric)
  expect(feature.properties.value).toBeGreaterThan(0)
}

const checkMatrix: Check = (result, args) => {
  const matrix = result as Matrix
  const origins = (args[0] as unknown[]).length
  const destinations = (args[1] as unknown[]).length
  for (const table of [matrix.durations, matrix.distances]) {
    expect(table.length).toBe(origins)
    for (const row of table) expect(row.length).toBe(destinations)
  }
}

/** The check of the result of each function. */
const SHAPES: Record<CapabilityFunction, Check> = {
  'geocoding.forward': checkPlaces,
  'geocoding.reverse': checkPlaces,
  'geocoding.autocomplete': checkPlaces,
  'places.search': checkPlaces,
  'places.nearby': checkPlaces,
  'places.details': checkOnePlace,
  'ipLocation.locate': checkOnePlace,
  'routing.directions': result => {
    expect((result as Route[]).length).toBeGreaterThan(0)
    ;(result as Route[]).forEach(checkRoute)
  },
  'routing.isochrone': result => {
    expect((result as Isochrone[]).length).toBeGreaterThan(0)
    ;(result as Isochrone[]).forEach(checkIsochrone)
  },
  'routing.matrix': checkMatrix,
  'elevation.at': (result, args) => {
    expect((result as number[]).length).toBe((args[0] as unknown[]).length)
    for (const metres of result as number[]) expect(Number.isFinite(metres)).toBe(true)
  },
  'timezone.at': result => {
    expect(result).toMatch(/^[A-Za-z_]+(\/[A-Za-z0-9_+-]+)*$/)
  },
  'staticMap.url': result => {
    expect(() => new URL(result as string)).not.toThrow()
  },
}

const LISTS = new Set<string>([
  'geocoding.forward',
  'geocoding.reverse',
  'geocoding.autocomplete',
  'places.search',
  'places.nearby',
])

/** Runs the contract that each Meridian adapter obeys. Call it at the top level of a test file. */
export function conformance(options: ConformanceOptions) {
  const { name, create, key, supports, cases } = options
  const everywhere = (request: RecordedRequest) =>
    [request.url, JSON.stringify(request.headers), JSON.stringify(request.body ?? '')].join('\n')

  describe(`${name}: conformance`, () => {
    it('has a name, and exactly the documented functions', () => {
      const provider = create({})
      expect(provider.name).toBe(name)
      expect(supportsOf(provider).sort()).toEqual([...supports].sort())
    })

    it('has a case for each function', () => {
      const covered = new Set(cases.map(c => c.fn))
      expect(supports.filter(fn => !covered.has(fn))).toEqual([])
    })

    for (const c of cases) {
      const title = c.name ? `${c.fn} (${c.name})` : c.fn
      const sync = c.fn === 'staticMap.url'

      describe(title, () => {
        it('gives a result of the Meridian shape from the recorded response', async () => {
          const { fetch, requests } = recordingFetch(c.response)
          const result = await call(create({ fetch }), c.fn, c.args)
          SHAPES[c.fn](result, c.args)
          ;(c.result as (result: unknown) => void)(result)
          if (sync) {
            expect(requests, 'staticMap.url makes no request').toEqual([])
            if (key) expect(result).toContain(key)
          } else {
            expect(requests.length).toBeGreaterThan(0)
            for (const request of requests) {
              c.request?.(request)
              if (key) expect(everywhere(request), 'the request has the key').toContain(key)
            }
          }
        })

        it('sends no key to a proxy baseUrl', async () => {
          const { fetch, requests } = recordingFetch(c.response)
          const result = await call(create({ fetch, baseUrl: PROXY }), c.fn, c.args)
          if (sync) {
            expect(result).toMatch(new RegExp(`^${PROXY}`))
            if (key) expect(result).not.toContain(key)
            return
          }
          expect(requests.length, 'the adapter made a request').toBeGreaterThan(0)
          for (const request of requests) {
            expect(request.url.startsWith(PROXY), `${request.url} goes to the proxy`).toBe(true)
            if (key) expect(everywhere(request), 'no key').not.toContain(key)
          }
        })

        if (!sync) {
          it('rejects with ProviderError for an HTTP error', async () => {
            const { fetch } = recordingFetch({ error: 'boom' }, 500)
            const error = await Promise.resolve(call(create({ fetch }), c.fn, c.args)).catch(
              (e: unknown) => e,
            )
            expect(error).toBeInstanceOf(ProviderError)
            expect((error as ProviderError).status).toBe(500)
            expect((error as ProviderError).provider).toBe(name)
          })

          it('passes the abort signal to fetch', async () => {
            const { fetch, signals } = recordingFetch(c.response)
            const controller = new AbortController()
            controller.abort()
            await expect(
              Promise.resolve(call(create({ fetch }), c.fn, c.args, controller.signal)),
            ).rejects.toThrow(/abort/i)
            expect(signals[0]).toBe(controller.signal)
          })
        }

        if (c.empty !== undefined && LISTS.has(c.fn)) {
          it('gives [] for a response with no results', async () => {
            const { fetch } = recordingFetch(c.empty)
            expect(await call(create({ fetch }), c.fn, c.args)).toEqual([])
          })
        }
      })
    }
  })
}

/**
 * A `fetch` that gives the body that `route` returns for each URL, and records each request. It
 * obeys the abort signal. Use it for an adapter that calls more than one URL.
 */
export function routingFetch(route: (url: string) => unknown, status = 200) {
  const urls: string[] = []
  const signals: (AbortSignal | undefined)[] = []
  const fetch = (async (input: string | URL | Request, init: RequestInit = {}) => {
    signals.push(init.signal ?? undefined)
    init.signal?.throwIfAborted()
    const url = String(input)
    urls.push(url)
    return new Response(JSON.stringify(route(url)), { status })
  }) as typeof globalThis.fetch
  return { fetch, urls, signals }
}

export interface ImageryConformanceOptions {
  name: string
  /** Makes the timeline. The suite passes `fetch`. */
  create: (options: { fetch: typeof globalThis.fetch }) => ImageryTimeline
  /** Gives the recorded response body for each request URL. */
  route: (url: string) => unknown
  /** A point and a zoom for `changesAt` and `captureAt`, inside the recorded responses. */
  at: LngLatLike
  zoom: number
}

const DATE = /^\d{4}-\d{2}-\d{2}$/

/** Runs the contract that each `ImageryTimeline` adapter obeys. Call it at the top level. */
export function imageryConformance(options: ImageryConformanceOptions) {
  const { name, create, route, at, zoom } = options
  const timeline = () => create({ fetch: routingFetch(route).fetch })
  const aborted = () => {
    const controller = new AbortController()
    controller.abort()
    return { signal: controller.signal }
  }

  describe(`${name}: imagery conformance`, () => {
    it('has the name', () => {
      expect(timeline().name).toBe(name)
    })

    it('gives the releases, the newest first', async () => {
      const releases = await timeline().releases()
      expect(releases.length).toBeGreaterThan(0)
      expect(new Set(releases.map(r => r.id)).size, 'unique ids').toBe(releases.length)
      for (const release of releases) {
        expect(release.date).toMatch(DATE)
        // The order of the placeholders is the order of the provider, for example `{z}/{y}/{x}`.
        for (const part of ['{z}', '{x}', '{y}']) expect(release.tiles).toContain(part)
        expect(() => new URL(release.tiles.replace(/[{}]/g, ''))).not.toThrow()
        expect(release.tileSize).toBeGreaterThan(0)
        expect(release.maxzoom).toBeGreaterThan(0)
        expect(release.attribution).not.toBe('')
      }
      const dates = releases.map(r => r.date)
      expect(dates).toEqual([...dates].sort().reverse())
    })

    it('rejects with ProviderError for an HTTP error', async () => {
      const failing = create({ fetch: routingFetch(() => ({ error: 'boom' }), 500).fetch })
      const error = await failing.releases().catch((e: unknown) => e)
      expect(error).toBeInstanceOf(ProviderError)
      expect((error as ProviderError).status).toBe(500)
      expect((error as ProviderError).provider).toBe(name)
    })

    it('rejects with AbortError for an aborted signal', async () => {
      await expect(timeline().releases(aborted())).rejects.toThrow(/abort/i)
    })

    const subject = timeline()
    if (subject.changesAt) {
      describe('changesAt', () => {
        it('gives releases of the list, the newest first', async () => {
          const t = timeline()
          const releases = await t.releases()
          const changes = await t.changesAt!(at, zoom)
          const index = changes.map(c => releases.findIndex(r => r.id === c.id))
          expect(index, 'each change is a release').not.toContain(-1)
          expect(index).toEqual([...index].sort((a, b) => a - b))
          for (const change of changes) {
            expect(change).toEqual(releases.find(r => r.id === change.id))
          }
        })

        it('rejects with AbortError for an aborted signal', async () => {
          await expect(timeline().changesAt!(at, zoom, aborted())).rejects.toThrow(/abort/i)
        })
      })
    }

    if (subject.captureAt) {
      describe('captureAt', () => {
        it('gives the capture details or undefined', async () => {
          const t = timeline()
          const [release] = await t.releases()
          const capture = await t.captureAt!(release as ImageryRelease, at, zoom)
          if (capture?.date !== undefined) expect(capture.date).toMatch(DATE)
          for (const metres of [capture?.resolution, capture?.accuracy]) {
            if (metres !== undefined) expect(Number.isFinite(metres)).toBe(true)
          }
        })

        it('rejects with AbortError for an aborted signal', async () => {
          const t = timeline()
          const [release] = await t.releases()
          await expect(
            t.captureAt!(release as ImageryRelease, at, zoom, aborted()),
          ).rejects.toThrow(/abort/i)
        })
      })
    }
  })
}
