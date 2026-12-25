import { module, test } from 'qunit'
import { render, settled } from '@ember/test-helpers'
import { ember } from '@harnessed-ts/ember'
import { MarkerHarness, PlaceAutocompleteHarness, PopupHarness } from '@meridian-ts/test-support'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import type { StyleSpecification } from 'maplibre-gl'
import type { TerraDraw } from 'terra-draw'
import { MeridianMap, PlaceAutocomplete, type MoveEvent, type ViewState } from '@meridian-ts/ember'
import { Draw, type DrawFeature } from '@meridian-ts/draw'
import { capture, EMPTY_STYLE, idle, POINTS, setupRenderingTest } from 'test-app/tests/helpers'
import { fakeGeocoding, place } from 'test-app/tests/helpers/providers'

const OTHER_STYLE: StyleSpecification = {
  version: 8,
  sources: {},
  layers: [{ id: 'bg', type: 'background', paint: { 'background-color': '#123456' } }],
}

// Regression tests for the defects that the code review found.
module('Integration | review fixes', function (hooks) {
  setupRenderingTest(hooks)

  test('a style change and a layer change in one action do not throw', async function (assert) {
    const c = capture()
    class State {
      @tracked style: StyleSpecification | undefined = EMPTY_STYLE
      @tracked color = '#ff0000'
      @tracked data = POINTS
      @tracked extra = false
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
          <map.Source @id="stops" @type="geojson" @data={{state.data}} as |source|>
            <source.Layer @id="dots" @type="circle" @paint={{hash circle-color=state.color}} />
            {{#if state.extra}}
              <source.Layer @id="more" @type="circle" />
            {{/if}}
          </map.Source>
        </MeridianMap>
      </template>,
    )
    const loaded = c.map.once('style.load')
    state.style = OTHER_STYLE
    state.color = '#00ff00'
    state.data = { ...POINTS, features: [POINTS.features[0]!] }
    state.extra = true
    await settled()
    await loaded
    await settled()
    assert.strictEqual(c.map.getPaintProperty('dots', 'circle-color'), '#00ff00')
    assert.ok(c.map.getLayer('more'))
    assert.ok(c.map.getLayer('bg'))

    const again = c.map.once('style.load')
    state.style = undefined
    await settled()
    await again
    await settled()
    assert.ok(c.map.getLayer('dots'), 'no style means the empty style, and the layers stay')
    assert.notOk(c.map.getLayer('bg'))
  })

  test('controlled: a change of the state from outside, with @onMove, is permitted', async function (assert) {
    const c = capture()
    class State {
      @tracked view: Partial<ViewState> = { lng: 0, lat: 0, zoom: 2 }
      @tracked maxZoom = 20
      moves = 0
      onMove = (event: MoveEvent) => {
        this.moves++
        this.view = event.viewState
      }
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @viewState={{state.view}}
          @maxZoom={{state.maxZoom}}
          @onMove={{state.onMove}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    state.view = { lng: 10, lat: 20, zoom: 5 }
    await settled()
    assert.strictEqual(c.map.getZoom(), 5)
    // A lower limit moves the camera during the render.
    state.maxZoom = 3
    await settled()
    assert.strictEqual(c.map.getMaxZoom(), 3)
    c.map.jumpTo({ zoom: 1 })
    await settled()
    assert.strictEqual(state.view.zoom, 1, 'a move by the user still goes to @onMove')
  })

  test('a map that goes away while its style loads is removed', async function (assert) {
    class State {
      @tracked show = true
      removed = 0
      onRemove = () => this.removed++
    }
    const state = new State()
    // A protocol that never answers: the style never loads, and no request leaves the page.
    const never = () => new Promise<never>(() => {})
    const onError = () => {}
    const done = render(
      <template>
        {{#if state.show}}
          <MeridianMap
            @mapStyle="never://style.json"
            @protocols={{hash never=never}}
            @onRemove={{state.onRemove}}
            @onError={{onError}}
            style="width: 400px; height: 300px"
            data-test-map
          />
        {{/if}}
      </template>,
    )
    await new Promise(resolve => setTimeout(resolve, 300))
    assert.dom('[data-test-map] canvas').exists('the map is made, and its style is not loaded')
    state.show = false
    await done
    await settled()
    assert.strictEqual(state.removed, 1)
  })

  test('a setting that the template removes goes back to the MapLibre default', async function (assert) {
    const c = capture()
    class State {
      @tracked copies: boolean | undefined = true
      @tracked projection: { type: 'globe' } | undefined = { type: 'globe' }
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @renderWorldCopies={{state.copies}}
          @projection={{state.projection}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    assert.strictEqual(c.map.getProjection()?.type, 'globe')
    state.copies = undefined
    state.projection = undefined
    await settled()
    assert.true(c.map.getRenderWorldCopies(), 'world copies are on by default')
    assert.strictEqual(c.map.getProjection()?.type, 'mercator')
  })

  test('a change of the layer type or source makes the layer again', async function (assert) {
    const c = capture()
    class State {
      @tracked type: 'circle' | 'symbol' = 'circle'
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
          <map.Source @type="geojson" @data={{POINTS}} as |source|>
            <source.Layer @id="dots" @type={{state.type}} />
          </map.Source>
        </MeridianMap>
      </template>,
    )
    state.type = 'symbol'
    await settled()
    assert.strictEqual(c.map.getLayer('dots')?.type, 'symbol')
  })

  test('the map cursor comes back after the pointer leaves a layer with @cursor', async function (assert) {
    const c = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @cursor="crosshair"
          @initialViewState={{hash lng=0 lat=0 zoom=1}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source @type="geojson" @data={{POINTS}} as |source|>
            <source.Layer
              @id="dots"
              @type="circle"
              @paint={{hash circle-radius=20}}
              @cursor="pointer"
            />
          </map.Source>
        </MeridianMap>
      </template>,
    )
    await idle(c.map)
    const on = c.map.project([0, 0])
    c.map.fire('mousemove', { point: on, lngLat: c.map.unproject(on), originalEvent: {} })
    assert.strictEqual(c.map.getCanvas().style.cursor, 'pointer')
    // A `mousemove` that finds no feature of the layer is its `mouseleave`.
    // A `Point` object: MapLibre reads a plain object as query options.
    const off = c.map.project(c.map.unproject([5, 5]))
    c.map.fire('mousemove', { point: off, lngLat: c.map.unproject(off), originalEvent: {} })
    assert.strictEqual(c.map.getCanvas().style.cursor, 'crosshair')
  })

  test('the map cursor comes back when a layer with @cursor goes away under the pointer', async function (assert) {
    const c = capture()
    class State {
      @tracked show = true
      @tracked cursor: string | undefined = 'pointer'
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @cursor="crosshair"
          @initialViewState={{hash lng=0 lat=0 zoom=1}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source @type="geojson" @data={{POINTS}} as |source|>
            {{#if state.show}}
              <source.Layer
                @type="circle"
                @paint={{hash circle-radius=20}}
                @cursor={{state.cursor}}
              />
            {{/if}}
          </map.Source>
        </MeridianMap>
      </template>,
    )
    await idle(c.map)
    const cursor = () => c.map.getCanvas().style.cursor
    const move = (x: number, y: number) => {
      const point = c.map.project(c.map.unproject([x, y]))
      c.map.fire('mousemove', { point, lngLat: c.map.unproject(point), originalEvent: {} })
    }
    const { x, y } = c.map.project([0, 0])

    move(x, y)
    assert.strictEqual(cursor(), 'pointer')
    state.cursor = undefined
    await settled()
    move(5, 5)
    assert.strictEqual(cursor(), 'crosshair', 'after the argument goes away')

    state.cursor = 'pointer'
    await settled()
    move(x, y)
    assert.strictEqual(cursor(), 'pointer')
    state.show = false
    await settled()
    assert.strictEqual(cursor(), 'crosshair', 'after the layer goes away')
  })

  test('a layer with @cursor that goes away keeps the cursor of a layer below it', async function (assert) {
    const c = capture()
    class State {
      @tracked show = true
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @cursor="crosshair"
          @initialViewState={{hash lng=0 lat=0 zoom=1}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Source @type="geojson" @data={{POINTS}} as |source|>
            <source.Layer @type="circle" @paint={{hash circle-radius=40}} @cursor="pointer" />
            {{#if state.show}}
              <source.Layer @type="circle" @paint={{hash circle-radius=20}} @cursor="move" />
            {{/if}}
          </map.Source>
        </MeridianMap>
      </template>,
    )
    await idle(c.map)
    const cursor = () => c.map.getCanvas().style.cursor
    const { x, y } = c.map.project([0, 0])
    const move = (left: number) => {
      const point = c.map.project(c.map.unproject([left, y]))
      c.map.fire('mousemove', { point, lngLat: c.map.unproject(point), originalEvent: {} })
    }

    move(x)
    assert.strictEqual(cursor(), 'move')
    move(x + 30)
    assert.strictEqual(cursor(), 'pointer', 'after the pointer leaves the top layer only')
    move(x)
    assert.strictEqual(cursor(), 'move')
    state.show = false
    await settled()
    assert.strictEqual(cursor(), 'pointer', 'after the top layer goes away')
    move(5)
    assert.strictEqual(cursor(), 'crosshair')
  })

  test('draw works after the style of the map changes', async function (assert) {
    let draw!: TerraDraw
    const onReady = (instance: TerraDraw) => (draw = instance)
    const c = capture()
    class State {
      @tracked style: StyleSpecification = EMPTY_STYLE
    }
    const state = new State()
    const feature: DrawFeature = {
      type: 'Feature',
      properties: { mode: 'point' },
      geometry: { type: 'Point', coordinates: [0, 0] },
    }
    const features = [feature]
    await render(
      <template>
        <MeridianMap
          @mapStyle={{state.style}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <Draw @map={{map}} @features={{features}} @onReady={{onReady}} />
        </MeridianMap>
      </template>,
    )
    const loaded = c.map.once('style.load')
    state.style = OTHER_STYLE
    await settled()
    await loaded
    await settled()
    assert.true(draw.enabled)
    assert.strictEqual(
      draw.getSnapshot().length,
      1,
      'the features are there after the style change',
    )
    draw.addFeatures([{ ...feature, geometry: { type: 'Point', coordinates: [1, 1] } }])
    await settled()
    assert.strictEqual(draw.getSnapshot().length, 2)
  })

  test('@interactiveLayerIds puts the features of style layers on map events', async function (assert) {
    const c = capture()
    const style: StyleSpecification = {
      version: 8,
      sources: { base: { type: 'geojson', data: POINTS } },
      layers: [{ id: 'dots', type: 'circle', source: 'base', paint: { 'circle-radius': 20 } }],
    }
    const seen: number[] = []
    const onClick = (event: { features?: unknown[] }) => seen.push(event.features?.length ?? -1)
    const ids = ['dots', 'not-a-layer']
    await render(
      <template>
        <MeridianMap
          @mapStyle={{style}}
          @initialViewState={{hash lng=0 lat=0 zoom=1}}
          @interactiveLayerIds={{ids}}
          @onClick={{onClick}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    await idle(c.map)
    const on = c.map.project([0, 0])
    c.map.fire('click', { point: on, lngLat: c.map.unproject(on), originalEvent: {} })
    const off = c.map.project(c.map.unproject([5, 5]))
    c.map.fire('click', { point: off, lngLat: c.map.unproject(off), originalEvent: {} })
    assert.ok(seen[0]! > 0, 'a click on a feature has it')
    assert.strictEqual(seen[1], 0)
  })

  test('controlled: a change of the padding only moves the camera', async function (assert) {
    const c = capture()
    class State {
      @tracked view: Partial<ViewState> = { lng: 0, lat: 0, zoom: 2 }
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @viewState={{state.view}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    state.view = { lng: 0, lat: 0, zoom: 2, padding: { left: 100, top: 0, right: 0, bottom: 0 } }
    await settled()
    assert.strictEqual(c.map.getPadding().left, 100)
  })

  test('a click on a marker with @onClick is not a click on the map', async function (assert) {
    class State {
      @tracked open = true
      mapClicks = 0
      markerClicks = 0
      close = () => (this.open = false)
      onMapClick = () => this.mapClicks++
      onMarkerClick = () => this.markerClicks++
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onClick={{state.onMapClick}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.Marker @lngLat={{hash lat=0 lng=0}} @onClick={{state.onMarkerClick}}>
            <span data-test-pin>x</span>
          </map.Marker>
          {{#if state.open}}
            <map.Popup @lngLat={{hash lat=10 lng=10}} @onClose={{state.close}}>open</map.Popup>
          {{/if}}
        </MeridianMap>
      </template>,
    )
    await new MarkerHarness(ember()).click()
    assert.strictEqual(state.markerClicks, 1)
    assert.strictEqual(state.mapClicks, 0)
    assert.true(state.open, 'the popup stays open')
    assert.false(await new PopupHarness(ember()).isAbsent())
  })

  test('the search box takes its name from a label, and is closed when it shows nothing', async function (assert) {
    const { provider } = fakeGeocoding([place('Stanley Park')])
    const onSelect = () => {}
    await render(
      <template>
        <label for="where">Where</label>
        <PlaceAutocomplete
          @provider={{provider}}
          @onSelect={{onSelect}}
          @debounce={{0}}
          id="where"
        />
      </template>,
    )
    assert
      .dom('input')
      .doesNotHaveAttribute('aria-label', 'a fixed aria-label hides the visible label')
    assert.dom('input').doesNotHaveAttribute('aria-controls')
    const search = PlaceAutocompleteHarness.named(ember(), 'Where')
    await search.type('zzz')
    assert.false(await search.isExpanded(), 'no places and no :empty block')
    await search.type('stan')
    assert.true(await search.isExpanded())
    assert.dom('input').hasAttribute('aria-controls')
  })
})
