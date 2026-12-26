# @meridian-ts/valhalla

The Meridian adapter for Valhalla. See the [guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { valhalla } from '@meridian-ts/valhalla'

const provider = valhalla({ url: 'https://valhalla.example.com' })
export const meridian = defineMeridian({ routing: provider, elevation: provider })

const routes = await meridian.routing.directions([
  { lat: 49.2827, lng: -123.1207 },
  { lat: 49.2845, lng: -123.1162 },
])
```

The provider needs no key. The default server is the public demo server
`https://valhalla1.openstreetmap.de`: use it only for tests. To use your own Valhalla server,
pass its root URL as `url`. To use a proxy, pass `baseUrl`.

`routing.isochrone` gives one polygon for each value in `minutes` and `meters`. The default
is one contour of 10 minutes.
