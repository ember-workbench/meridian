# @meridian-ts/here

The Meridian adapter for HERE. See the [guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { here } from '@meridian-ts/here'

const provider = here({ apiKey: 'YOUR_KEY' })
export const meridian = defineMeridian({
  geocoding: provider,
  places: provider,
  routing: provider,
  staticMap: provider,
})

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')
```

## Functions

| Function                 | HERE service                                  |
| ------------------------ | --------------------------------------------- |
| `geocoding.forward`      | Geocoding & Search v7, `/geocode`             |
| `geocoding.reverse`      | Geocoding & Search v7, `/revgeocode`          |
| `geocoding.autocomplete` | Geocoding & Search v7, `/autosuggest`         |
| `places.search`          | Geocoding & Search v7, `/discover`            |
| `places.nearby`          | Geocoding & Search v7, `/browse`              |
| `places.details`         | Geocoding & Search v7, `/lookup`              |
| `routing.directions`     | Routing v8                                    |
| `routing.isochrone`      | Isoline Routing v8                            |
| `routing.matrix`         | Matrix Routing v8, flexible mode, synchronous |
| `staticMap.url`          | Map Image API v3                              |

- `geocoding.autocomplete` and `places.search` need the `proximity` or the `bbox` option: HERE
  needs a search center. Without one, they throw `MeridianError`. HERE permits only one of the
  two, so `bbox` has priority. With `bbox`, the adapter filters the results by `countries`.
- `geocoding.autocomplete` uses `/autosuggest`, because a result of `/autocomplete` has no
  position. The adapter removes the query suggestions, which have no position.
- `geocoding.forward` filters the results by `bbox`, and `places.search` filters the results by
  `categories`: HERE has no such parameters for these endpoints.
- `categories` are HERE category ids, for example `700-7600-0116`, in options and in results.
- HERE gives ISO 3166-1 alpha-3 country codes. The adapter has a table of all 249 countries, and
  changes each code to and from alpha-2.
- `routing.directions` asks for 3 alternatives when `alternatives` is `true`. The route geometry
  is HERE Flexible Polyline; the package exports its decoder as `decodeFlexPolyline`.
- `routing.isochrone` makes one request for `minutes` and one for `meters`.
- `routing.matrix` uses the flexible mode (`regionDefinition: world`). HERE limits the size of a
  synchronous flexible matrix; see the HERE documentation.
- `staticMap.url`: `style` is a HERE style, for example `explore.day`. Each marker is a default
  pin.
- HERE has no elevation, time zone or IP location function in these APIs.

## Key

The provider sends the key as the `apiKey` query parameter. To restrict the key, add trusted
domains to your application in the Access Manager of the HERE platform, and enable them.

## Proxy

To keep the key on your server, pass the URL of your proxy as `baseUrl`: the adapter then sends
no key. HERE uses one host for each service, so the proxy must select the host from the path,
and add the `apiKey` query parameter:

| Path after `baseUrl` | Host                             |
| -------------------- | -------------------------------- |
| `/v1/geocode`        | `geocode.search.hereapi.com`     |
| `/v1/revgeocode`     | `revgeocode.search.hereapi.com`  |
| `/v1/autosuggest`    | `autosuggest.search.hereapi.com` |
| `/v1/discover`       | `discover.search.hereapi.com`    |
| `/v1/browse`         | `browse.search.hereapi.com`      |
| `/v1/lookup`         | `lookup.search.hereapi.com`      |
| `/v8/routes`         | `router.hereapi.com`             |
| `/v8/isolines`       | `isoline.router.hereapi.com`     |
| `/v8/matrix`         | `matrix.router.hereapi.com`      |
| `/mia/v3/…`          | `image.maps.hereapi.com`         |

**Warning:** without `baseUrl`, the URL that `staticMap.url` gives contains the key. Use a key that you restricted at the provider, or a proxy.

A proxy must send the path without change. It must not decode `%2F` in a path.
