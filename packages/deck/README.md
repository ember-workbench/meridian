# @meridian-ts/deck

[deck.gl](https://deck.gl/) layers on a [Meridian](https://ember-workbench.dev/meridian/) map,
declarative, with H3 hexagon clusters.

```sh
pnpm add @meridian-ts/deck @deck.gl/core @deck.gl/mapbox @deck.gl/layers
# For <deck.HexCluster>:
pnpm add @deck.gl/geo-layers h3-js
```

```gts
import { MeridianMap } from '@meridian-ts/ember'
import { Deck } from '@meridian-ts/deck'
import { ScatterplotLayer } from '@deck.gl/layers'

<template>
  <MeridianMap @mapStyle={{this.style}} as |map|>
    <Deck @map={{map}} as |deck|>
      <deck.Layer @type={{ScatterplotLayer}} @data={{this.points}} @props={{this.dotProps}} />
      <deck.HexCluster @data={{this.points}} @getPosition={{this.position}} @extruded={{true}} />
    </Deck>
  </MeridianMap>
</template>
```

Each `<deck.Layer>` in the block is a layer of the overlay. `<deck.HexCluster>` puts points in
H3 cells; the resolution follows the zoom of the map. See the
[guide](https://ember-workbench.dev/meridian/guide/#/extras/hexagons).
