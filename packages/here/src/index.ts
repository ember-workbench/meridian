// HERE REST APIs. The request and response of each function is from these pages:
// Geocoding & Search API v7 (geocode, revgeocode, autosuggest, discover, browse, lookup):
//   https://docs.here.com/geocoding-and-search/reference/get_geocode
//   https://docs.here.com/geocoding-and-search/docs/here-geocoding-and-search-api-v7-endpoints
// Routing API v8: https://docs.here.com/routing/reference/routing-api-v8-calculateroutes
// Isoline Routing API v8:
//   https://docs.here.com/routing/reference/isoline-routing-api-v8-calculateisolines
// Matrix Routing API v8 (flexible mode, synchronous):
//   https://docs.here.com/routing/reference/postmatrix-1
//   https://docs.here.com/routing/docs/matrix-v8-calculate-flexible
// Map Image API v3: https://docs.here.com/map-rendering/reference/getimage
//   https://docs.here.com/map-rendering/docs/custom-overlay
import {
  createHttp,
  MeridianError,
  toLngLat,
  type AdapterOptions,
  type BBox,
  type CallOptions,
  type GeocodeOptions,
  type Isochrone,
  type LngLatLike,
  type Place,
  type PlaceSearchOptions,
  type Provider,
  type Query,
  type Route,
  type RouteLeg,
  type TravelMode,
} from '@meridian-ts/core'
import { toAlpha2, toAlpha3 } from './countries'
import { decodeFlexPolyline } from './flexpolyline'

export { decodeFlexPolyline, type FlexPolyline } from './flexpolyline'

export interface HereOptions extends AdapterOptions {
  /** The HERE API key. The adapter sends it as the `apiKey` query parameter. */
  apiKey?: string
}

interface HereItem {
  id: string
  title: string
  /** A query suggestion of `/autosuggest` has no position. */
  position?: { lat: number; lng: number }
  mapView?: { west: number; south: number; east: number; north: number }
  distance?: number
  categories?: { id: string; name?: string }[]
  address?: {
    label?: string
    /** ISO 3166-1 alpha-3. */
    countryCode?: string
    countryName?: string
    stateCode?: string
    state?: string
    county?: string
    city?: string
    district?: string
    street?: string
    postalCode?: string
    houseNumber?: string
  }
}

interface HereAction {
  action: string
  /** Seconds. */
  duration: number
  /** Metres. */
  length?: number
  instruction?: string
  /** The index of a coordinate in the polyline of the section. */
  offset?: number
}

interface HereSection {
  polyline: string
  summary: { duration: number; length: number }
  actions?: HereAction[]
}

interface HereIsolines {
  isolines: {
    range: { type: string; value: number }
    polygons: { outer: string; inner?: string[] }[]
  }[]
}

interface HereMatrix {
  matrix: {
    numOrigins: number
    numDestinations: number
    travelTimes?: number[]
    distances?: number[]
    /** 0 is a successful calculation. */
    errorCodes?: number[]
  }
}

const MODES: Record<TravelMode, string> = { drive: 'car', walk: 'pedestrian', bike: 'bicycle' }

/** `{lat},{lng}`: the coordinate form of each HERE parameter. */
const latLng = (value: LngLatLike) => {
  const [lng, lat] = toLngLat(value)
  return `${lat},${lng}`
}

const lngLats = (polyline: string) =>
  decodeFlexPolyline(polyline).coordinates.map(([lat, lng]): [number, number] => [lng!, lat!])

function toPlace(item: HereItem): Place {
  const a = item.address ?? {}
  const place: Place = {
    id: item.id,
    name: item.title,
    label: a.label ?? item.title,
    location: { lat: item.position!.lat, lng: item.position!.lng },
    address: {
      houseNumber: a.houseNumber,
      street: a.street,
      district: a.district,
      city: a.city,
      county: a.county,
      region: a.state,
      regionCode: a.stateCode,
      postcode: a.postalCode,
      country: a.countryName,
      countryCode: toAlpha2(a.countryCode),
    },
    raw: item,
  }
  if (item.mapView) {
    const { west, south, east, north } = item.mapView
    place.bbox = [west, south, east, north]
  }
  if (item.categories) place.categories = item.categories.map(category => category.id)
  if (item.distance !== undefined) place.distance = item.distance
  return place
}

const toPlaces = (body: { items: HereItem[] }) =>
  body.items.filter(item => item.position).map(toPlace)

const inCountries = (places: Place[], countries?: string[]) => {
  const codes = countries?.map(code => code.toUpperCase())
  return codes?.length
    ? places.filter(place => codes.includes(place.address?.countryCode ?? ''))
    : places
}

/** `west` is larger than `east` when the bounds cross the 180th meridian. */
const inLngs = (lng: number, west: number, east: number) =>
  west <= east ? lng >= west && lng <= east : lng >= west || lng <= east

const inBBox = (places: Place[], bbox?: BBox) =>
  bbox
    ? places.filter(
        ({ location: { lat, lng } }) =>
          inLngs(lng, bbox[0], bbox[2]) && lat >= bbox[1] && lat <= bbox[3],
      )
    : places

/** `in=countryCode:CAN,USA`. HERE uses alpha-3 codes; a code that is not ISO 3166-1 is ignored. */
const countryFilter = (countries?: string[]) => {
  const codes = countries?.map(toAlpha3).filter(Boolean)
  return codes?.length ? `countryCode:${codes.join(',')}` : undefined
}

/**
 * The area parameters of `/autosuggest` and `/discover`. HERE needs one of `at` and `in=bbox`,
 * and permits only one. `createHttp` sends one `in`, so `bbox` replaces the country filter.
 */
function searchArea(fn: string, o: GeocodeOptions): Query {
  if (o.bbox) return { in: `bbox:${o.bbox.join(',')}` }
  if (o.proximity) return { at: latLng(o.proximity), in: countryFilter(o.countries) }
  throw new MeridianError(`here: ${fn} needs the \`proximity\` or the \`bbox\` option`)
}

/**
 * The HERE adapter: geocoding, places, routing and static map images.
 *
 * `geocoding.autocomplete` and `places.search` throw `MeridianError` when the options have no
 * `proximity` and no `bbox`: the HERE endpoints need a search center.
 */
export function here(options: HereOptions = {}): Provider {
  const { apiKey, ...adapter } = options
  // HERE has one host for each service. With a proxy `baseUrl`, the path identifies the service.
  const host = (name: string) =>
    createHttp({
      provider: 'here',
      defaultBaseUrl: `https://${name}.hereapi.com`,
      key: { param: 'apiKey', value: apiKey },
      options: adapter,
    })
  const geocode = host('geocode.search')
  const revgeocode = host('revgeocode.search')
  const autosuggest = host('autosuggest.search')
  const discover = host('discover.search')
  const browse = host('browse.search')
  const lookup = host('lookup.search')
  const router = host('router')
  const isoline = host('isoline.router')
  const matrix = host('matrix.router')
  const image = host('image.maps')

  /** A GET of a complete URL. `createHttp` cannot repeat a parameter, and `via` needs that. */
  const getUrl = <T>(url: string, call?: CallOptions) =>
    createHttp({ provider: 'here', defaultBaseUrl: url, options: { fetch: adapter.fetch } }).get<T>(
      '',
      undefined,
      call,
    )

  const isolines = async (
    lngLat: LngLatLike,
    mode: TravelMode,
    type: 'time' | 'distance',
    values: number[],
    call: CallOptions,
  ): Promise<Isochrone[]> => {
    const body = await isoline.get<HereIsolines>(
      '/v8/isolines',
      {
        origin: latLng(lngLat),
        transportMode: MODES[mode],
        'range[type]': type,
        'range[values]': values.join(','),
      },
      call,
    )
    return body.isolines.map(({ range, polygons }) => {
      const rings = polygons.map(polygon =>
        [polygon.outer, ...(polygon.inner ?? [])].map(encoded => {
          const ring = lngLats(encoded)
          const [first, last] = [ring[0]!, ring.at(-1)!]
          // A GeoJSON ring is closed.
          return first[0] === last[0] && first[1] === last[1] ? ring : [...ring, first]
        }),
      )
      return {
        type: 'Feature',
        geometry:
          rings.length === 1
            ? { type: 'Polygon', coordinates: rings[0]! }
            : { type: 'MultiPolygon', coordinates: rings },
        properties:
          range.type === 'time'
            ? { value: range.value / 60, metric: 'time' }
            : { value: range.value, metric: 'distance' },
      }
    })
  }

  return {
    name: 'here',
    geocoding: {
      forward: async (query, o = {}) => {
        const body = await geocode.get<{ items: HereItem[] }>(
          '/v1/geocode',
          {
            q: query,
            at: o.proximity && latLng(o.proximity),
            in: countryFilter(o.countries),
            limit: o.limit,
            lang: o.language,
          },
          o,
        )
        // `/geocode` has no bounds filter, so filter the results.
        return inBBox(toPlaces(body), o.bbox)
      },
      reverse: async (lngLat, o = {}) => {
        const body = await revgeocode.get<{ items: HereItem[] }>(
          '/v1/revgeocode',
          { at: latLng(lngLat), limit: o.limit, lang: o.language },
          o,
        )
        return toPlaces(body)
      },
      autocomplete: async (text, o = {}) => {
        const body = await autosuggest.get<{ items: HereItem[] }>(
          '/v1/autosuggest',
          { q: text, ...searchArea('geocoding.autocomplete', o), limit: o.limit, lang: o.language },
          o,
        )
        return inCountries(toPlaces(body), o.countries)
      },
    },
    places: {
      search: async (text, o: PlaceSearchOptions = {}) => {
        const body = await discover.get<{ items: HereItem[] }>(
          '/v1/discover',
          { q: text, ...searchArea('places.search', o), limit: o.limit, lang: o.language },
          o,
        )
        const places = inCountries(toPlaces(body), o.countries)
        // `/discover` has no category filter, so filter the results.
        return o.categories?.length
          ? places.filter(place => place.categories?.some(id => o.categories!.includes(id)))
          : places
      },
      nearby: async (lngLat, o = {}) => {
        const at = latLng(lngLat)
        const body = await browse.get<{ items: HereItem[] }>(
          '/v1/browse',
          {
            at,
            in: o.radius === undefined ? undefined : `circle:${at};r=${Math.round(o.radius)}`,
            categories: o.categories?.join(','),
            limit: o.limit,
            lang: o.language,
          },
          o,
        )
        return toPlaces(body)
      },
      details: async (id, o = {}) =>
        toPlace(await lookup.get<HereItem>('/v1/lookup', { id, lang: o.language }, o)),
    },
    routing: {
      directions: async (waypoints, o = {}) => {
        if (waypoints.length < 2) throw new MeridianError('here: directions need 2 waypoints')
        const points = waypoints.map(latLng)
        const url = router.url('/v8/routes', {
          origin: points[0],
          destination: points.at(-1),
          transportMode: MODES[o.mode ?? 'drive'],
          return: 'polyline,summary,actions,instructions',
          // `alternatives` is the number of routes in addition to the best route.
          alternatives: o.alternatives ? 3 : undefined,
          lang: o.language,
        })
        const via = points.slice(1, -1).map(point => `&via=${encodeURIComponent(point)}`)
        const body = await getUrl<{ routes: { sections: HereSection[] }[] }>(url + via.join(''), o)
        return body.routes.map((raw): Route => {
          const coordinates: [number, number][] = []
          const legs = raw.sections.map((section): RouteLeg => {
            const line = lngLats(section.polyline)
            // The first point of a section is the last point of the section before it.
            // Not `push(...line)`: a very long line has more points than a call can have arguments.
            for (const point of coordinates.length ? line.slice(1) : line) coordinates.push(point)
            return {
              distance: section.summary.length,
              duration: section.summary.duration,
              steps: (section.actions ?? []).map(action => {
                const at = action.offset === undefined ? undefined : line[action.offset]
                return {
                  instruction: action.instruction ?? '',
                  distance: action.length ?? 0,
                  duration: action.duration,
                  maneuver: action.action,
                  ...(at && { location: { lat: at[1], lng: at[0] } }),
                }
              }),
            }
          })
          return {
            geometry: { type: 'LineString', coordinates },
            distance: legs.reduce((sum, leg) => sum + leg.distance, 0),
            duration: legs.reduce((sum, leg) => sum + leg.duration, 0),
            legs,
            raw,
          }
        })
      },
      isochrone: async (lngLat, o = {}) => {
        const mode = o.mode ?? 'drive'
        // One request has one range type.
        const groups = await Promise.all([
          o.minutes?.length
            ? isolines(
                lngLat,
                mode,
                'time',
                o.minutes.map(minutes => minutes * 60),
                o,
              )
            : [],
          o.meters?.length ? isolines(lngLat, mode, 'distance', o.meters, o) : [],
        ])
        return groups.flat()
      },
      matrix: async (origins, destinations, o = {}) => {
        const point = (value: LngLatLike) => {
          const [lng, lat] = toLngLat(value)
          return { lat, lng }
        }
        const body = await matrix.post<HereMatrix>(
          '/v8/matrix',
          {
            origins: origins.map(point),
            destinations: destinations.map(point),
            // `world` selects the flexible mode: routes of each length, and a small matrix.
            regionDefinition: { type: 'world' },
            matrixAttributes: ['travelTimes', 'distances'],
            transportMode: MODES[o.mode ?? 'drive'],
          },
          { async: false },
          o,
        )
        const { numDestinations, travelTimes, distances, errorCodes } = body.matrix
        // Entry `k` is for origin `i` and destination `j`: `k = numDestinations * i + j`.
        const table = (values?: number[]) =>
          origins.map((_, i) =>
            destinations.map((_, j) => {
              const k = numDestinations * i + j
              return errorCodes?.[k] ? null : (values?.[k] ?? null)
            }),
          )
        return { durations: table(travelTimes), distances: table(distances), raw: body }
      },
    },
    staticMap: {
      url: o =>
        image.url(
          `/mia/v3/base/mc/center:${latLng(o.center)};zoom=${o.zoom}/${o.width}x${o.height}/png`,
          {
            style: o.style,
            scale: o.scale,
            overlay: o.markers?.length ? `point:${o.markers.map(latLng).join('|')}` : undefined,
          },
        ),
    },
  }
}
