// ArcGIS location services REST APIs: https://developers.arcgis.com/rest/
// Geocoding: https://developers.arcgis.com/rest/geocode/find-address-candidates/
//   https://developers.arcgis.com/rest/geocode/reverse-geocode/
//   https://developers.arcgis.com/rest/geocode/suggest/ (not used: see `esri` below)
// Places: https://developers.arcgis.com/rest/places/near-point-get/
//   https://developers.arcgis.com/rest/places/within-extent-get/
//   https://developers.arcgis.com/rest/places/place-id-get/
// Routing: https://developers.arcgis.com/rest/routing/route-service-direct/
//   https://developers.arcgis.com/rest/routing/serviceArea-service-direct/
//   https://developers.arcgis.com/rest/routing/travelCostMatrix-service-direct/
//   https://developers.arcgis.com/rest/routing/service-requests/
// Elevation: https://developers.arcgis.com/rest/elevation/elevation-at-many-points-post/
// Polygon rings: https://developers.arcgis.com/rest/services-reference/enterprise/geometry-objects/
import {
  pathSegment,
  createHttp,
  MeridianError,
  ProviderError,
  toLngLat,
  type AdapterOptions,
  type CallOptions,
  type Http,
  type Isochrone,
  type LngLatLike,
  type Place,
  type Provider,
  type Query,
  type Route,
  type TravelMode,
} from '@meridian-ts/core'
import { WALKING_TIME } from './travel-mode'

export interface EsriOptions extends AdapterOptions {
  /** An ArcGIS API key or access token. */
  apiKey: string
}

/** The fields of a geocode result. `findAddressCandidates` and `reverseGeocode` use them. */
interface EsriAttributes {
  MatchID?: string
  LongLabel?: string
  ShortLabel?: string
  Match_addr?: string
  PlaceName?: string
  Type?: string
  AddNum?: string
  /** `findAddressCandidates`: the street address, with the number. */
  StAddr?: string
  /** `reverseGeocode`: the street address, with the number. */
  Address?: string
  Nbrhd?: string
  Neighborhood?: string
  District?: string
  City?: string
  Subregion?: string
  Region?: string
  RegionAbbr?: string
  Postal?: string
  CntryName?: string
}

interface EsriPoint {
  x: number
  y: number
}

interface EsriCandidate {
  address: string
  location: EsriPoint
  attributes: EsriAttributes
  extent?: { xmin: number; ymin: number; xmax: number; ymax: number }
}

interface EsriPlace {
  placeId: string
  name?: string
  location?: EsriPoint
  categories?: { label: string }[]
  /** Metres. Only `near-point` gives it. */
  distance?: number
  /** Only `/places/{placeId}` gives it. A part with no data is `null` or `{}`. */
  address?: Record<string, unknown>
}

interface EsriRouteResponse {
  routes?: {
    features: {
      attributes: { Total_Kilometers?: number }
      geometry: { paths: [number, number][][] }
    }[]
  }
  directions?: {
    /** `totalLength` uses `directionsLengthUnits`. `totalTime` is minutes. */
    summary: { totalLength: number; totalTime: number }
    features: {
      attributes: { length: number; time: number; text: string; maneuverType?: string }
    }[]
  }[]
}

interface EsriServiceAreaResponse {
  saPolygons?: {
    features: { attributes: { ToBreak: number }; geometry: { rings: number[][][] } }[]
  }
}

interface EsriMatrixResponse {
  odCostMatrix: { costAttributeNames: string[] } & Record<string, unknown>
}

/** ArcGIS gives `""`, `null` or `{}` for a field with no data. */
const text = (value: unknown) =>
  typeof value === 'number' ? String(value) : typeof value === 'string' && value ? value : undefined

const lngLat = (value: LngLatLike) => toLngLat(value).join(',')

/** The first value of `values` that has data. */
const firstText = (...values: unknown[]) => values.map(text).find(Boolean)

interface GeocodeInput {
  attributes: EsriAttributes
  point: EsriPoint
  raw: unknown
  matched?: string
  extent?: EsriCandidate['extent']
}

/** The street without its number, which is usually first or last. */
function withoutNumber(street: string, number: string): string {
  // `replace` removes the first match, and a street name can have the same digits.
  if (street.endsWith(` ${number}`) && !street.startsWith(`${number} `)) {
    return street.slice(0, -number.length).trim()
  }
  return street.replace(number, '').trim()
}

function geocodeAddress(a: EsriAttributes): Place['address'] {
  const number = text(a.AddNum)
  const street = firstText(a.StAddr, a.Address)
  return {
    houseNumber: number,
    street: text(number && street ? withoutNumber(street, number) : street),
    district: firstText(a.Nbrhd, a.Neighborhood, a.District),
    city: text(a.City),
    county: text(a.Subregion),
    region: text(a.Region),
    regionCode: text(a.RegionAbbr),
    postcode: text(a.Postal),
    // The service gives an alpha-3 country code, so `countryCode` has no value.
    country: text(a.CntryName),
  }
}

function fromGeocode({ attributes: a, point, raw, matched, extent }: GeocodeInput): Place {
  const fallback = `${point.x},${point.y}`
  const label = text(a.LongLabel) ?? matched ?? text(a.Match_addr) ?? fallback
  const place: Place = {
    id: text(a.MatchID) ?? fallback,
    name: firstText(a.PlaceName, a.ShortLabel) ?? label,
    label,
    location: { lat: point.y, lng: point.x },
    address: geocodeAddress(a),
    raw,
  }
  if (extent) place.bbox = [extent.xmin, extent.ymin, extent.xmax, extent.ymax]
  if (text(a.Type)) place.categories = [a.Type!]
  return place
}

const alpha2 = (country: string | undefined) =>
  country && /^[A-Za-z]{2}$/.test(country) ? country.toUpperCase() : undefined

function placeAddress(a: Record<string, unknown>): Place['address'] {
  return {
    street: text(a.streetAddress),
    city: text(a.locality),
    region: text(a.region),
    postcode: text(a.postcode),
    countryCode: alpha2(text(a.country)),
  }
}

function fromPlace(item: EsriPlace, raw: unknown): Place {
  if (!item.location)
    throw new ProviderError('esri', 200, raw, 'esri gave a place with no location')
  const a = item.address ?? {}
  const name = item.name ?? ''
  const place: Place = {
    id: item.placeId,
    name,
    label:
      [name, a.streetAddress, a.locality, a.region, a.postcode]
        .map(text)
        .filter(Boolean)
        .join(', ') || item.placeId,
    location: { lat: item.location.y, lng: item.location.x },
    raw,
  }
  if (item.address) place.address = placeAddress(a)
  if (item.categories) place.categories = item.categories.map(category => category.label)
  if (item.distance !== undefined) place.distance = item.distance
  return place
}

// A ring is clockwise when its signed area is negative.
const isClockwise = (ring: number[][]) =>
  ring.reduce((area, [x, y], i) => {
    const [nextX, nextY] = ring[(i + 1) % ring.length]!
    return area + (x! * nextY! - nextX! * y!)
  }, 0) < 0

/** In an ArcGIS polygon, a clockwise ring is an exterior ring. The rings after it are its holes. */
function toGeometry(rings: number[][][]): Isochrone['geometry'] {
  const polygons: number[][][][] = []
  for (const ring of rings) {
    if (polygons.length === 0 || isClockwise(ring)) polygons.push([ring])
    else polygons.at(-1)!.push(ring)
  }
  return polygons.length === 1
    ? { type: 'Polygon', coordinates: polygons[0]! }
    : { type: 'MultiPolygon', coordinates: polygons }
}

// The documentation gives travel modes for a car, a truck and a pedestrian only.
function travelMode(mode: TravelMode = 'drive'): string | undefined {
  if (mode === 'bike') throw new MeridianError('esri has no travel mode for "bike"')
  return mode === 'walk' ? JSON.stringify(WALKING_TIME) : undefined
}

/**
 * The ArcGIS location services adapter: geocoding, places, routing and elevation.
 *
 * It has no `geocoding.autocomplete`. The `suggest` operation gives text and a `magicKey`, but
 * no position: one more billed `findAddressCandidates` request for each suggestion gives it.
 *
 * With a proxy `baseUrl`, each service keeps a path prefix: `/geocode`, `/places`, `/route` and
 * `/elevation`.
 */
export function esri(options: EsriOptions): Provider {
  const { apiKey, baseUrl, fetch } = options
  const client = (
    service: string,
    defaultBaseUrl: string,
    key: { param: string } | { header: string; prefix: string } = { param: 'token' },
  ) =>
    createHttp({
      provider: 'esri',
      defaultBaseUrl,
      key: { value: apiKey, ...key },
      options: {
        fetch,
        ...(baseUrl !== undefined && { baseUrl: `${baseUrl.replace(/\/+$/, '')}/${service}` }),
      },
    })
  const geocode = client(
    'geocode',
    'https://geocode-api.arcgis.com/arcgis/rest/services/World/GeocodeServer',
  )
  const places = client(
    'places',
    'https://places-api.arcgis.com/arcgis/rest/services/places-service/v1',
  )
  const route = client('route', 'https://route-api.arcgis.com/arcgis/rest/services/World')
  // The elevation request is a POST, and its `token` body parameter is deprecated.
  const elevation = client(
    'elevation',
    'https://elevation-api.arcgis.com/arcgis/rest/services/elevation-service/v1',
    { header: 'X-Esri-Authorization', prefix: 'Bearer ' },
  )

  /** ArcGIS can give HTTP 200 with `{ error: { code } }`. This changes it into an error. */
  const checked = <T>(body: T): T => {
    const failure = (body as { error?: { code?: unknown } } | null)?.error
    if (failure) throw new ProviderError('esri', Number(failure.code) || 0, body)
    return body
  }
  const get = async <T>(http: Http, path: string, query: Query, call: CallOptions) =>
    checked(await http.get<T>(path, { f: 'json', ...query }, { signal: call.signal }))

  const placeList = async (path: string, query: Query, call: CallOptions) =>
    ((await get<{ results?: EsriPlace[] }>(places, path, query, call)).results ?? []).map(item =>
      fromPlace(item, item),
    )

  return {
    name: 'esri',
    geocoding: {
      forward: async (query, o = {}) => {
        const body = await get<{ candidates?: EsriCandidate[] }>(
          geocode,
          '/findAddressCandidates',
          {
            SingleLine: query,
            maxLocations: o.limit,
            langCode: o.language,
            location: o.proximity && lngLat(o.proximity),
            searchExtent: o.bbox?.join(','),
            // The documentation of this parameter names the three-character codes.
            sourceCountry: o.countries?.join(','),
            outFields: '*',
          },
          o,
        )
        return (body.candidates ?? []).map(candidate =>
          fromGeocode({
            attributes: candidate.attributes,
            point: candidate.location,
            raw: candidate,
            matched: candidate.address,
            extent: candidate.extent,
          }),
        )
      },
      // The service gives one address for a point, so `limit` has no effect.
      reverse: async (point, o = {}) => {
        const body = await get<{ address?: EsriAttributes; location?: EsriPoint }>(
          geocode,
          '/reverseGeocode',
          { location: lngLat(point), langCode: o.language },
          o,
        )
        return body.address && body.location
          ? [fromGeocode({ attributes: body.address, point: body.location, raw: body })]
          : []
      },
    },
    places: {
      // The Places service has no language parameter, so `language` has no effect.
      search: async (searchText, o = {}) => {
        const common = { searchText, categoryIds: o.categories?.join(','), pageSize: o.limit }
        if (o.bbox) {
          const [xmin, ymin, xmax, ymax] = o.bbox
          return placeList('/places/within-extent', { xmin, ymin, xmax, ymax, ...common }, o)
        }
        if (!o.proximity) {
          throw new MeridianError('esri places.search needs `proximity` or `bbox`')
        }
        const [x, y] = toLngLat(o.proximity)
        return placeList('/places/near-point', { x, y, ...common }, o)
      },
      nearby: (point, o = {}) => {
        const [x, y] = toLngLat(point)
        return placeList(
          '/places/near-point',
          { x, y, radius: o.radius, categoryIds: o.categories?.join(','), pageSize: o.limit },
          o,
        )
      },
      details: async (id, o = {}) => {
        const body = await get<{ placeDetails: EsriPlace }>(
          places,
          `/places/${pathSegment(id)}`,
          { requestedFields: 'name,categories,address,location' },
          o,
        )
        return fromPlace(body.placeDetails, body)
      },
    },
    routing: {
      // The service gives one route for a list of stops, so `alternatives` has no effect.
      directions: async (waypoints, o = {}) => {
        const body = await get<EsriRouteResponse>(
          route,
          '/Route/NAServer/Route_World/solve',
          {
            stops: waypoints.map(lngLat).join(';'),
            travelMode: travelMode(o.mode),
            returnDirections: true,
            directionsLanguage: o.language,
            directionsLengthUnits: 'esriNAUMeters',
          },
          o,
        )
        return (body.routes?.features ?? []).map((feature, index): Route => {
          const directions = body.directions?.[index]
          const steps = (directions?.features ?? []).map(({ attributes }) => ({
            instruction: attributes.text,
            distance: attributes.length,
            duration: attributes.time * 60,
            maneuver: attributes.maneuverType,
          }))
          const kilometres = feature.attributes.Total_Kilometers
          const distance =
            kilometres !== undefined ? kilometres * 1000 : (directions?.summary.totalLength ?? 0)
          const duration = (directions?.summary.totalTime ?? 0) * 60
          return {
            geometry: { type: 'LineString', coordinates: feature.geometry.paths.flat() },
            distance,
            duration,
            // The directions are one list for the full route, so the route has one leg.
            legs: [{ distance, duration, steps }],
            raw: { route: feature, directions },
          }
        })
      },
      isochrone: async (point, o = {}) => {
        const mode = travelMode(o.mode)
        const byTime = Boolean(o.minutes?.length)
        if (!byTime && !o.meters?.length) {
          throw new MeridianError('esri routing.isochrone needs `minutes` or `meters`')
        }
        // The walking travel mode of this adapter has a time impedance only.
        if (!byTime && mode) {
          throw new MeridianError('esri routing.isochrone has no `meters` for the mode "walk"')
        }
        const body = await get<EsriServiceAreaResponse>(
          route,
          '/ServiceAreas/NAServer/ServiceArea_World/solveServiceArea',
          {
            facilities: lngLat(point),
            // The unit of the breaks is the unit of the impedance: minutes, or kilometres.
            defaultBreaks: (byTime ? o.minutes! : o.meters!.map(metres => metres / 1000)).join(','),
            impedanceAttributeName: byTime ? undefined : 'Kilometers',
            travelMode: mode,
            // Each polygon is the full area from the point, and not a ring between two breaks.
            splitPolygonsAtBreaks: false,
          },
          o,
        )
        return (body.saPolygons?.features ?? []).map((feature): Isochrone => ({
          type: 'Feature',
          geometry: toGeometry(feature.geometry.rings),
          properties: byTime
            ? { value: feature.attributes.ToBreak, metric: 'time' }
            : { value: feature.attributes.ToBreak * 1000, metric: 'distance' },
        }))
      },
      matrix: async (origins, destinations, o = {}) => {
        const features = (points: LngLatLike[]) =>
          JSON.stringify({
            features: points.map((point, index) => {
              const [x, y] = toLngLat(point)
              return { geometry: { x, y }, attributes: { ObjectID: index + 1 } }
            }),
          })
        const body = await get<EsriMatrixResponse>(
          route,
          '/OriginDestinationCostMatrix/NAServer/OriginDestinationCostMatrix_World/solveODCostMatrix',
          {
            origins: features(origins),
            destinations: features(destinations),
            travelMode: travelMode(o.mode),
            outputType: 'esriNAODOutputSparseMatrix',
          },
          o,
        )
        // Each cost list has the order of `costAttributeNames`: the impedance (minutes), then
        // the accumulated `Miles` and `Kilometers`.
        const names = body.odCostMatrix.costAttributeNames
        const time = names.findIndex(name => name !== 'Miles' && name !== 'Kilometers')
        const kilometres = names.indexOf('Kilometers')
        const table = (index: number, factor: number) =>
          origins.map((_, i) => {
            const row = (body.odCostMatrix[String(i + 1)] ?? {}) as Record<string, number[]>
            return destinations.map((_, j) => {
              const cost = row[String(j + 1)]?.[index]
              return cost === undefined ? null : cost * factor
            })
          })
        return { durations: table(time, 60), distances: table(kilometres, 1000), raw: body }
      },
    },
    elevation: {
      at: async (points, o = {}) => {
        const body = checked(
          await elevation.post<{ result: { points: { z: number }[] } }>(
            '/elevation/at-many-points',
            { f: 'json', coordinates: points.map(toLngLat) },
            undefined,
            { signal: o.signal },
          ),
        )
        return body.result.points.map(point => point.z)
      },
    },
  }
}

export { esriWayback, type EsriWaybackOptions } from './wayback'
