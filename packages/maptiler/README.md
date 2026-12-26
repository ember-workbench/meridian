# @meridian-ts/maptiler

The Meridian adapter for MapTiler. See the [guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { maptiler } from '@meridian-ts/maptiler'

const provider = maptiler({ apiKey: 'YOUR_MAPTILER_API_KEY' })

export const meridian = defineMeridian({
  geocoding: provider,
  elevation: provider,
  staticMap: provider,
  ipLocation: provider,
})

const places = await meridian.geocoding.forward('Zurich')
```

The provider needs an API key. To keep the key on your server, pass `baseUrl` with the URL of
your proxy, and omit `apiKey`.

To restrict the key, set the allowed HTTP origins of the key in your
[MapTiler account](https://docs.maptiler.com/guides/developer/credentials/api-key/#secure-key).

**Warning:** without `baseUrl`, the URL that `staticMap.url` gives contains the key. Use a key that you restricted at the provider, or a proxy.

A proxy must send the path without change. It must not decode `%2F` in a path.
