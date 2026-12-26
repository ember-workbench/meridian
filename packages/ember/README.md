# @meridian-ts/ember

Declarative [MapLibre](https://maplibre.org/) maps for Ember. A port of
[`@vis.gl/react-maplibre`](https://visgl.github.io/react-maplibre/). The guide, with live
examples: <https://ember-workbench.dev/meridian/guide/>.

```sh
pnpm add @meridian-ts/ember maplibre-gl
```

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
    <map.Source @type="geojson" @data={{this.stops}} as |source|>
      <source.Layer @type="circle" @paint={{this.paint}} @onClick={{this.select}} />
    </map.Source>
    <map.Marker @lngLat={{this.office}} @draggable={{true}} @onDragEnd={{this.move}} />
    <map.NavigationControl @position="top-right" />
  </MeridianMap>
</template>
```

- The template is the state of the map: a source, layer, marker, popup or control is on the map
  while its component is in the template.
- `maplibre-gl` and its stylesheet load with a dynamic import when the first map renders.
- Also in this package: `<map.Cluster>`, `<PlaceAutocomplete>`, `<map.GeocoderControl>`,
  `<map.Directions>`, `<DirectionsSteps>`, the `query` resource, and the optional
  `@meridian-ts/ember/theme.css`.

Needs Ember 5.12 or later with Vite and Embroider, and `maplibre-gl` 5 or later.
