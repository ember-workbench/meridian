import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import { defineMeridian, type LatLng } from '@meridian-ts/core'
import {
  DirectionsSteps,
  formatDistance,
  formatDuration,
  MeridianMap,
  query,
} from '@meridian-ts/ember'
import { valhalla } from '@meridian-ts/valhalla'
import { Button } from '@ember-joinery/ember'
import { htmlSafe } from '@ember/template'
import { MAP_STYLE, OFFLINE } from 'docs-app/lib/demo'
import { KEYLESS } from 'docs-app/pages/providers/recorded'

// `KEYLESS.valhalla` is `{}` in the browser, so the example calls the public demo server.
const meridian = defineMeridian({ routing: valhalla(KEYLESS.valhalla) })

const DEPOT = { lat: 49.2827, lng: -123.1207 }
const CUSTOMER = { lat: 49.2755, lng: -123.1005 }
const VEHICLE = htmlSafe(
  'width: 16px; height: 16px; border-radius: 50%; background: #b42318; border: 3px solid #ffffff; ' +
    'box-shadow: 0 0 0 1px #1f2933',
)

/**
 * The point at a fraction (0 to 1) of the length of a line.
 * shortcut: the lengths are in degrees, which is sufficient for a route in one city. Use a
 * geodesic library for a long route.
 */
function along(line: [number, number][], fraction: number): LatLng {
  const lengths = line
    .slice(1)
    .map((point, index) => Math.hypot(point[0] - line[index]![0], point[1] - line[index]![1]))
  let rest = fraction * lengths.reduce((sum, length) => sum + length, 0)
  for (const [index, length] of lengths.entries()) {
    if (rest <= length) {
      const [a, b] = [line[index]!, line[index + 1]!]
      const t = length === 0 ? 0 : rest / length
      return { lng: a[0] + (b[0] - a[0]) * t, lat: a[1] + (b[1] - a[1]) * t }
    }
    rest -= length
  }
  const last = line.at(-1)
  return last ? { lng: last[0], lat: last[1] } : DEPOT
}

const isDone = (progress: number) => progress >= 1

export default class DeliveryTracker extends Component {
  /** The part of the route that the vehicle completed, from 0 to 1. */
  @tracked progress = 0

  trip = query(this, {
    args: () => [],
    run: async (_, signal) => {
      const [route] = await meridian.routing.directions([DEPOT, CUSTOMER], {
        mode: 'drive',
        signal,
      })
      return route
    },
  })

  tick = () => {
    if (this.trip.value && this.progress < 1) this.progress = Math.min(1, this.progress + 0.02)
  }

  // `OFFLINE` is `true` in the test suite of the guide: the timer does not run there. A real
  // application gets the position from its server.
  timer = OFFLINE ? undefined : setInterval(this.tick, 1000)

  // The timer stops when Ember destroys the component.
  override willDestroy() {
    super.willDestroy()
    clearInterval(this.timer)
  }

  get vehicle(): LatLng {
    const route = this.trip.value
    return route ? along(route.geometry.coordinates, this.progress) : DEPOT
  }

  get remaining() {
    const route = this.trip.value
    if (!route) return undefined
    const rest = 1 - this.progress
    return {
      time: formatDuration(route.duration * rest),
      distance: formatDistance(route.distance * rest),
    }
  }

  restart = () => (this.progress = 0)

  <template>
    <div class="panel">
      <span role="status">
        {{#if this.remaining}}
          {{#if (isDone this.progress)}}
            Delivered.
          {{else}}
            Arrival in
            {{this.remaining.time}}
            ({{this.remaining.distance}}).
          {{/if}}
        {{else if this.trip.error}}
          The provider gave no route.
        {{else}}
          Loading…
        {{/if}}
      </span>
      <Button @variant="outline" @size="sm" type="button" {{on "click" this.restart}}>
        Start again
      </Button>
    </div>
    <div class="split" style="--split: minmax(0, 1fr) 17rem">
      <MeridianMap
        @mapStyle={{MAP_STYLE}}
        @initialViewState={{hash lng=-123.111 lat=49.279 zoom=13.5}}
        as |map|
      >
        {{#if this.trip.value}}
          <map.Source @type="geojson" @data={{this.trip.value.geometry}} as |source|>
            <source.Layer
              @type="line"
              @paint={{hash line-color="#2563eb" line-width=5 line-opacity=0.8}}
              @layout={{hash line-join="round" line-cap="round"}}
            />
          </map.Source>
        {{/if}}
        <map.Marker @lngLat={{DEPOT}} @color="#52606d" />
        <map.Marker @lngLat={{CUSTOMER}} />
        <map.Marker @lngLat={{this.vehicle}}><div style={{VEHICLE}}></div></map.Marker>
      </MeridianMap>
      <div
        role="region"
        aria-label="Steps of the route"
        tabindex="0"
        style="max-height: 26rem; overflow: auto; padding: 0.5rem 0.75rem"
      >
        {{#if this.trip.value}}
          <DirectionsSteps @route={{this.trip.value}} />
        {{/if}}
      </div>
    </div>
  </template>
}
