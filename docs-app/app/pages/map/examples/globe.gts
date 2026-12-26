import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import type { ProjectionSpecification } from 'maplibre-gl'
import { Button } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

export default class Globe extends Component {
  @tracked type: 'globe' | 'mercator' = 'globe'

  toggle = () => (this.type = this.type === 'globe' ? 'mercator' : 'globe')

  get projection(): ProjectionSpecification {
    return { type: this.type }
  }

  <template>
    <div class="panel">
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.toggle}}>
        {{if (isGlobe this.type) "Show the flat map" "Show the globe"}}
      </Button>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-100 lat=45 zoom=1.5}}
      @projection={{this.projection}}
      as |map|
    >
      {{! This control changes the projection of the map without the argument. }}
      <map.GlobeControl @position="top-right" />
    </MeridianMap>
  </template>
}

const isGlobe = (type: string) => type === 'globe'
