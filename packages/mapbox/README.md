# @meridian-ts/mapbox

The Meridian adapter for Mapbox. See the [guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { mapbox } from '@meridian-ts/mapbox'

const provider = mapbox({ accessToken: 'YOUR_MAPBOX_ACCESS_TOKEN' })

export const meridian = defineMeridian({
  geocoding: provider,
  places: provider,
  routing: provider,
  staticMap: provider,
})

const places = await meridian.geocoding.forward('Los Angeles')
```

The provider needs an access token. To keep the token on your server, pass `baseUrl` with the
URL of your proxy, and omit `accessToken`.

To restrict the token, make a token for your application and add
[URL restrictions](https://docs.mapbox.com/accounts/guides/tokens/#url-restrictions) to it.

## Limits

- `places.details` sends a new `session_token` with each request. Mapbox makes this parameter
  mandatory, and counts each request as one search session.
- `places.nearby` accepts one category. Without a category, it uses the reverse lookup of the
  Search Box API, and ignores `radius`.
- `routing.isochrone` makes one request for `minutes` and one request for `meters`.

**Warning:** without `baseUrl`, the URL that `staticMap.url` gives contains the key. Use a key that you restricted at the provider, or a proxy.

A proxy must send the path without change. It must not decode `%2F` in a path.
