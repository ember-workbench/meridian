# @meridian-ts/draw

Draw and edit points, lines and polygons on a [Meridian](https://ember-workbench.dev/meridian/) map,
with [terra-draw](https://github.com/JamesLMilner/terra-draw).

```sh
pnpm add @meridian-ts/draw terra-draw terra-draw-maplibre-gl-adapter
```

```gts
import { MeridianMap } from '@meridian-ts/ember'
import { Draw } from '@meridian-ts/draw'

<template>
  <MeridianMap @mapStyle={{this.style}} as |map|>
    <Draw @map={{map}} @mode={{this.mode}} @features={{this.features}} @onChange={{this.save}} />
  </MeridianMap>
</template>
```

`@mode` is `static`, `select`, `point`, `linestring`, `polygon`, `rectangle`, `circle` or
`freehand`. The features are GeoJSON. See the
[guide](https://ember-workbench.dev/meridian/guide/#/extras/draw).
