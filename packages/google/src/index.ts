// Google Maps Platform web services. The request and response of each function is from these pages:
// Geocoding API: https://developers.google.com/maps/documentation/geocoding/requests-geocoding
//   https://developers.google.com/maps/documentation/geocoding/requests-reverse-geocoding
// Places API (New): https://developers.google.com/maps/documentation/places/web-service/text-search
//   https://developers.google.com/maps/documentation/places/web-service/nearby-search
//   https://developers.google.com/maps/documentation/places/web-service/place-details
//   https://developers.google.com/maps/documentation/places/web-service/reference/rest/v1/places
// Routes API: https://developers.google.com/maps/documentation/routes/compute_route_directions
//   https://developers.google.com/maps/documentation/routes/compute_route_matrix
//   https://developers.google.com/maps/documentation/routes/reference/rest/v2/TopLevel/computeRoutes
// Elevation API: https://developers.google.com/maps/documentation/elevation/requests-elevation
// Time Zone API: https://developers.google.com/maps/documentation/timezone/requests-timezone
// Maps Static API: https://developers.google.com/maps/documentation/maps-static/start
// Geolocation API: https://developers.google.com/maps/documentation/geolocation/requests-geolocation
// Terms: https://cloud.google.com/maps-platform/terms/maps-service-terms
import {
  pathSegment,
  createHttp,
  decodePolyline,
  MeridianError,
  ProviderError,
  toLngLat,
  type AdapterOptions,
  type Address,
  type LngLatLike,
  type Matrix,
  type Place,
  type Provider,
  type Route,
  type RouteLeg,
  type RouteStep,
  type TravelMode,
} from '@meridian-ts/core'

export interface GoogleOptions extends AdapterOptions {
  /** The Google Maps Platform API key. */
  apiKey?: string
}

interface LatLngLiteral {
  lat: number
  lng: number
}

interface GoogleLatLng {
  latitude: number
  longitude: number
}

interface GeocodeBounds {
  northeast: LatLngLiteral
  southwest: LatLngLiteral
}

interface GeocodeResult {
  place_id: string
  formatted_address: string
  types?: string[]
  address_components?: { long_name: string; short_name: string; types: string[] }[]
  geometry: { location: LatLngLiteral; bounds?: GeocodeBounds; viewport?: GeocodeBounds }
}

/** A `Place` of the Places API (New), with the fields of `PLACE_FIELDS`. */
interface GooglePlace {
  id: string
  displayName?: { text: string }
  formattedAddress?: string
  location: GoogleLatLng
  viewport?: { low: GoogleLatLng; high: GoogleLatLng }
  types?: string[]
  addressComponents?: { longText: string; shortText: string; types: string[] }[]
}

interface GoogleStep {
  distanceMeters?: number
  staticDuration?: string
  startLocation?: { latLng: GoogleLatLng }
  navigationInstruction?: { maneuver?: string; instructions?: string }
}

interface GoogleLeg {
  distanceMeters?: number
  duration?: string
  steps?: GoogleStep[]
}

interface GoogleRoute {
  distanceMeters?: number
  /** Seconds, with an `s` at the end: `165s`. */
  duration?: string
  polyline: { encodedPolyline: string }
  legs?: GoogleLeg[]
}

interface RouteMatrixElement {
  originIndex?: number
  destinationIndex?: number
  distanceMeters?: number
  duration?: string
  condition?: string
}

const PLACE_FIELDS = 'id,displayName,formattedAddress,location,viewport,types,addressComponents'
const PLACES_FIELDS = PLACE_FIELDS.split(',')
  .map(field => `places.${field}`)
  .join(',')
const ROUTE_FIELDS = [
  'routes.distanceMeters',
  'routes.duration',
  'routes.polyline.encodedPolyline',
  'routes.legs.distanceMeters',
  'routes.legs.duration',
  'routes.legs.steps.distanceMeters',
  'routes.legs.steps.staticDuration',
  'routes.legs.steps.startLocation',
  'routes.legs.steps.navigationInstruction',
].join(',')

const MODES: Record<TravelMode, string> = { drive: 'DRIVE', walk: 'WALK', bike: 'BICYCLE' }

/** `{lat},{lng}`: the coordinate form of the Maps web service parameters. */
const latLng = (value: LngLatLike) => {
  const [lng, lat] = toLngLat(value)
  return `${lat},${lng}`
}

/** The `LatLng` object of the Places API (New) and the Routes API. */
const point = (value: LngLatLike): GoogleLatLng => {
  const [longitude, latitude] = toLngLat(value)
  return { latitude, longitude }
}

const waypoint = (value: LngLatLike) => ({ location: { latLng: point(value) } })

/** `165s` gives 165. A value of zero is not in the JSON. */
const seconds = (duration?: string) => (duration ? Number.parseFloat(duration) : 0)

/** Changes the address components of the two APIs into a Meridian address. */
function toAddress(components: { long: string; short: string; types: string[] }[] = []): Address {
  const find = (...types: string[]) =>
    components.find(component => types.some(type => component.types.includes(type)))
  return {
    houseNumber: find('street_number')?.long,
    street: find('route')?.long,
    district: find('neighborhood', 'sublocality')?.long,
    city: (find('locality') ?? find('postal_town', 'sublocality'))?.long,
    county: find('administrative_area_level_2')?.long,
    region: find('administrative_area_level_1')?.long,
    regionCode: find('administrative_area_level_1')?.short,
    postcode: find('postal_code')?.long,
    country: find('country')?.long,
    countryCode: find('country')?.short.toUpperCase(),
  }
}

function fromGeocode(result: GeocodeResult): Place {
  const { location, bounds, viewport } = result.geometry
  const box = bounds ?? viewport
  const place: Place = {
    id: result.place_id,
    // A geocoding result has no name: use the first part of the address.
    name: result.formatted_address.split(',')[0]!,
    label: result.formatted_address,
    location: { lat: location.lat, lng: location.lng },
    address: toAddress(
      result.address_components?.map(c => ({
        long: c.long_name,
        short: c.short_name,
        types: c.types,
      })),
    ),
    raw: result,
  }
  if (box) {
    place.bbox = [box.southwest.lng, box.southwest.lat, box.northeast.lng, box.northeast.lat]
  }
  if (result.types) place.categories = result.types
  return place
}

function fromPlace(raw: GooglePlace): Place {
  const name = raw.displayName?.text ?? ''
  const place: Place = {
    id: raw.id,
    name,
    label: raw.formattedAddress ?? name,
    location: { lat: raw.location.latitude, lng: raw.location.longitude },
    address: toAddress(
      raw.addressComponents?.map(c => ({ long: c.longText, short: c.shortText, types: c.types })),
    ),
    raw,
  }
  if (raw.viewport) {
    const { low, high } = raw.viewport
    place.bbox = [low.longitude, low.latitude, high.longitude, high.latitude]
  }
  if (raw.types) place.categories = raw.types
  return place
}

function toStep(step: GoogleStep): RouteStep {
  const at = step.startLocation?.latLng
  const { maneuver, instructions } = step.navigationInstruction ?? {}
  return {
    instruction: instructions ?? '',
    distance: step.distanceMeters ?? 0,
    duration: seconds(step.staticDuration),
    ...(maneuver && { maneuver }),
    ...(at && { location: { lat: at.latitude, lng: at.longitude } }),
  }
}

const toLeg = (leg: GoogleLeg): RouteLeg => ({
  distance: leg.distanceMeters ?? 0,
  duration: seconds(leg.duration),
  steps: (leg.steps ?? []).map(toStep),
})

function toRoute(raw: GoogleRoute): Route {
  const distance = raw.distanceMeters ?? 0
  const duration = seconds(raw.duration)
  const legs = raw.legs?.map(toLeg)
  return {
    geometry: {
      type: 'LineString',
      coordinates: decodePolyline(raw.polyline.encodedPolyline, 5),
    },
    distance,
    duration,
    legs: legs?.length ? legs : [{ distance, duration, steps: [] }],
    raw,
  }
}

/** A table of `null`, with a row for each origin and a column for each destination. */
const emptyTable = (origins: number, destinations: number) =>
  Array.from({ length: origins }, () =>
    Array.from({ length: destinations }, (): number | null => null),
  )

function toMatrix(body: RouteMatrixElement[], origins: number, destinations: number): Matrix {
  const durations = emptyTable(origins, destinations)
  const distances = emptyTable(origins, destinations)
  // The elements are in no fixed sequence. An index of zero is not in the JSON.
  for (const element of body ?? []) {
    if (element.condition !== 'ROUTE_EXISTS') continue
    const i = element.originIndex ?? 0
    const j = element.destinationIndex ?? 0
    if (!durations[i] || j >= destinations) continue
    durations[i][j] = seconds(element.duration)
    distances[i]![j] = element.distanceMeters ?? 0
  }
  return { durations, distances, raw: body }
}

const inCountries = (places: Place[], countries?: string[]) => {
  const codes = countries?.map(code => code.toUpperCase())
  return codes?.length
    ? places.filter(place => codes.includes(place.address?.countryCode ?? ''))
    : places
}

/**
 * The Maps web services give HTTP 200 with a `status` for an error. `ZERO_RESULTS` is not an
 * error.
 */
function checkStatus<T extends { status: string; error_message?: string }>(body: T): T {
  if (body.status !== 'OK' && body.status !== 'ZERO_RESULTS') {
    throw new ProviderError(
      'google',
      200,
      body,
      `google responded with status ${body.status}${body.error_message ? `: ${body.error_message}` : ''}`,
    )
  }
  return body
}

/**
 * WARNING: the Google Maps Platform Service Specific Terms say that a customer "must not use
 * Google Maps Content" from the Geocoding API, the Places API, the Routes API or the Geolocation
 * API "in conjunction with a non-Google map". A MapLibre map is a non-Google map. The terms
 * permit the use of this content with no map. Read the current terms before you use this
 * adapter: https://cloud.google.com/maps-platform/terms/maps-service-terms
 *
 * The Google Maps Platform adapter: geocoding, places, routing, elevation, time zone, static map
 * images and IP location.
 *
 * There is no `geocoding.autocomplete`: a prediction of Places Autocomplete has no coordinates,
 * and a `Place` needs a location. There is no `routing.isochrone`: Google has no such service.
 */
export function google(options: GoogleOptions = {}): Provider {
  const { apiKey, ...adapter } = options
  // Google has one host for each group of services, and two procedures to send the key. With a
  // proxy `baseUrl`, the path identifies the service.
  const client = (defaultBaseUrl: string, key: { param: string } | { header: string }) =>
    createHttp({
      provider: 'google',
      defaultBaseUrl,
      key: { ...key, value: apiKey },
      options: adapter,
    })
  const maps = client('https://maps.googleapis.com', { param: 'key' })
  const places = client('https://places.googleapis.com', { header: 'X-Goog-Api-Key' })
  const routes = client('https://routes.googleapis.com', { header: 'X-Goog-Api-Key' })
  const geolocation = client('https://www.googleapis.com', { param: 'key' })

  const geocode = async (
    query: Record<string, string | undefined>,
    o: { limit?: number; language?: string; signal?: AbortSignal },
  ) => {
    const body = await maps.get<{ status: string; results: GeocodeResult[] }>(
      '/maps/api/geocode/json',
      { ...query, language: o.language },
      o,
    )
    return checkStatus(body).results.map(fromGeocode)
  }

  return {
    name: 'google',
    geocoding: {
      forward: async (query, o = {}) => {
        const found = await geocode(
          {
            address: query,
            // `bounds` and `components` are from the Geocoding API. `bounds` is a bias only.
            bounds: o.bbox && `${o.bbox[1]},${o.bbox[0]}|${o.bbox[3]},${o.bbox[2]}`,
            // Google applies two country filters as AND, so send the filter for one country only.
            components:
              o.countries?.length === 1 ? `country:${o.countries[0]!.toUpperCase()}` : undefined,
          },
          o,
        )
        // The API has no limit parameter and no proximity parameter.
        return inCountries(found, o.countries).slice(0, o.limit)
      },
      reverse: async (lngLat, o = {}) =>
        (await geocode({ latlng: latLng(lngLat) }, o)).slice(0, o.limit),
    },
    places: {
      search: async (text, o = {}) => {
        const body = await places.post<{ places?: GooglePlace[] }>(
          '/v1/places:searchText',
          {
            textQuery: text,
            pageSize: o.limit,
            languageCode: o.language,
            // Text Search accepts one type only.
            includedType: o.categories?.[0],
            // The largest radius that the API accepts is 50000 m.
            locationBias: o.proximity && {
              circle: { center: point(o.proximity), radius: 50000 },
            },
            locationRestriction: o.bbox && {
              rectangle: {
                low: { latitude: o.bbox[1], longitude: o.bbox[0] },
                high: { latitude: o.bbox[3], longitude: o.bbox[2] },
              },
            },
          },
          { fields: PLACES_FIELDS },
          o,
        )
        // Text Search has no country filter, so filter the results.
        return inCountries((body.places ?? []).map(fromPlace), o.countries)
      },
      nearby: async (lngLat, o = {}) => {
        const body = await places.post<{ places?: GooglePlace[] }>(
          '/v1/places:searchNearby',
          {
            includedTypes: o.categories,
            maxResultCount: o.limit,
            languageCode: o.language,
            // The API needs a radius. The default is 1000 m.
            locationRestriction: { circle: { center: point(lngLat), radius: o.radius ?? 1000 } },
          },
          { fields: PLACES_FIELDS },
          o,
        )
        return (body.places ?? []).map(fromPlace)
      },
      details: async (id, o = {}) =>
        fromPlace(
          await places.get<GooglePlace>(
            `/v1/places/${pathSegment(id)}`,
            { fields: PLACE_FIELDS, languageCode: o.language },
            o,
          ),
        ),
    },
    routing: {
      directions: async (waypoints, o = {}) => {
        if (waypoints.length < 2) throw new MeridianError('google: directions need 2 waypoints')
        const stops = waypoints.map(waypoint)
        const body = await routes.post<{ routes?: GoogleRoute[] }>(
          '/directions/v2:computeRoutes',
          {
            origin: stops[0],
            destination: stops.at(-1),
            intermediates: stops.length > 2 ? stops.slice(1, -1) : undefined,
            travelMode: MODES[o.mode ?? 'drive'],
            computeAlternativeRoutes: o.alternatives,
            languageCode: o.language,
          },
          { fields: ROUTE_FIELDS },
          o,
        )
        return (body.routes ?? []).map(toRoute)
      },
      matrix: async (origins, destinations, o = {}) => {
        const body = await routes.post<RouteMatrixElement[]>(
          '/distanceMatrix/v2:computeRouteMatrix',
          {
            origins: origins.map(origin => ({ waypoint: waypoint(origin) })),
            destinations: destinations.map(destination => ({ waypoint: waypoint(destination) })),
            travelMode: MODES[o.mode ?? 'drive'],
          },
          { fields: 'originIndex,destinationIndex,duration,distanceMeters,condition' },
          o,
        )
        return toMatrix(body, origins.length, destinations.length)
      },
    },
    elevation: {
      at: async (lngLats, o = {}) => {
        const body = await maps.get<{ status: string; results?: { elevation: number }[] }>(
          '/maps/api/elevation/json',
          { locations: lngLats.map(latLng).join('|') },
          o,
        )
        return (checkStatus(body).results ?? []).map(result => result.elevation)
      },
    },
    timezone: {
      at: async (lngLat, o = {}) => {
        const body = await maps.get<{ status: string; timeZoneId?: string }>(
          '/maps/api/timezone/json',
          // The API needs a time for the daylight saving offset. The zone id does not use it.
          { location: latLng(lngLat), timestamp: Math.floor(Date.now() / 1000) },
          o,
        )
        const zone = checkStatus(body).timeZoneId
        if (!zone) throw new ProviderError('google', 200, body, 'google gave no time zone')
        return zone
      },
    },
    staticMap: {
      url: o =>
        maps.url('/maps/api/staticmap', {
          center: latLng(o.center),
          zoom: o.zoom,
          size: `${o.width}x${o.height}`,
          scale: o.scale,
          // `roadmap`, `satellite`, `terrain` or `hybrid`.
          maptype: o.style,
          markers: o.markers?.length ? o.markers.map(latLng).join('|') : undefined,
        }),
    },
    ipLocation: {
      locate: async (o = {}) => {
        // With no cell tower and no WiFi data, the API uses the IP address of the request.
        const body = await geolocation.post<{ location: LatLngLiteral; accuracy: number }>(
          '/geolocation/v1/geolocate',
          { considerIp: true },
          undefined,
          o,
        )
        const { lat, lng } = body.location
        // The API gives a position and an accuracy only, so the label is the coordinates.
        const label = `${lat}, ${lng}`
        return { id: `ip:${lat},${lng}`, name: label, label, location: { lat, lng }, raw: body }
      },
    },
  }
}
