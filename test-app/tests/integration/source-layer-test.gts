import { module, test } from 'qunit'
import { render, settled } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import type { FilterSpecification, GeoJSONSource, StyleSpecification } from 'maplibre-gl'
import type * as GeoJSON from 'geojson'
import { ember } from '@harnessed-ts/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { capture, EMPTY_STYLE, idle, POINTS, setupRenderingTest } from 'test-app/tests/helpers'
import { Probe } from 'test-app/tests/helpers/probe.harness'

const RED = { 'circle-color': '#ff0000', 'circle-radius': 20 }

module('Integration | Source and Layer', function (hooks) {
  setupRenderingTest(hooks)

  test('the template adds a source and its layers', async function (assert) {
    const c = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source @id="stops" @type="geojson" @data={{POINTS}} as |source|>
            <source.Layer @id="dots" @type="circle" @paint={{RED}} />
          </map.Source>
        </MeridianMap>
      </template>,
    )
    assert.strictEqual(c.map.getSource('stops')?.type, 'geojson')
    const layer = c.map.getLayer('dots')
    assert.strictEqual(layer?.type, 'circle')
    assert.strictEqual(layer?.source, 'stops')
    assert.strictEqual(c.map.getPaintProperty('dots', 'circle-color'), '#ff0000')
  })

  test('a source and a layer get an id when the template gives none', async function (assert) {
    const c = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source @type="geojson" @data={{POINTS}} as |source|>
            <span data-testid="source-id">{{source.id}}</span>
            <source.Layer @type="circle" />
          </map.Source>
        </MeridianMap>
      </template>,
    )
    const id = await Probe.at(ember(), 'source-id').text()
    await Probe.at(ember(), 'source-id').text().should.match(/\S/)
    assert.ok(c.map.getSource(id))
    assert.strictEqual(c.map.getStyle().layers.length, 1)
  })

  test('argument changes call the smallest map method', async function (assert) {
    const c = capture()
    class State {
      @tracked data = POINTS
      @tracked paint: Record<string, unknown> = RED
      @tracked layout: Record<string, unknown> = { visibility: 'visible' }
      @tracked filter: FilterSpecification | undefined = undefined
      @tracked minzoom: number | undefined = undefined
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source @id="stops" @type="geojson" @data={{state.data}} as |source|>
            <source.Layer
              @id="dots"
              @type="circle"
              @paint={{state.paint}}
              @layout={{state.layout}}
              @filter={{state.filter}}
              @minzoom={{state.minzoom}}
            />
          </map.Source>
        </MeridianMap>
      </template>,
    )
    const layer = c.map.getLayer('dots')
    const source = c.map.getSource<GeoJSONSource>('stops')!

    state.data = { ...POINTS, features: [POINTS.features[0]!] }
    state.paint = { 'circle-color': '#00ff00' }
    state.layout = { visibility: 'none' }
    state.filter = ['==', ['get', 'name'], 'a']
    state.minzoom = 4
    await settled()

    assert.strictEqual(c.map.getLayer('dots'), layer, 'the layer is the same object')
    assert.strictEqual(c.map.getSource('stops'), source, 'the source is the same object')
    assert.strictEqual(((await source.getData()) as GeoJSON.FeatureCollection).features.length, 1)
    assert.strictEqual(c.map.getPaintProperty('dots', 'circle-color'), '#00ff00')
    assert.strictEqual(
      c.map.getPaintProperty('dots', 'circle-radius'),
      undefined,
      'a paint property that is gone goes back to the default',
    )
    assert.strictEqual(c.map.getLayoutProperty('dots', 'visibility'), 'none')
    assert.deepEqual(c.map.getFilter('dots'), ['==', ['get', 'name'], 'a'])
    assert.strictEqual(c.map.getLayer('dots')?.minzoom, 4)
  })

  test('a component that leaves the template leaves the map', async function (assert) {
    const c = capture()
    class State {
      @tracked layer = true
      @tracked source = true
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          {{#if state.source}}
            <map.Source @id="stops" @type="geojson" @data={{POINTS}} as |source|>
              {{#if state.layer}}
                <source.Layer @id="dots" @type="circle" />
              {{/if}}
              <source.Layer @id="more" @type="circle" />
            </map.Source>
          {{/if}}
        </MeridianMap>
      </template>,
    )
    state.layer = false
    await settled()
    assert.notOk(c.map.getLayer('dots'))
    assert.ok(c.map.getLayer('more'))
    state.source = false
    await settled()
    assert.notOk(c.map.getLayer('more'))
    assert.notOk(c.map.getSource('stops'))
  })

  test('@beforeId sets the layer order, and a change moves the layer', async function (assert) {
    const c = capture()
    class State {
      @tracked before: string | undefined = 'top'
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source @id="stops" @type="geojson" @data={{POINTS}} as |source|>
            <source.Layer @id="top" @type="circle" />
            <source.Layer @id="under" @type="circle" @beforeId={{state.before}} />
          </map.Source>
        </MeridianMap>
      </template>,
    )
    const order = () => c.map.getStyle().layers.map(layer => layer.id)
    assert.deepEqual(order(), ['under', 'top'])
    state.before = undefined
    await settled()
    assert.deepEqual(order(), ['top', 'under'])
  })

  test('a layer of a style source needs no <map.Source>', async function (assert) {
    const c = capture()
    const style: StyleSpecification = {
      version: 8,
      sources: { base: { type: 'geojson', data: POINTS } },
      layers: [],
    }
    await render(
      <template>
        <MeridianMap
          @mapStyle={{style}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Layer @id="dots" @type="circle" @source="base" />
          <map.Layer
            @id="bg"
            @type="background"
            @paint={{hash background-color="#000"}}
            @beforeId="dots"
          />
        </MeridianMap>
      </template>,
    )
    assert.deepEqual(
      c.map.getStyle().layers.map(layer => layer.id),
      ['bg', 'dots'],
    )
  })

  test('sources and layers come back after the style changes', async function (assert) {
    const c = capture()
    class State {
      @tracked style: StyleSpecification = EMPTY_STYLE
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{state.style}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source @id="stops" @type="geojson" @data={{POINTS}} as |source|>
            <source.Layer @id="dots" @type="circle" @paint={{RED}} />
          </map.Source>
        </MeridianMap>
      </template>,
    )
    const loaded = c.map.once('style.load')
    state.style = {
      version: 8,
      sources: {},
      layers: [{ id: 'bg', type: 'background', paint: { 'background-color': '#123456' } }],
    }
    await settled()
    await loaded
    await settled()
    assert.deepEqual(
      c.map.getStyle().layers.map(layer => layer.id),
      ['bg', 'dots'],
    )
    assert.ok(c.map.getSource('stops'))
    assert.strictEqual(c.map.getPaintProperty('dots', 'circle-color'), '#ff0000')
  })

  test('layer events go to the layer arguments, with the features', async function (assert) {
    const c = capture()
    const names: unknown[] = []
    const onClick = (event: { features?: { properties: Record<string, unknown> }[] }) =>
      names.push(event.features?.[0]?.properties.name)
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @initialViewState={{hash lng=0 lat=0 zoom=1}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source @type="geojson" @data={{POINTS}} as |source|>
            <source.Layer
              @id="dots"
              @type="circle"
              @paint={{RED}}
              @onClick={{onClick}}
              @cursor="pointer"
            />
          </map.Source>
        </MeridianMap>
      </template>,
    )
    await idle(c.map)
    const point = c.map.project([0, 0])
    c.map.fire('mousemove', { point, lngLat: c.map.unproject(point), originalEvent: {} })
    assert.strictEqual(c.map.getCanvas().style.cursor, 'pointer')
    c.map.fire('click', { point, lngLat: c.map.unproject(point), originalEvent: {} })
    assert.strictEqual(names.length, 1)
    assert.ok(['a', 'b'].includes(names[0] as string))
  })

  test('raster and vector tile sources take @tiles, and a change calls setTiles', async function (assert) {
    const c = capture()
    class State {
      @tracked tiles = ['https://tiles.test/a/{z}/{x}/{y}.png']
    }
    const state = new State()
    const onError = () => {}
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          @onError={{onError}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source
            @id="osm"
            @type="raster"
            @tiles={{state.tiles}}
            @tileSize={{256}}
            @attribution="x"
          />
        </MeridianMap>
      </template>,
    )
    const spec = c.map.getStyle().sources.osm as { tiles: string[]; tileSize: number }
    assert.deepEqual(spec.tiles, ['https://tiles.test/a/{z}/{x}/{y}.png'])
    assert.strictEqual(spec.tileSize, 256)
    state.tiles = ['https://tiles.test/b/{z}/{x}/{y}.png']
    await settled()
    assert.deepEqual((c.map.getStyle().sources.osm as { tiles: string[] }).tiles, [
      'https://tiles.test/b/{z}/{x}/{y}.png',
    ])
  })
})
