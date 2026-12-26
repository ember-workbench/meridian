# @meridian-ts/photon

The Meridian adapter for Photon. See the [guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { photon } from '@meridian-ts/photon'

export const meridian = defineMeridian({ geocoding: photon() })

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')
```

The provider needs no key. To use your own server or a proxy, pass `baseUrl`.
