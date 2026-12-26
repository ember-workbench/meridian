import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import type { ControlPosition } from 'maplibre-gl'
import type { GeocodeOptions, Geocoding, Place } from '@meridian-ts/core'
import type { MapContext } from '../context.ts'
import { t } from '../i18n.ts'
import { messages } from '../messages.ts'
import Control from './control.gts'
import Marker from './marker.gts'
import PlaceAutocomplete from './place-autocomplete.gts'

export interface GeocoderControlSignature {
  Element: HTMLInputElement
  Args: {
    ctx: MapContext
    provider?: Pick<Geocoding, 'autocomplete'>
    search?: (text: string, signal: AbortSignal) => Promise<Place[]>
    options?: Omit<GeocodeOptions, 'signal'>
    position?: ControlPosition
    debounce?: number
    minLength?: number
    /** The zoom for a place that has no bounds. Default 14. */
    zoom?: number
    /** `false`: the camera jumps. Default: it flies. */
    animate?: boolean
    /** `false`: no marker at the selected place. */
    marker?: boolean
    onSelect?: (place: Place) => void
  }
  Blocks: {
    option: [place: Place, active: boolean]
  }
}

/** A place search box in the map. It moves the camera to the place that the user selects. */
export default class GeocoderControl extends Component<GeocoderControlSignature> {
  @tracked private selected?: Place

  private select = (place: Place) => {
    const { map } = this.args.ctx
    const animate = this.args.animate !== false
    this.selected = place
    if (place.bbox) {
      const [west, south, east, north] = place.bbox
      map.fitBounds(
        [
          [west, south],
          [east, north],
        ],
        { animate, padding: 40 },
      )
    } else {
      const camera = {
        center: [place.location.lng, place.location.lat] as [number, number],
        zoom: this.args.zoom ?? 14,
      }
      if (animate) map.flyTo(camera)
      else map.jumpTo(camera)
    }
    this.args.onSelect?.(place)
  }

  private get showMarker() {
    return this.selected && this.args.marker !== false
  }

  <template>
    <Control @ctx={{@ctx}} @position={{@position}}>
      <div class="meridian-geocoder">
        <PlaceAutocomplete
          @provider={{@provider}}
          @search={{@search}}
          @options={{@options}}
          @debounce={{@debounce}}
          @minLength={{@minLength}}
          @onSelect={{this.select}}
          aria-label={{t messages.geocoderControlLabel}}
          ...attributes
        >
          <:option as |place active|>
            {{#if (has-block "option")}}
              {{yield place active to="option"}}
            {{else}}
              {{place.label}}
            {{/if}}
          </:option>
        </PlaceAutocomplete>
      </div>
    </Control>
    {{#if this.showMarker}}
      {{#if this.selected}}
        <Marker @ctx={{@ctx}} @lngLat={{this.selected.location}} />
      {{/if}}
    {{/if}}
  </template>
}
