// Stadia Maps API: https://docs.stadiamaps.com/
// OpenAPI specification (geocoding, routing, elevation, time zone):
// https://api.stadiamaps.com/openapi.yaml
// Static maps: https://docs.stadiamaps.com/static-maps/
// Authentication: https://docs.stadiamaps.com/authentication/
import {
  stylePath,
  createHttp,
  toLngLat,
  type AdapterOptions,
  type Http,
  type LngLatLike,
  type Provider,
  type StaticMap,
} from '@meridian-ts/core'
import { peliasGeocoding } from '@meridian-ts/pelias'
import { valhallaElevation, valhallaRouting } from '@meridian-ts/valhalla'

export interface StadiaOptions extends AdapterOptions {
  /** The API key. A browser on a domain that you registered with Stadia Maps needs no key. */
  apiKey?: string
}

const latLon = (value: LngLatLike) => {
  const [lng, lat] = toLngLat(value)
  return `${lat},${lng}`
}

/** `tiles` is the client of the tile server, which has the static maps. */
function stadiaStaticMap(tiles: Http): StaticMap {
  return {
    url: o => {
      const url = tiles.url(`/static/${stylePath(o.style ?? 'alidade_smooth')}.png`, {
        size: `${o.width}x${o.height}${o.scale === 2 ? '@2x' : ''}`,
        center: latLon(o.center),
        zoom: o.zoom,
      })
      // The `m` parameter occurs one time for each marker, so it cannot be in the query object.
      const markers = (o.markers ?? []).map(m => `&m=${encodeURIComponent(latLon(m))}`)
      return url + markers.join('')
    },
  }
}

/**
 * The Stadia Maps adapter. Geocoding and places are hosted Pelias, and routing and elevation
 * are hosted Valhalla. It also has the time zone lookup and static maps.
 */
export function stadia(options: StadiaOptions = {}): Provider {
  const key = { param: 'api_key', value: options.apiKey }
  const http = createHttp({
    provider: 'stadia',
    defaultBaseUrl: 'https://api.stadiamaps.com',
    key,
    options,
  })
  const tiles = createHttp({
    provider: 'stadia',
    defaultBaseUrl: 'https://tiles.stadiamaps.com',
    key,
    options,
  })

  return {
    name: 'stadia',
    ...peliasGeocoding(http, '/geocoding/v1'),
    routing: valhallaRouting(http, {
      route: '/route/v1',
      isochrone: '/isochrone/v1',
      matrix: '/matrix/v1',
    }),
    elevation: valhallaElevation(http, '/elevation/v1'),
    timezone: {
      at: async (lngLat, o = {}) => {
        const [lng, lat] = toLngLat(lngLat)
        const body = await http.get<{ tz_id: string }>('/tz/lookup/v1', { lat, lng }, o)
        return body.tz_id
      },
    },
    staticMap: stadiaStaticMap(tiles),
  }
}
