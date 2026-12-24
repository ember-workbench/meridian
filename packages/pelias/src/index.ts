// Pelias API: https://github.com/pelias/documentation
// Endpoints: …/search.md, …/autocomplete.md, …/reverse.md, …/place.md
// Response: …/response.md. Language: …/language-codes.md
import {
  createHttp,
  MeridianError,
  toLngLat,
  type AdapterOptions,
  type Address,
  type GeocodeOptions,
  type Geocoding,
  type Http,
  type Place,
  type Places,
  type Provider,
  type Query,
} from '@meridian-ts/core'

export interface PeliasOptions extends AdapterOptions {
  /** The root URL of the Pelias server. The default is the hosted server of Geocode Earth. */
  url?: string
  /** The key of a hosted server. Your own server needs no key. */
  apiKey?: string
}

/** One GeoJSON feature of a Pelias response. */
export interface PeliasFeature {
  geometry: { coordinates: number[] }
  /** `[west, south, east, north]` */
  bbox?: number[]
  properties: {
    gid: string
    name?: string
    label?: string
    housenumber?: string
    street?: string
    neighbourhood?: string
    borough?: string
    locality?: string
    county?: string
    region?: string
    region_a?: string
    postalcode?: string
    country?: string
    /** ISO alpha-2. The Stadia Maps documentation has it; the Pelias documentation does not. */
    country_code?: string
    /** Kilometers from the query point. Only `/reverse` gives it. */
    distance?: number
  }
}

interface PeliasResponse {
  features: PeliasFeature[]
}

type PeliasProperties = PeliasFeature['properties']

/** The short name and the full line. Each one replaces the other when the feature has only one. */
function placeText(p: PeliasProperties): Pick<Place, 'name' | 'label'> {
  return { name: p.name ?? p.label ?? '', label: p.label ?? p.name ?? '' }
}

function placeAddress(p: PeliasProperties): Address {
  return {
    houseNumber: p.housenumber,
    street: p.street,
    district: p.neighbourhood ?? p.borough,
    city: p.locality,
    county: p.county,
    region: p.region,
    regionCode: p.region_a,
    postcode: p.postalcode,
    country: p.country,
    countryCode: p.country_code?.toUpperCase(),
  }
}

/** Changes one Pelias feature into a Meridian `Place`. */
export function toPlace(feature: PeliasFeature): Place {
  const p = feature.properties
  const [lng, lat] = feature.geometry.coordinates as [number, number]
  const place: Place = {
    id: p.gid,
    ...placeText(p),
    location: { lat, lng },
    address: placeAddress(p),
    raw: feature,
  }
  if (feature.bbox?.length === 4) place.bbox = feature.bbox as [number, number, number, number]
  if (p.distance !== undefined) place.distance = Math.round(p.distance * 1000)
  return place
}

/**
 * The geocoding and place functions of a Pelias server. `prefix` is the path of the API on the
 * server: Stadia Maps hosts Pelias at `/geocoding/v1`.
 *
 * The documentation has no category filter, so the place functions ignore `categories`. They
 * search only the `venue` layer.
 */
export function peliasGeocoding(
  http: Http,
  prefix = '/v1',
): { geocoding: Geocoding; places: Places } {
  const list = async (path: string, query: Query, signal?: AbortSignal): Promise<Place[]> => {
    const body = await http.get<PeliasResponse>(prefix + path, query, { signal })
    return body.features.map(toPlace)
  }

  const textQuery = (text: string, o: GeocodeOptions): Query => {
    const [lon, lat] = o.proximity ? toLngLat(o.proximity) : []
    const [west, south, east, north] = o.bbox ?? []
    return {
      text,
      size: o.limit,
      lang: o.language,
      'focus.point.lat': lat,
      'focus.point.lon': lon,
      'boundary.rect.min_lon': west,
      'boundary.rect.min_lat': south,
      'boundary.rect.max_lon': east,
      'boundary.rect.max_lat': north,
      'boundary.country': o.countries?.join(','),
    }
  }

  return {
    geocoding: {
      forward: (query, o = {}) => list('/search', textQuery(query, o), o.signal),
      autocomplete: (text, o = {}) => list('/autocomplete', textQuery(text, o), o.signal),
      reverse: (lngLat, o = {}) => {
        const [lon, lat] = toLngLat(lngLat)
        return list(
          '/reverse',
          { 'point.lat': lat, 'point.lon': lon, size: o.limit, lang: o.language },
          o.signal,
        )
      },
    },
    places: {
      search: (text, o = {}) =>
        list('/search', { ...textQuery(text, o), layers: 'venue' }, o.signal),
      nearby: (lngLat, o = {}) => {
        const [lon, lat] = toLngLat(lngLat)
        return list(
          '/reverse',
          {
            'point.lat': lat,
            'point.lon': lon,
            // Kilometers. The documentation says that the server permits 5 km at most.
            'boundary.circle.radius': o.radius === undefined ? undefined : o.radius / 1000,
            layers: 'venue',
            size: o.limit,
            lang: o.language,
          },
          o.signal,
        )
      },
      details: async (id, o = {}) => {
        const [place] = await list('/place', { ids: id, lang: o.language }, o.signal)
        // The server gives an empty list, not an error, for an id that it cannot find.
        if (!place) throw new MeridianError(`no place has the id ${id}`)
        return place
      },
    },
  }
}

/**
 * The Pelias adapter: forward geocoding, reverse geocoding, autocomplete, and the search and
 * lookup of places (the `venue` layer).
 */
export function pelias(options: PeliasOptions = {}): Provider {
  const http = createHttp({
    provider: 'pelias',
    defaultBaseUrl: options.url ?? 'https://api.geocode.earth',
    key: { param: 'api_key', value: options.apiKey },
    options,
  })
  return { name: 'pelias', ...peliasGeocoding(http) }
}
