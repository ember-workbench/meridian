# @meridian-ts/stadia

The Meridian adapter for Stadia Maps. See the [guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { stadia } from '@meridian-ts/stadia'

const provider = stadia({ apiKey: 'YOUR_KEY' })
export const meridian = defineMeridian({
  geocoding: provider,
  places: provider,
  routing: provider,
  elevation: provider,
  timezone: provider,
  staticMap: provider,
})

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')
```

The provider sends the key as the `api_key` query parameter. To keep the key on your server,
pass the URL of your proxy as `baseUrl`: the adapter then sends no key.

Geocoding and places use the hosted Pelias, and routing and elevation use the hosted
Valhalla. The place functions search the `venue` layer and ignore `categories`.

**Warning:** without `baseUrl`, the URL that `staticMap.url` gives contains the key. Use a key that you restricted at the provider, or a proxy.

A proxy must send the path without change. It must not decode `%2F` in a path.

The adapter uses two hosts. With `baseUrl`, the two go to your proxy with the same paths:

| Path                                                                                            | Host                   |
| ----------------------------------------------------------------------------------------------- | ---------------------- |
| `/geocoding/v1/…`, `/route/v1`, `/isochrone/v1`, `/matrix/v1`, `/elevation/v1`, `/tz/lookup/v1` | `api.stadiamaps.com`   |
| `/static/…`                                                                                     | `tiles.stadiamaps.com` |
