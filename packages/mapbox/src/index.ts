// Mapbox web services APIs. The request and the response of each function come from these pages:
// Geocoding v6: https://docs.mapbox.com/api/search/geocoding/
// Search Box: https://docs.mapbox.com/api/search/search-box/
// Directions v5: https://docs.mapbox.com/api/navigation/directions/
// Isochrone v1: https://docs.mapbox.com/api/navigation/isochrone/
// Matrix v1: https://docs.mapbox.com/api/navigation/matrix/
// Static Images: https://docs.mapbox.com/api/maps/static-images/
import {
  stylePath,
  pathSegment,
  createHttp,
  MeridianError,
  ProviderError,
  toLngLat,
  type AdapterOptions,
  type Address,
  type BBox,
  type GeocodeOptions,
  type Isochrone,
  type LineString,
  type LngLatLike,
  type Place,
  type Provider,
  type Query,
  type TravelMode,
} from '@meridian-ts/core'

export interface MapboxOptions extends AdapterOptions {
  /** The Mapbox access token. Omit it when `baseUrl` is your proxy. */
  accessToken?: string
}

interface MapboxContextItem {
  name?: string
  country_code?: string
  region_code_full?: string
  address_number?: string
  street_name?: string
}

type MapboxContext = Record<string, MapboxContextItem | undefined>

/** A feature of the Geocoding API and of the Search Box API. The two have the same fields. */
interface MapboxFeature {
  geometry: { coordinates: [number, number] }
  properties: {
    mapbox_id: string
    feature_type?: string
    name: string
    place_formatted?: string
    full_address?: string
    bbox?: BBox
    context?: MapboxContext
    poi_category_ids?: string[]
    /** Metres from the `proximity` point. */
    distance?: number
  }
}

interface MapboxFeatures {
  features: MapboxFeature[]
}

interface MapboxStep {
  distance: number
  duration: number
  maneuver: { type: string; modifier?: string; instruction: string; location: [number, number] }
}

interface MapboxRoute {
  distance: number
  duration: number
  geometry: LineString
  legs: { distance: number; duration: number; steps: MapboxStep[] }[]
}

interface MapboxIsochrones {
  features: {
    geometry: Isochrone['geometry']
    properties: { contour: number; metric?: 'time' | 'distance' }
  }[]
}

interface MapboxMatrix {
  durations: (number | null)[][]
  distances: (number | null)[][]
}

const PROFILES: Record<TravelMode, string> = {
  drive: 'mapbox/driving',
  walk: 'mapbox/walking',
  bike: 'mapbox/cycling',
}

const pair = (lngLat: LngLatLike) => toLngLat(lngLat).join(',')

function placeAddress(c: MapboxContext): Address {
  return {
    houseNumber: c.address?.address_number,
    street: c.address?.street_name ?? c.street?.name,
    district: c.neighborhood?.name ?? c.locality?.name,
    city: c.place?.name,
    // A Mapbox `district` is larger than a city, for example "Salt Lake County".
    county: c.district?.name,
    region: c.region?.name,
    regionCode: c.region?.region_code_full,
    postcode: c.postcode?.name,
    country: c.country?.name,
    countryCode: c.country?.country_code?.toUpperCase(),
  }
}

/** The categories of a place of interest, else the type of the feature. */
function placeCategories(p: MapboxFeature['properties']): string[] | undefined {
  return p.poi_category_ids ?? (p.feature_type ? [p.feature_type] : undefined)
}

function toPlace(feature: MapboxFeature): Place {
  const p = feature.properties
  const [lng, lat] = feature.geometry.coordinates
  const place: Place = {
    id: p.mapbox_id,
    name: p.name,
    label: p.full_address ?? [p.name, p.place_formatted].filter(Boolean).join(', '),
    location: { lat, lng },
    address: placeAddress(p.context ?? {}),
    raw: feature,
  }
  if (p.bbox) place.bbox = p.bbox
  const categories = placeCategories(p)
  if (categories) place.categories = categories
  if (p.distance !== undefined) place.distance = p.distance
  return place
}

/**
 * The Mapbox adapter: geocoding, place search, routing and static maps.
 *
 * It has no `elevation`: Mapbox has no endpoint that gives the elevation of a point. The
 * Tilequery API gives only the contour lines of the terrain tileset.
 */
export function mapbox(options: MapboxOptions = {}): Provider {
  const http = createHttp({
    provider: 'mapbox',
    defaultBaseUrl: 'https://api.mapbox.com',
    key: { param: 'access_token', value: options.accessToken },
    options,
  })

  const places = async (path: string, query: Query, o: GeocodeOptions): Promise<Place[]> => {
    const body = await http.get<MapboxFeatures>(path, query, o)
    return body.features.map(toPlace)
  }

  const filters = (o: GeocodeOptions): Query => ({
    limit: o.limit,
    language: o.language,
    proximity: o.proximity && pair(o.proximity),
    bbox: o.bbox?.join(','),
    country: o.countries?.join(','),
  })

  const geocode =
    (autocomplete: boolean) =>
    (query: string, o: GeocodeOptions = {}) =>
      places('/search/geocode/v6/forward', { q: query, autocomplete, ...filters(o) }, o)

  return {
    name: 'mapbox',
    geocoding: {
      forward: geocode(false),
      autocomplete: geocode(true),
      reverse: async (lngLat, o = {}) => {
        const [longitude, latitude] = toLngLat(lngLat)
        const query = { longitude, latitude, language: o.language }
        // Mapbox accepts a `limit` larger than 1 only with one `types` value, so the adapter
        // applies the limit to the results.
        return (await places('/search/geocode/v6/reverse', query, o)).slice(0, o.limit)
      },
    },
    places: {
      search: (text, o = {}) =>
        places(
          '/search/searchbox/v1/forward',
          { q: text, ...filters(o), poi_category: o.categories?.join(',') },
          o,
        ),
      nearby: async (lngLat, o = {}) => {
        const [longitude, latitude] = toLngLat(lngLat)
        const { limit, language } = o
        const [category, ...more] = o.categories ?? []
        if (more.length > 0) {
          throw new MeridianError('mapbox: places.nearby accepts only one category')
        }
        if (category === undefined) {
          // Without a category, the reverse lookup gives the places around the point.
          const query = { longitude, latitude, types: 'poi', limit, language }
          return places('/search/searchbox/v1/reverse', query, o)
        }
        return places(
          `/search/searchbox/v1/category/${pathSegment(category)}`,
          {
            proximity: `${longitude},${latitude}`,
            // Mapbox accepts the radius in degrees. One degree of latitude is 111 320 m.
            radius: o.radius && o.radius / 111_320,
            limit,
            language,
          },
          o,
        )
      },
      details: async (id, o = {}) => {
        const body = await http.get<MapboxFeatures>(
          `/search/searchbox/v1/retrieve/${pathSegment(id)}`,
          // Mapbox makes `session_token` mandatory here. The adapter has no session, so each
          // request is a new session.
          { session_token: crypto.randomUUID(), language: o.language },
          o,
        )
        const feature = body.features[0]
        if (!feature) throw new ProviderError('mapbox', 404, body, `mapbox has no place ${id}`)
        return toPlace(feature)
      },
    },
    routing: {
      directions: async (waypoints, o = {}) => {
        const body = await http.get<{ routes: MapboxRoute[] }>(
          `/directions/v5/${PROFILES[o.mode ?? 'drive']}/${waypoints.map(pair).join(';')}`,
          {
            geometries: 'geojson',
            steps: true,
            overview: 'full',
            alternatives: o.alternatives,
            language: o.language,
          },
          o,
        )
        return body.routes.map(route => ({
          geometry: route.geometry,
          distance: route.distance,
          duration: route.duration,
          legs: route.legs.map(leg => ({
            distance: leg.distance,
            duration: leg.duration,
            steps: leg.steps.map(({ distance, duration, maneuver }) => ({
              instruction: maneuver.instruction,
              distance,
              duration,
              location: { lat: maneuver.location[1], lng: maneuver.location[0] },
              maneuver: [maneuver.type, maneuver.modifier].filter(Boolean).join(' '),
            })),
          })),
          raw: route,
        }))
      },
      isochrone: async (lngLat, o = {}) => {
        // Mapbox accepts the contours only in increasing order.
        const increasing = (values: number[]) => [...values].sort((a, b) => a - b).join(',')
        // Mapbox accepts minutes or metres in one request, not the two.
        const queries: Query[] = []
        if (o.minutes?.length) queries.push({ contours_minutes: increasing(o.minutes) })
        if (o.meters?.length) queries.push({ contours_meters: increasing(o.meters) })
        if (queries.length === 0) {
          throw new MeridianError('mapbox: routing.isochrone needs `minutes` or `meters`')
        }
        const path = `/isochrone/v1/${PROFILES[o.mode ?? 'drive']}/${pair(lngLat)}`
        const bodies = await Promise.all(
          queries.map(query =>
            http.get<MapboxIsochrones>(path, { ...query, polygons: true }, o).then(body =>
              body.features.map((feature): Isochrone => ({
                type: 'Feature',
                geometry: feature.geometry,
                properties: {
                  value: feature.properties.contour,
                  metric:
                    feature.properties.metric ?? (query.contours_meters ? 'distance' : 'time'),
                },
              })),
            ),
          ),
        )
        return bodies.flat()
      },
      matrix: async (origins, destinations, o = {}) => {
        const indexes = (count: number, start: number) =>
          Array.from({ length: count }, (_, index) => start + index).join(';')
        const body = await http.get<MapboxMatrix>(
          `/directions-matrix/v1/${PROFILES[o.mode ?? 'drive']}/${[...origins, ...destinations]
            .map(pair)
            .join(';')}`,
          {
            annotations: 'duration,distance',
            sources: indexes(origins.length, 0),
            destinations: indexes(destinations.length, origins.length),
          },
          o,
        )
        return { durations: body.durations, distances: body.distances, raw: body }
      },
    },
    staticMap: {
      url: o => {
        const pins = o.markers?.map(marker => `pin-s(${pair(marker)})`).join(',')
        const overlay = pins ? `${pins}/` : ''
        const size = `${o.width}x${o.height}${o.scale === 2 ? '@2x' : ''}`
        const style = stylePath(o.style ?? 'mapbox/streets-v12')
        return http.url(`/styles/v1/${style}/static/${overlay}${pair(o.center)},${o.zoom}/${size}`)
      },
    },
  }
}
