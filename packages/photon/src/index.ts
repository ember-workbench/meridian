// Photon API: https://photon.komoot.io/ and https://github.com/komoot/photon#search-api
import {
  createHttp,
  toLngLat,
  type AdapterOptions,
  type BBox,
  type GeocodeOptions,
  type Place,
  type Provider,
} from '@meridian-ts/core'

/** Photon needs no key. `baseUrl` is your own Photon server, or your proxy. */
export type PhotonOptions = AdapterOptions

interface PhotonFeature {
  geometry: { coordinates: [number, number] }
  properties: {
    osm_type?: string
    osm_id?: number
    osm_key?: string
    osm_value?: string
    name?: string
    housenumber?: string
    street?: string
    district?: string
    city?: string
    county?: string
    state?: string
    country?: string
    countrycode?: string
    postcode?: string
    /** `[minLon, maxLat, maxLon, minLat]` */
    extent?: [number, number, number, number]
  }
}

type PhotonProperties = PhotonFeature['properties']

function placeName(p: PhotonProperties, street: string): string {
  return p.name ?? (street || p.city || p.country || '')
}

function placeLabel(p: PhotonProperties, name: string, street: string): string {
  return [...new Set([name, street, p.district, p.city, p.state, p.country])]
    .filter(Boolean)
    .join(', ')
}

function placeAddress(p: PhotonProperties): Place['address'] {
  return {
    houseNumber: p.housenumber,
    street: p.street,
    district: p.district,
    city: p.city,
    county: p.county,
    region: p.state,
    postcode: p.postcode,
    country: p.country,
    countryCode: p.countrycode?.toUpperCase(),
  }
}

/** Photon gives the extent as `[west, north, east, south]`. */
function placeBbox(extent: [number, number, number, number]): BBox {
  const [west, north, east, south] = extent
  return [west, south, east, north] as BBox
}

function toPlace(feature: PhotonFeature): Place {
  const p = feature.properties
  const [lng, lat] = feature.geometry.coordinates
  const street = [p.housenumber, p.street].filter(Boolean).join(' ')
  const name = placeName(p, street)
  const place: Place = {
    id: `${p.osm_type ?? ''}${p.osm_id ?? `${lng},${lat}`}`,
    name,
    label: placeLabel(p, name, street),
    location: { lat, lng },
    address: placeAddress(p),
    raw: feature,
  }
  if (p.extent) place.bbox = placeBbox(p.extent)
  if (p.osm_key) place.categories = [`${p.osm_key}:${p.osm_value}`]
  return place
}

/**
 * The Photon adapter: forward geocoding, reverse geocoding and autocomplete. Photon is made
 * for search-as-you-type, so `autocomplete` and `forward` are the same request.
 */
export function photon(options: PhotonOptions = {}): Provider {
  const http = createHttp({
    provider: 'photon',
    defaultBaseUrl: 'https://photon.komoot.io',
    options,
  })

  const search = async (query: string, o: GeocodeOptions = {}): Promise<Place[]> => {
    const [lon, lat] = o.proximity ? toLngLat(o.proximity) : []
    const body = await http.get<{ features: PhotonFeature[] }>(
      '/api',
      { q: query, limit: o.limit, lang: o.language, lon, lat, bbox: o.bbox?.join(',') },
      o,
    )
    const places = body.features.map(toPlace)
    // Photon has no country filter, so filter the results.
    const countries = o.countries?.map(code => code.toUpperCase())
    return countries
      ? places.filter(place => countries.includes(place.address?.countryCode ?? ''))
      : places
  }

  return {
    name: 'photon',
    geocoding: {
      forward: search,
      autocomplete: search,
      reverse: async (lngLat, o = {}) => {
        const [lon, lat] = toLngLat(lngLat)
        const body = await http.get<{ features: PhotonFeature[] }>(
          '/reverse',
          { lon, lat, limit: o.limit, lang: o.language },
          o,
        )
        return body.features.map(toPlace)
      },
    },
  }
}
