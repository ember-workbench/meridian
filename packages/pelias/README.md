# @meridian-ts/pelias

The Meridian adapter for Pelias. See the [guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { pelias } from '@meridian-ts/pelias'

const provider = pelias({ apiKey: 'YOUR_KEY' })
export const meridian = defineMeridian({ geocoding: provider, places: provider })

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')
```

The default server is the hosted Pelias of Geocode Earth, which needs a key. To use your own
Pelias server, pass its root URL as `url`: `pelias({ url: 'https://pelias.example.com' })`.
To use a proxy that adds the key, pass `baseUrl`.

The place functions search the `venue` layer. Pelias has no documented category filter, so
they ignore `categories`. `places.nearby` uses `/v1/reverse`, which permits a radius of 5 km
at most.

A proxy must send the path without change. It must not decode `%2F` in a path.
