# @meridian-ts/nominatim

The Meridian adapter for Nominatim. See the [guide](https://ember-workbench.dev/meridian/).

```ts
import { defineMeridian } from '@meridian-ts/core'
import { nominatim } from '@meridian-ts/nominatim'

export const meridian = defineMeridian({ geocoding: nominatim() })

const places = await meridian.geocoding.forward('Stanley Park, Vancouver')
```

The provider needs no key. To use your own server or a proxy, pass `baseUrl`.
