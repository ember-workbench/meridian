import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import { htmlSafe } from '@ember/template'
import { Button } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

interface Stop {
  id: number
  lng: number
  lat: number
}

const STOPS: Stop[] = [
  { id: 1, lng: -123.1413, lat: 49.302 },
  { id: 2, lng: -123.111, lat: 49.2888 },
  { id: 3, lng: -123.1038, lat: 49.2734 },
  { id: 4, lng: -123.134, lat: 49.2712 },
  { id: 5, lng: -123.1546, lat: 49.2731 },
]

const DOT = htmlSafe(
  'display: grid; place-items: center; width: 24px; height: 24px; font: 600 12px system-ui; color: #ffffff; background: #1f2933; border: 2px solid #ffffff; border-radius: 50%',
)

export default class MarkerEach extends Component {
  @tracked stops = STOPS

  removeLast = () => (this.stops = this.stops.slice(0, -1))
  reset = () => (this.stops = STOPS)

  <template>
    <div class="panel">
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.removeLast}}>
        Remove the last stop
      </Button>
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.reset}}>
        Show all stops
      </Button>
    </div>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.13 lat=49.285 zoom=12}}
      as |map|
    >
      {{#each this.stops key="id" as |stop|}}
        <map.Marker @lngLat={{stop}}>
          <div style={{DOT}}>{{stop.id}}</div>
        </map.Marker>
      {{/each}}
    </MeridianMap>
  </template>
}
