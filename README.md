# Meridian

Maps and locations for Ember.

- **A declarative map.** `<MeridianMap>` is a port of
  [`@vis.gl/react-maplibre`](https://visgl.github.io/react-maplibre/) to Ember, on
  [MapLibre GL JS](https://maplibre.org/). The template is the state of the map.
- **Any tile server.** OpenFreeMap, PMTiles, MapTiler, Stadia Maps, Martin, tileserver-gl,
  raster, WMS and WMTS.
- **Any provider.** Geocoding, places, routing, elevation, time zone, static maps and IP
  location, behind small interfaces. One configuration selects the providers.
- **Your own copy.** `npx @meridian-ts/cli add marker` copies the source of a component or a
  provider adapter into your app, as shadcn/ui does. You own the copy, and `add` again updates
  it. See [`@meridian-ts/cli`](packages/cli).

The guide: <https://ember-workbench.dev/meridian/>. The plan and the decisions: the
[knowledge base](https://ember-workbench.dev/meridian/docs/index.html).

```gts
import { MeridianMap } from '@meridian-ts/ember'
import { hash } from '@ember/helper'

<template>
  <MeridianMap
    @mapStyle="https://tiles.openfreemap.org/styles/liberty"
    @initialViewState={{hash lng=-123.12 lat=49.28 zoom=11}}
    style="height: 400px"
    as |map|
  >
    <map.Marker @lngLat={{hash lng=-123.12 lat=49.28}} />
    <map.NavigationControl @position="top-right" />
  </MeridianMap>
</template>
```

MIT licensed.
