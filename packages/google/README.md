> **Warning:** the Google Maps Platform Service Specific Terms say that a customer "must not use Google Maps Content" from the Geocoding API, the Places API, the Routes API or the Geolocation API "in conjunction with a non-Google map". A MapLibre map is a non-Google map. Read the current terms before you use this adapter: <https://cloud.google.com/maps-platform/terms/maps-service-terms>

# @meridian-ts/google

The Meridian adapter for Google Maps Platform. See the [guide](https://ember-workbench.dev/meridian/).

The same terms permit the use of this content in an application that shows no map. The terms
page had the date November 24, 2026 when this adapter was written. The terms also limit how
long you can keep the results.

```ts
import { defineMeridian } from '@meridian-ts/core'
import { google } from '@meridian-ts/google'

const provider = google({ apiKey: 'YOUR_KEY' })
export const meridian = defineMeridian({
  geocoding: provider,
  places: provider,
  routing: provider,
  elevation: provider,
  timezone: provider,
  staticMap: provider,
  ipLocation: provider,
})

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')
```

## Functions

| Function                                           | Google service   |
| -------------------------------------------------- | ---------------- |
| `geocoding.forward`, `geocoding.reverse`           | Geocoding API    |
| `places.search`, `places.nearby`, `places.details` | Places API (New) |
| `routing.directions`, `routing.matrix`             | Routes API       |
| `elevation.at`                                     | Elevation API    |
| `timezone.at`                                      | Time Zone API    |
| `staticMap.url`                                    | Maps Static API  |
| `ipLocation.locate`                                | Geolocation API  |

- There is no `geocoding.autocomplete`. A prediction of Places Autocomplete has no coordinates,
  and a Meridian `Place` needs a location. One Place Details request for each prediction gives
  the coordinates, but each request has a cost, so the adapter does not do this. Use
  `places.search` for a text search.
- There is no `routing.isochrone`. Google has no such service.
- `geocoding.forward` ignores `proximity`, and uses `bbox` as a bias: the Geocoding API has no
  more than that. The API has no limit parameter, so the adapter cuts the list. The adapter
  sends the country filter for one country, and filters the results for more than one.
- `places.search` uses `proximity` as a bias circle of 50 km and `bbox` as a filter. It sends
  the first value of `categories` only, and it filters the results by `countries`.
- `places.nearby` uses a radius of 1000 m when you give none. `categories` are Google place
  types, for example `restaurant`.
- `staticMap.url`: `style` is the `maptype` (`roadmap`, `satellite`, `terrain` or `hybrid`).
  The adapter does not sign the URL.
- `ipLocation.locate` gives a position only. The `name` and the `label` of the `Place` are the
  coordinates. Google uses the IP address of the computer that sends the request: with a
  proxy, that is your server, not the user.
- `timezone.at` sends the current time as the `timestamp` that the API needs.

## Key

Geocoding, Elevation, Time Zone, Maps Static and Geolocation get the key as the `key` query
parameter. Places and Routes get it as the `X-Goog-Api-Key` header. The field mask of Places
and Routes is the `fields` query parameter.

To restrict the key, open the Google Maps Platform Credentials page of the Google Cloud console,
and set an API restriction and an application restriction (websites or IP addresses) on the key.
Google recommends the IP address restriction, and thus a proxy, for web services.

## Proxy

To keep the key on your server, pass the URL of your proxy as `baseUrl`: the adapter then sends
no key. Google uses four hosts, so the proxy must select the host from the path:

| Path after `baseUrl`                                                  | Host                    | How the proxy adds the key |
| --------------------------------------------------------------------- | ----------------------- | -------------------------- |
| `/maps/api/geocode/json`                                              | `maps.googleapis.com`   | `key` query parameter      |
| `/maps/api/elevation/json`                                            | `maps.googleapis.com`   | `key` query parameter      |
| `/maps/api/timezone/json`                                             | `maps.googleapis.com`   | `key` query parameter      |
| `/maps/api/staticmap`                                                 | `maps.googleapis.com`   | `key` query parameter      |
| `/v1/places:searchText`, `/v1/places:searchNearby`, `/v1/places/{id}` | `places.googleapis.com` | `X-Goog-Api-Key` header    |
| `/directions/v2:computeRoutes`                                        | `routes.googleapis.com` | `X-Goog-Api-Key` header    |
| `/distanceMatrix/v2:computeRouteMatrix`                               | `routes.googleapis.com` | `X-Goog-Api-Key` header    |
| `/geolocation/v1/geolocate`                                           | `www.googleapis.com`    | `key` query parameter      |

**Warning:** without `baseUrl`, the URL that `staticMap.url` gives contains the key. Use a key that you restricted at the provider, or a proxy.

A proxy must send the path without change. It must not decode `%2F` in a path.
