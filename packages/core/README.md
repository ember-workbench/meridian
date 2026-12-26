# @meridian-ts/core

The framework-free core of [Meridian](https://ember-workbench.dev/meridian/): coordinate types, the
provider interfaces, and `defineMeridian`.

```ts
import { defineMeridian } from '@meridian-ts/core'
import { photon } from '@meridian-ts/photon'
import { valhalla } from '@meridian-ts/valhalla'

export const meridian = defineMeridian({
  geocoding: photon(),
  routing: valhalla(),
})

const [place] = await meridian.geocoding.forward('Stanley Park, Vancouver')
const [route] = await meridian.routing.directions([place.location, [-123.11, 49.26]])
```

- **Capabilities:** `geocoding`, `places`, `routing`, `elevation`, `timezone`, `staticMap` and
  `ipLocation`. One provider for each capability.
- **Coordinates:** each argument accepts `{ lat, lng }`, `{ lat, lon }`,
  `{ latitude, longitude }` or `[lng, lat]`. Each result uses `{ lat, lng }`.
- **Errors:** `MeridianConfigError` (no provider for the capability),
  `UnsupportedCapabilityError` (the provider does not have the function) and `ProviderError`
  (an HTTP error, with `status` and `body`).
- **Abort:** each function accepts `{ signal }`.

To write an adapter, use `createHttp` and the types in this package. See the
[guide](https://ember-workbench.dev/meridian/guide/#/providers/configuration).
