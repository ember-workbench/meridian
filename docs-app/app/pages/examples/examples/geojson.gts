import Component from '@glimmer/component'
import { cached, tracked } from '@glimmer/tracking'
import { array, get, hash } from '@ember/helper'
import { htmlSafe } from '@ember/template'
import type { Feature, FeatureCollection } from 'geojson'
import type { ExpressionSpecification, MapLayerMouseEvent } from 'maplibre-gl'
import { Label, Slider } from '@ember-joinery/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { demoStyle, OFFLINE } from 'docs-app/lib/demo'

// In the test suite of this guide, `demoStyle` gives an empty style, and `OFFLINE` is `true`.
const MAP_STYLE = demoStyle('https://basemaps.cartocdn.com/gl/positron-gl-style/style.json')
const DATA =
  'https://raw.githubusercontent.com/uber/react-map-gl/master/examples/.data/us-income.geojson'

// For more information on data-driven styles, see https://maplibre.org/maplibre-style-spec/expressions/
const fillColor: ExpressionSpecification = [
  'step',
  ['get', 'percentile'],
  '#3288bd',
  1,
  '#66c2a5',
  2,
  '#abdda4',
  3,
  '#e6f598',
  4,
  '#ffffbf',
  5,
  '#fee08b',
  6,
  '#fdae61',
  7,
  '#f46d43',
  8,
  '#d53e4f',
]

/** The value at the part `p` (0 to 1) of a sorted list. */
function quantile(sorted: number[], p: number) {
  const position = (sorted.length - 1) * p
  const low = Math.floor(position)
  const high = Math.min(low + 1, sorted.length - 1)
  return sorted[low]! + (sorted[high]! - sorted[low]!) * (position - low)
}

/** Puts each feature in one of nine groups of equal size, by the value that `accessor` gives. */
function updatePercentiles(
  featureCollection: FeatureCollection,
  accessor: (f: Feature) => number,
): FeatureCollection {
  const { features } = featureCollection
  const sorted = features.map(accessor).sort((a, b) => a - b)
  const thresholds = Array.from({ length: 8 }, (_, index) => quantile(sorted, (index + 1) / 9))
  return {
    type: 'FeatureCollection',
    features: features.map(f => {
      const value = accessor(f)
      const properties = {
        ...f.properties,
        value,
        percentile: thresholds.filter(threshold => threshold <= value).length,
      }
      return { ...f, properties }
    }),
  }
}

interface HoverInfo {
  properties: Record<string, string | number>
  x: number
  y: number
}

const TOOLTIP =
  'position: absolute; margin: 8px; padding: 4px; background: rgba(0, 0, 0, 0.8); color: #fff; max-width: 300px; font-size: 10px; z-index: 9; pointer-events: none'

const percentile = (value: string | number | undefined) => (Number(value) / 8) * 100

// The accessible name of the thumb of a slider.
const thumbLabel = (name: string) => () => name

export default class Geojson extends Component {
  @tracked year = 2015
  @tracked allData: FeatureCollection | null = null
  @tracked hoverInfo: HoverInfo | null = null

  constructor(owner: unknown, args: object) {
    super(owner as never, args)
    if (!OFFLINE) void this.load()
  }

  async load() {
    try {
      const resp = await fetch(DATA)
      const json = (await resp.json()) as FeatureCollection
      if (!this.isDestroying) this.allData = json
    } catch (err) {
      console.error('Could not load data', err)
    }
  }

  onHover = (event: MapLayerMouseEvent) => {
    const hoveredFeature = event.features?.[0]
    this.hoverInfo = hoveredFeature
      ? { properties: hoveredFeature.properties, x: event.point.x, y: event.point.y }
      : null
  }

  onLeave = () => (this.hoverInfo = null)

  setYear = ([year]: number[]) => (this.year = year!)

  @cached
  get data() {
    const year = this.year
    return (
      this.allData &&
      updatePercentiles(
        this.allData,
        f => (f.properties as { income: Record<number, number> }).income[year]!,
      )
    )
  }

  get tooltipStyle() {
    return htmlSafe(`${TOOLTIP}; left: ${this.hoverInfo?.x}px; top: ${this.hoverInfo?.y}px`)
  }

  <template>
    <div class="panel">
      <span>Median household income by state in year <b>{{this.year}}</b>.</span>
      <Label>
        Year
        <Slider
          @value={{array this.year}}
          @min={{1995}}
          @max={{2015}}
          @step={{1}}
          @onValueChange={{this.setYear}}
          @getThumbLabel={{thumbLabel "Year"}}
          style="width: 10rem"
        />
      </Label>
    </div>
    <MeridianMap
      @initialViewState={{hash latitude=40 longitude=-100 zoom=3}}
      @mapStyle={{MAP_STYLE}}
      as |map|
    >
      {{#if this.data}}
        <map.Source @type="geojson" @data={{this.data}} as |source|>
          <source.Layer
            @id="data"
            @type="fill"
            @paint={{hash fill-color=fillColor fill-opacity=0.8}}
            @onMouseMove={{this.onHover}}
            @onMouseLeave={{this.onLeave}}
          />
        </map.Source>
      {{/if}}
      {{#if this.hoverInfo}}
        <div style={{this.tooltipStyle}}>
          <div>State: {{get this.hoverInfo.properties "name"}}</div>
          <div>Median Household Income: {{get this.hoverInfo.properties "value"}}</div>
          <div>Percentile: {{percentile (get this.hoverInfo.properties "percentile")}}</div>
        </div>
      {{/if}}
    </MeridianMap>
  </template>
}
