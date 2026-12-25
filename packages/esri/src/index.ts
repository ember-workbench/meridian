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
  type IsochroneOptions,
  type LngLatLike,
  type Provider,
  type Query,
  type Route,
  type TravelMode,
} from '@meridian-ts/core'
import {
  fromGeocode,
  fromPlace,
  type EsriAttributes,
  type EsriCandidate,
  type EsriPlace,
  type EsriPoint,
} from './place'
import { WALKING_TIME } from './travel-mode'

export interface EsriOptions extends AdapterOptions {
  /** An ArcGIS API key or access token. */
  apiKey: string
}

interface EsriRoute {
  attributes: { Total_Kilometers?: number }
  geometry: { paths: [number, number][][] }
}

interface EsriDirections {
  /** `totalLength` uses `directionsLengthUnits`. `totalTime` is minutes. */
  summary: { totalLength: number; totalTime: number }
  features: {
    attributes: { length: number; time: number; text: string; maneuverType?: string }
  }[]
}

interface EsriRouteResponse {
  routes?: { features: EsriRoute[] }
  directions?: EsriDirections[]
}

interface EsriServiceArea {
  attributes: { ToBreak: number }
  geometry: { rings: number[][][] }
}

interface EsriServiceAreaResponse {
  saPolygons?: { features: EsriServiceArea[] }
}

interface EsriMatrixResponse {
  odCostMatrix: { costAttributeNames: string[] } & Record<string, unknown>
}

const lngLat = (value: LngLatLike) => toLngLat(value).join(',')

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

function toRoute(feature: EsriRoute, directions: EsriDirections | undefined): Route {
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
}

/** `true` for an isochrone by minutes, which have priority, and `false` for one by metres. */
function isByTime({ minutes, meters }: IsochroneOptions, mode: string | undefined): boolean {
  if (minutes?.length) return true
  if (!meters?.length) {
    throw new MeridianError('esri routing.isochrone needs `minutes` or `meters`')
  }
  // The walking travel mode of this adapter has a time impedance only.
  if (mode) throw new MeridianError('esri routing.isochrone has no `meters` for the mode "walk"')
  return false
}

const toIsochrone = ({ attributes, geometry }: EsriServiceArea, byTime: boolean): Isochrone => ({
  type: 'Feature',
  geometry: toGeometry(geometry.rings),
  properties: byTime
    ? { value: attributes.ToBreak, metric: 'time' }
    : { value: attributes.ToBreak * 1000, metric: 'distance' },
})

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
        return (body.routes?.features ?? []).map((feature, index) =>
          toRoute(feature, body.directions?.[index]),
        )
      },
      isochrone: async (point, o = {}) => {
        const mode = travelMode(o.mode)
        const byTime = isByTime(o, mode)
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
        return (body.saPolygons?.features ?? []).map(feature => toIsochrone(feature, byTime))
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
