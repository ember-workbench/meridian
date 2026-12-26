// The one switch between live data and recorded data. Each story reads its map style and its
// adapter options from this module.
import type { SourceSpecification, StyleSpecification } from 'maplibre-gl'
import config from 'test-app/config/environment'
import awsGeocode from '../../../../packages/aws/tests/fixtures/geocode.json'
import awsPlace from '../../../../packages/aws/tests/fixtures/place.json'
import awsSearchNearby from '../../../../packages/aws/tests/fixtures/search-nearby.json'
import awsSearchText from '../../../../packages/aws/tests/fixtures/search-text.json'
import esriElevation from '../../../../packages/esri/tests/fixtures/elevation.json'
import esriCandidates from '../../../../packages/esri/tests/fixtures/find-address-candidates.json'
import esriReverse from '../../../../packages/esri/tests/fixtures/reverse-geocode.json'
import googleGeocode from '../../../../packages/google/tests/fixtures/geocode.json'
import googlePlaces from '../../../../packages/google/tests/fixtures/places-search.json'
import googleTimezone from '../../../../packages/google/tests/fixtures/timezone.json'
import hereAutosuggest from '../../../../packages/here/tests/fixtures/autosuggest.json'
import hereGeocode from '../../../../packages/here/tests/fixtures/geocode.json'
import mapboxDirections from '../../../../packages/mapbox/tests/fixtures/directions.json'
import mapboxGeocode from '../../../../packages/mapbox/tests/fixtures/geocode.json'
import maptilerElevation from '../../../../packages/maptiler/tests/fixtures/elevation.json'
import maptilerGeocoding from '../../../../packages/maptiler/tests/fixtures/geocoding.json'
import maptilerIp from '../../../../packages/maptiler/tests/fixtures/ip.json'
import nominatimForward from '../../../../packages/nominatim/tests/fixtures/forward.json'
import nominatimReverse from '../../../../packages/nominatim/tests/fixtures/reverse.json'
import peliasSearch from '../../../../packages/pelias/tests/fixtures/search.json'
import photonForward from '../../../../packages/photon/tests/fixtures/forward.json'
import photonReverse from '../../../../packages/photon/tests/fixtures/reverse.json'
import stadiaGeocode from '../../../../packages/stadia/tests/fixtures/geocode.json'
import stadiaTimezone from '../../../../packages/stadia/tests/fixtures/timezone.json'
import valhallaHeight from '../../../../packages/valhalla/tests/fixtures/height.json'
import valhallaIsochrone from '../../../../packages/valhalla/tests/fixtures/isochrone.json'
import valhallaMatrix from '../../../../packages/valhalla/tests/fixtures/matrix.json'
import valhallaRoute from '../../../../packages/valhalla/tests/fixtures/route-alternates.json'

/** `true` in the test run (`pnpm test:ember`). No story calls the network there. */
export const OFFLINE = config['environment'] === 'test'

const EMPTY: StyleSpecification = { version: 8, sources: {}, layers: [] }

/**
 * The style of each map: OpenFreeMap Liberty (free, no key). In the test run it is an empty
 * style, so the map renders with no request.
 */
export const MAP_STYLE: string | StyleSpecification = OFFLINE
  ? EMPTY
  : 'https://tiles.openfreemap.org/styles/liberty'

/**
 * The elevation source of the terrain story: the demo tiles of MapLibre. In the test run the
 * source has no tiles, so it sends no request.
 */
export const DEM_SOURCE: SourceSpecification = OFFLINE
  ? { type: 'raster-dem', tiles: [], tileSize: 256 }
  : {
      type: 'raster-dem',
      url: 'https://demotiles.maplibre.org/terrain-tiles/tiles.json',
      tileSize: 256,
    }

/** The servers that the stories call in the browser. The story tests block them. */
export const LIVE_ORIGINS = [
  'https://tiles.openfreemap.org',
  'https://photon.komoot.io',
  'https://nominatim.openstreetmap.org',
  'https://valhalla1.openstreetmap.de',
  'https://demotiles.maplibre.org',
  // Esri World Imagery Wayback: the release list, the tiles, the tilemap and the metadata.
  'https://s3-us-west-2.amazonaws.com',
  'https://wayback.maptiles.arcgis.com',
  'https://wayback-a.maptiles.arcgis.com',
  'https://wayback-b.maptiles.arcgis.com',
  'https://metadata.maptiles.arcgis.com',
]

/**
 * A `fetch` that answers from recorded responses and makes no request. The first route whose
 * `match` is in the URL gives the response.
 */
export function recordedFetch(routes: { match: string; body: unknown }[]): typeof fetch {
  return (async (input: string | URL | Request, init?: RequestInit) => {
    init?.signal?.throwIfAborted()
    const url = String(input)
    const route = routes.find(candidate => url.includes(candidate.match))
    return new Response(JSON.stringify(route?.body ?? {}), { status: route ? 200 : 404 })
  }) as typeof fetch
}

/**
 * One `fetch` for each adapter. Each response is a fixture from the tests of its adapter
 * (`packages/<name>/tests/fixtures/`), so a story and a test read the same response.
 */
export const RECORDED = {
  aws: recordedFetch([
    { match: '/v2/geocode', body: awsGeocode },
    { match: '/v2/search-text', body: awsSearchText },
    { match: '/v2/search-nearby', body: awsSearchNearby },
    { match: '/v2/place/', body: awsPlace },
  ]),
  esri: recordedFetch([
    { match: '/findAddressCandidates', body: esriCandidates },
    { match: '/reverseGeocode', body: esriReverse },
    { match: '/elevation/at-many-points', body: esriElevation },
  ]),
  google: recordedFetch([
    { match: '/maps/api/geocode', body: googleGeocode },
    { match: '/v1/places:searchText', body: googlePlaces },
    { match: '/maps/api/timezone', body: googleTimezone },
  ]),
  here: recordedFetch([
    { match: '/v1/geocode', body: hereGeocode },
    { match: '/v1/autosuggest', body: hereAutosuggest },
  ]),
  mapbox: recordedFetch([
    { match: '/search/geocode/v6/forward', body: mapboxGeocode },
    { match: '/directions/v5/', body: mapboxDirections },
  ]),
  maptiler: recordedFetch([
    { match: '/geocoding/', body: maptilerGeocoding },
    { match: '/elevation/', body: maptilerElevation },
    { match: '/geolocation/ip', body: maptilerIp },
  ]),
  nominatim: recordedFetch([
    { match: '/search', body: nominatimForward },
    { match: '/reverse', body: nominatimReverse },
  ]),
  pelias: recordedFetch([{ match: '/v1/', body: peliasSearch }]),
  photon: recordedFetch([
    { match: '/api', body: photonForward },
    { match: '/reverse', body: photonReverse },
  ]),
  stadia: recordedFetch([
    { match: '/geocoding/v1/', body: stadiaGeocode },
    { match: '/tz/lookup/v1', body: stadiaTimezone },
  ]),
  valhalla: recordedFetch([
    { match: '/route', body: valhallaRoute },
    { match: '/isochrone', body: valhallaIsochrone },
    { match: '/sources_to_targets', body: valhallaMatrix },
    { match: '/height', body: valhallaHeight },
  ]),
}

/**
 * The options of the adapters that need no key. In the browser they are empty, so a story
 * calls the public server. In the test run the adapter gets the recorded responses.
 */
export const KEYLESS = {
  nominatim: OFFLINE ? { fetch: RECORDED.nominatim } : {},
  photon: OFFLINE ? { fetch: RECORDED.photon } : {},
  valhalla: OFFLINE ? { fetch: RECORDED.valhalla } : {},
}
