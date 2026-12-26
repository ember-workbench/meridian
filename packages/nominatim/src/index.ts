// Nominatim API: https://nominatim.org/release-docs/latest/api/Search/ and …/api/Reverse/
// Usage policy of the public server: https://operations.osmfoundation.org/policies/nominatim/
import {
  createHttp,
  toLngLat,
  type AdapterOptions,
  type Place,
  type Provider,
} from '@meridian-ts/core'

export interface NominatimOptions extends AdapterOptions {
  /** The public server asks for a contact address in each request. */
  email?: string
}

interface NominatimResult {
  osm_type?: string
  osm_id?: number
  place_id: number
  lat: string
  lon: string
  category?: string
  type?: string
  name?: string
  display_name: string
  address?: Record<string, string>
  /** `[south, north, west, east]`, as strings. */
  boundingbox?: [string, string, string, string]
  error?: string
}

function toId(result: NominatimResult): string {
  return result.osm_type
    ? `${result.osm_type[0]!.toUpperCase()}${result.osm_id}`
    : String(result.place_id)
}

function toAddress(a: Record<string, string>): Place['address'] {
  return {
    houseNumber: a.house_number,
    street: a.road,
    district: a.suburb ?? a.neighbourhood,
    city: a.city ?? a.town ?? a.village ?? a.municipality,
    county: a.county,
    region: a.state,
    regionCode: a['ISO3166-2-lvl4'],
    postcode: a.postcode,
    country: a.country,
    countryCode: a.country_code?.toUpperCase(),
  }
}

function toBbox(boundingbox: [string, string, string, string]): [number, number, number, number] {
  const [south, north, west, east] = boundingbox.map(Number) as [number, number, number, number]
  return [west, south, east, north]
}

function toPlace(result: NominatimResult): Place {
  const place: Place = {
    id: toId(result),
    name: result.name || result.display_name.split(',')[0]!,
    label: result.display_name,
    location: { lat: Number(result.lat), lng: Number(result.lon) },
    address: toAddress(result.address ?? {}),
    raw: result,
  }
  if (result.boundingbox) place.bbox = toBbox(result.boundingbox)
  if (result.category) place.categories = [`${result.category}:${result.type}`]
  return place
}

/**
 * The Nominatim adapter: forward and reverse geocoding.
 *
 * It has no `autocomplete`: the usage policy of the public server does not permit
 * search-as-you-type. Use Photon for that.
 */
export function nominatim(options: NominatimOptions = {}): Provider {
  const http = createHttp({
    provider: 'nominatim',
    defaultBaseUrl: 'https://nominatim.openstreetmap.org',
    options,
  })
  const common = { format: 'jsonv2', addressdetails: 1, email: options.email }

  return {
    name: 'nominatim',
    geocoding: {
      forward: async (query, o = {}) => {
        const results = await http.get<NominatimResult[]>(
          '/search',
          {
            q: query,
            ...common,
            limit: o.limit,
            'accept-language': o.language,
            countrycodes: o.countries?.join(',').toLowerCase(),
            // `left,top,right,bottom`
            viewbox: o.bbox && [o.bbox[0], o.bbox[3], o.bbox[2], o.bbox[1]].join(','),
            bounded: o.bbox ? 1 : undefined,
          },
          o,
        )
        return results.map(toPlace)
      },
      reverse: async (lngLat, o = {}) => {
        const [lon, lat] = toLngLat(lngLat)
        const result = await http.get<NominatimResult>(
          '/reverse',
          { lat, lon, ...common, 'accept-language': o.language },
          o,
        )
        // "Unable to geocode" comes with HTTP 200.
        return result.error ? [] : [toPlace(result)]
      },
    },
  }
}
