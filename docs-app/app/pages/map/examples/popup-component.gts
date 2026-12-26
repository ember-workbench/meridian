import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn, hash } from '@ember/helper'
import type { TOC } from '@ember/component/template-only'
import { Button } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { MAP_STYLE } from 'docs-app/lib/demo'

interface Place {
  name: string
  lng: number
  lat: number
}

const PLACES: Place[] = [
  { name: 'Stanley Park', lng: -123.1413, lat: 49.302 },
  { name: 'Science World', lng: -123.1038, lat: 49.2734 },
  { name: 'Granville Island', lng: -123.134, lat: 49.2712 },
]

/** A usual Ember component. It works in a popup as it does in a page. */
const PlaceCard: TOC<{
  Args: { place: Place; saved: boolean; onToggle: (place: Place) => void }
}> = <template>
  <strong>{{@place.name}}</strong>
  <p style="margin: 4px 0">{{if @saved "This place is in your list." "Not in your list."}}</p>
  <Button @variant="outline" @size="xs" type="button" {{on "click" (fn @onToggle @place)}}>
    {{if @saved "Remove" "Save"}}
  </Button>
</template>

export default class PopupComponent extends Component {
  @tracked selected?: Place
  @tracked saved: string[] = []

  // A click on a marker with `@onClick` is not a click on the map, so the new popup stays open.
  select = (place: Place) => (this.selected = place)

  close = () => (this.selected = undefined)

  isSaved = (place: Place) => this.saved.includes(place.name)

  toggle = (place: Place) => {
    this.saved = this.isSaved(place)
      ? this.saved.filter(name => name !== place.name)
      : [...this.saved, place.name]
  }

  <template>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @initialViewState={{hash lng=-123.125 lat=49.285 zoom=12}}
      as |map|
    >
      {{#each PLACES as |place|}}
        <map.Marker @lngLat={{place}} @onClick={{fn this.select place}} />
      {{/each}}
      {{#if this.selected}}
        <map.Popup @lngLat={{this.selected}} @offset={{36}} @onClose={{this.close}}>
          <PlaceCard
            @place={{this.selected}}
            @saved={{this.isSaved this.selected}}
            @onToggle={{this.toggle}}
          />
        </map.Popup>
      {{/if}}
    </MeridianMap>
  </template>
}
