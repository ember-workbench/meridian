import Component from '@glimmer/component'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import type { Map as MapLibreMap } from 'maplibre-gl'
import { Button } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

export default class OnLoad extends Component {
  // Not tracked: the template does not read it.
  map?: MapLibreMap

  onLoad = (map: MapLibreMap) => (this.map = map)
  onRemove = () => (this.map = undefined)

  // Code that is not in the block of the map can use the instance.
  fit = () =>
    this.map?.fitBounds(
      [
        [-123.2247, 49.1985],
        [-123.0234, 49.3162],
      ],
      { padding: 20 },
    )

  <template>
    <div class="panel">
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.fit}}>
        Show all of Vancouver
      </Button>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.12 lat=49.28 zoom=14}}
      @onLoad={{this.onLoad}}
      @onRemove={{this.onRemove}}
    />
  </template>
}
