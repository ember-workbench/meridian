import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { array, get, hash } from '@ember/helper'
import type { FeatureCollection, Geometry } from 'geojson'
import { Checkbox, Label, Slider } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle, OFFLINE } from 'docs-app/lib/demo'

// In the test suite of this guide, `demoStyle` gives an empty style, and `OFFLINE` is `true`.
const MAP_STYLE = demoStyle('https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json')
const DATA = 'https://maplibre.org/maplibre-gl-js/docs/assets/earthquakes.geojson'

type Earthquakes = FeatureCollection<Geometry, { time: number; mag: number }>

const MAX_ZOOM_LEVEL = 9

const heatmapPaint = {
  // Increase the heatmap weight based on frequency and property magnitude
  'heatmap-weight': ['interpolate', ['linear'], ['get', 'mag'], 0, 0, 6, 1],
  // Increase the heatmap color weight weight by zoom level
  // heatmap-intensity is a multiplier on top of heatmap-weight
  'heatmap-intensity': ['interpolate', ['linear'], ['zoom'], 0, 1, MAX_ZOOM_LEVEL, 3],
  // Color ramp for heatmap.  Domain is 0 (low) to 1 (high).
  // Begin color ramp at 0-stop with a 0-transparancy color
  // to create a blur-like effect.
  'heatmap-color': [
    'interpolate',
    ['linear'],
    ['heatmap-density'],
    0,
    'rgba(33,102,172,0)',
    0.2,
    'rgb(103,169,207)',
    0.4,
    'rgb(209,229,240)',
    0.6,
    'rgb(253,219,199)',
    0.8,
    'rgb(239,138,98)',
    0.9,
    'rgb(255,201,101)',
  ],
  // Adjust the heatmap radius by zoom level
  'heatmap-radius': ['interpolate', ['linear'], ['zoom'], 0, 2, MAX_ZOOM_LEVEL, 20],
  // Transition from heatmap to circle layer by zoom level
  'heatmap-opacity': ['interpolate', ['linear'], ['zoom'], 7, 1, 9, 0],
}

function filterFeaturesByDay(featureCollection: Earthquakes, time: number): Earthquakes {
  const date = new Date(time)
  const year = date.getFullYear()
  const month = date.getMonth()
  const day = date.getDate()
  const features = featureCollection.features.filter(feature => {
    const featureDate = new Date(feature.properties.time)
    return (
      featureDate.getFullYear() === year &&
      featureDate.getMonth() === month &&
      featureDate.getDate() === day
    )
  })
  return { type: 'FeatureCollection', features }
}

function formatTime(time: number) {
  const date = new Date(time)
  return `${date.getMonth() + 1}/${date.getDate()}/${date.getFullYear()}`
}

const DAY = 24 * 60 * 60 * 1000

// The accessible name of the thumb of a slider.
const thumbLabel = (name: string) => () => name

export default class Heatmap extends Component {
  @tracked allDays = true
  @tracked timeRange: [number, number] = [0, 0]
  @tracked selectedTime = 0
  @tracked earthquakes: Earthquakes | null = null

  constructor(owner: unknown, args: object) {
    super(owner as never, args)
    if (!OFFLINE) void this.load()
  }

  async load() {
    try {
      const resp = await fetch(DATA)
      const json = (await resp.json()) as Earthquakes
      if (this.isDestroying) return
      // Note: In a real application you would do a validation of JSON data before doing anything with it,
      // but for demonstration purposes we ingore this part here and just trying to select needed data...
      const features = json.features
      const endTime = features[0]!.properties.time
      const startTime = features[features.length - 1]!.properties.time
      this.timeRange = [startTime, endTime]
      this.earthquakes = json
      this.selectedTime = endTime
    } catch (err) {
      console.error('Could not load data', err)
    }
  }

  get data() {
    if (!this.earthquakes) return null
    return this.allDays
      ? this.earthquakes
      : filterFeaturesByDay(this.earthquakes, this.selectedTime)
  }

  get days() {
    return Math.round((this.timeRange[1] - this.timeRange[0]) / DAY)
  }

  get selectedDay() {
    return Math.round((this.selectedTime - this.timeRange[0]) / DAY)
  }

  onChangeAllDays = (checked: boolean | 'indeterminate') => (this.allDays = checked === true)

  onSelectDay = ([daysToAdd]: number[]) => {
    // add selected days to start time to calculate new time
    this.selectedTime = this.timeRange[0] + daysToAdd! * DAY
  }

  <template>
    <div class="panel">
      <span>
        Earthquakes from
        <b>{{formatTime (get this.timeRange 0)}}</b>
        to
        <b>{{formatTime (get this.timeRange 1)}}</b>.
      </span>
      <Label>
        <Checkbox
          name="allday"
          @checked={{this.allDays}}
          @onCheckedChange={{this.onChangeAllDays}}
        />
        All Days
      </Label>
      <Label>
        Each Day:
        {{formatTime this.selectedTime}}
        <Slider
          @disabled={{this.allDays}}
          @min={{1}}
          @max={{this.days}}
          @value={{array this.selectedDay}}
          @step={{1}}
          @onValueChange={{this.onSelectDay}}
          @getThumbLabel={{thumbLabel "Day"}}
          style="width: 10rem"
        />
      </Label>
      <span>Data source: <a href={{DATA}}>earthquakes.geojson</a></span>
    </div>
    <MeridianMap
      @initialViewState={{hash latitude=40 longitude=-100 zoom=3}}
      @mapStyle={{MAP_STYLE}}
      as |map|
    >
      {{#if this.data}}
        <map.Source @type="geojson" @data={{this.data}} as |source|>
          <source.Layer
            @id="heatmap"
            @maxzoom={{MAX_ZOOM_LEVEL}}
            @type="heatmap"
            @paint={{heatmapPaint}}
          />
        </map.Source>
      {{/if}}
    </MeridianMap>
  </template>
}
