# @meridian-ts/aws

The Meridian adapter for Amazon Location Service. See the
[guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { aws } from '@meridian-ts/aws'

const provider = aws({ apiKey: 'YOUR_API_KEY', region: 'eu-central-1' })

export const meridian = defineMeridian({ geocoding: provider, routing: provider })

const places = await meridian.geocoding.forward('510 W Georgia St, Vancouver, BC')
```

The adapter uses the Places, Routes and Maps APIs (version 2) with an API key. It does not use
the AWS SDK or SigV4.

## Functions

| Function                 | API                                                             |
| ------------------------ | --------------------------------------------------------------- |
| `geocoding.forward`      | `Geocode`. It has no bounding box filter: `bbox` has no effect. |
| `geocoding.reverse`      | `ReverseGeocode`                                                |
| `geocoding.autocomplete` | `Suggest`                                                       |
| `places.search`          | `SearchText`. It has no category filter.                        |
| `places.nearby`          | `SearchNearby`                                                  |
| `places.details`         | `GetPlace`                                                      |
| `routing.directions`     | `CalculateRoutes`                                               |
| `routing.isochrone`      | `CalculateIsolines`                                             |
| `routing.matrix`         | `CalculateRouteMatrix`                                          |
| `staticMap.url`          | `GetStaticMap`. `style` is `Standard` or `Satellite`.           |

- `geocoding.autocomplete` uses `Suggest` with the `Core` feature, because the `Autocomplete`
  API gives no position. `Core` has a higher price than the default request. The function gives
  the `Place` suggestions only: a `Query` suggestion (a category or a chain) has no position.
- `places.search` needs `proximity` or `bbox`. The API accepts only one: `bbox` has priority.
  `geocoding.autocomplete` obeys the same rule.
- The travel modes are `drive` and `walk`. Amazon Location has no bicycle mode: `bike` gives a
  `MeridianError`.
- `routing.isochrone` accepts `minutes` or `meters`, not the two together. `minutes` has
  priority.
- `routing.matrix` gives `null` for a pair that has no route.

## The key

The adapter sends the key as the `key` query parameter. To restrict the key, set its permitted
actions, resources and referers (your domains) in the Amazon Location console, on the
[API keys](https://docs.aws.amazon.com/location/latest/developerguide/using-apikeys.html) page.

## A proxy

With `baseUrl`, the adapter sends no key, and each service keeps a path prefix. Your proxy adds
the `key` parameter and sends the request to the host of the service.

| Proxy path                   | Provider URL                                          |
| ---------------------------- | ----------------------------------------------------- |
| `{baseUrl}/places/v2/…`      | `https://places.geo.{region}.amazonaws.com/v2/…`      |
| `{baseUrl}/routes/v2/…`      | `https://routes.geo.{region}.amazonaws.com/v2/…`      |
| `{baseUrl}/maps/v2/static/…` | `https://maps.geo.{region}.amazonaws.com/v2/static/…` |

**Warning:** without `baseUrl`, the URL that `staticMap.url` gives contains the key. Use a key that you restricted at the provider, or a proxy.

A proxy must send the path without change. It must not decode `%2F` in a path.
