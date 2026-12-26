# @meridian-ts/esri

The Meridian adapter for the Esri ArcGIS location services. See the
[guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { esri } from '@meridian-ts/esri'

const provider = esri({ apiKey: 'YOUR_API_KEY' })

export const meridian = defineMeridian({ geocoding: provider, routing: provider })

const places = await meridian.geocoding.forward('380 New York St, Redlands, CA')
```

## Functions

| Function             | Service and operation                                      |
| -------------------- | ---------------------------------------------------------- |
| `geocoding.forward`  | Geocoding, `findAddressCandidates`                         |
| `geocoding.reverse`  | Geocoding, `reverseGeocode`. It gives one address.         |
| `places.search`      | Places, `within-extent` or `near-point`, with `searchText` |
| `places.nearby`      | Places, `near-point`                                       |
| `places.details`     | Places, `/places/{placeId}`                                |
| `routing.directions` | Routing, `solve`                                           |
| `routing.isochrone`  | Routing, `solveServiceArea`                                |
| `routing.matrix`     | Routing, `solveODCostMatrix`                               |
| `elevation.at`       | Elevation, `at-many-points`. The limit is 100 coordinates. |

- The adapter has no `geocoding.autocomplete`. The `suggest` operation gives text and a
  `magicKey`, but no position. One more billed `findAddressCandidates` request for each
  suggestion gives the position, so the adapter does not hide that cost.
- The Geocoding service gives an alpha-3 country code. The adapter gives `address.country` and
  no `address.countryCode` for a geocoding result. The `countries` option goes to the
  `sourceCountry` parameter without change.
- `places.search` needs `bbox` (the limit is 20 km for each side) or `proximity`. `bbox` has
  priority. `categories` are Places category ids.
- The id of a geocoding result is not a Places id: `places.details` accepts the ids from
  `places.search` and `places.nearby` only.
- The travel modes are `drive` and `walk`. `walk` sends the "Walking Time" travel mode from
  the ArcGIS documentation. `bike` gives a `MeridianError`.
- `routing.directions` gives one route with one leg. `alternatives` has no effect.
- `routing.isochrone` accepts `minutes` or `meters`, not the two together. `minutes` has
  priority. `meters` is available for `drive` only.
- `routing.matrix` gives `null` for a pair that has no route.
- An ArcGIS service can give HTTP 200 with an `error` object in the body. The adapter changes
  it into a `ProviderError`, and `status` is the `code` of the error (for example `498` for an
  invalid token).

## World Imagery Wayback

`esriWayback(options?)` is an `ImageryTimeline` for the
[World Imagery Wayback](https://livingatlas.arcgis.com/wayback/) archive. It needs no key.
`@meridian-ts/wayback` shows its releases on the map.

```ts
import { esriWayback } from '@meridian-ts/esri'

const timeline = esriWayback()
const releases = await timeline.releases() // the newest first
const changes = await timeline.changesAt({ lat: 34.056, lng: -117.196 }, 16)
const capture = await timeline.captureAt(releases[0], { lat: 34.056, lng: -117.196 }, 16)
```

- `releases()` makes one request to the Wayback config file for each adapter. The adapter keeps
  the list. It takes the date from the title of each release, because the release numbers are
  not in date order.
- `changesAt()` makes one `tilemap` request for each change, and 60 requests or fewer. When two
  neighbour releases have the same tile size, it keeps the older release. It does not compare
  the tile images. At zoom 11 and less, it keeps all releases.
- `captureAt()` queries the metadata layer of the release. It gives `undefined` when the layer
  has no data at the point.
- The options are `fetch`, `configUrl`, `tileUrl` (it replaces
  `https://wayback.maptiles.arcgis.com/arcgis/rest/services/World_Imagery`), `metadataUrl` (it
  replaces `https://metadata.maptiles.arcgis.com/arcgis/rest/services`) and `attribution`.

## The key

The adapter sends the key as the `token` query parameter. The elevation request sends it in
the `X-Esri-Authorization` header. To restrict the key, set its privileges (geocoding, places,
routing, elevation), its referrers (your domains) and its expiration date in the
[API key credentials](https://developers.arcgis.com/documentation/security-and-authentication/api-key-authentication/)
of your ArcGIS account.

## A proxy

With `baseUrl`, the adapter sends no key, and each service keeps a path prefix. Your proxy adds
the key and sends the request to the host of the service.

| Proxy path              | Provider URL                                                                   |
| ----------------------- | ------------------------------------------------------------------------------ |
| `{baseUrl}/geocode/…`   | `https://geocode-api.arcgis.com/arcgis/rest/services/World/GeocodeServer/…`    |
| `{baseUrl}/places/…`    | `https://places-api.arcgis.com/arcgis/rest/services/places-service/v1/…`       |
| `{baseUrl}/route/…`     | `https://route-api.arcgis.com/arcgis/rest/services/World/…`                    |
| `{baseUrl}/elevation/…` | `https://elevation-api.arcgis.com/arcgis/rest/services/elevation-service/v1/…` |

The paths below `/route` are `Route/NAServer/Route_World/solve`,
`ServiceAreas/NAServer/ServiceArea_World/solveServiceArea` and
`OriginDestinationCostMatrix/NAServer/OriginDestinationCostMatrix_World/solveODCostMatrix`.

A proxy must send the path without change. It must not decode `%2F` in a path.
