import { module, test } from 'qunit'
import { render, settled } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { ember } from '@harnessed-ts/ember'
import { testId } from '@harnessed-ts/core'
import type { Place } from '@meridian-ts/core'
import { DirectionsSteps, MeridianMap, PlaceAutocomplete } from '@meridian-ts/ember'
import {
  DirectionsStepsHarness,
  FullscreenControlHarness,
  GeolocateControlHarness,
  GeocoderControlHarness,
  GlobeControlHarness,
  MapHarness,
  MarkerHarness,
  NavigationControlHarness,
  PlaceAutocompleteHarness,
  PopupHarness,
} from '@meridian-ts/test-support'
import { capture, EMPTY_STYLE, setupRenderingTest } from 'test-app/tests/helpers'
import { fakeGeocoding, place, route } from 'test-app/tests/helpers/providers'

// Each harness of @meridian-ts/test-support against the real component (ADR 0013).
module('Harnesses | @meridian-ts/test-support', function (hooks) {
  setupRenderingTest(hooks)

  test('MapHarness finds the map, and its markers, popups and controls', async function (assert) {
    class State {
      clicks = 0
      onMarker = () => this.clicks++
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          <map.Marker @lngLat={{hash lat=0 lng=0}} @onClick={{state.onMarker}}><b
            >Office</b></map.Marker>
          <map.Marker @lngLat={{hash lat=1 lng=1}} />
          <map.Popup @lngLat={{hash lat=0 lng=0}}>Hello</map.Popup>
          <map.NavigationControl />
        </MeridianMap>
      </template>,
    )
    const map = new MapHarness(ember())
    assert.true(await map.isShown())
    assert.strictEqual(await map.markers().count(), 2)
    assert.strictEqual(await (await map.markers().first()).text(), 'Office')
    await (await map.markers().first()).click()
    assert.strictEqual(state.clicks, 1)
    assert.strictEqual(await map.popups().text(), 'Hello')
    assert.true(await map.navigation().hasCompass())
  })

  test('PopupHarness reads and closes a popup, by its default name or its @label', async function (assert) {
    class State {
      @tracked open = true
      close = () => (this.open = false)
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          {{#if state.open}}
            <map.Popup
              @lngLat={{hash lat=0 lng=0}}
              @label="Store"
              @onClose={{state.close}}
              @closeOnClick={{false}}
            >
              Main Street store
            </map.Popup>
          {{/if}}
        </MeridianMap>
      </template>,
    )
    const popup = PopupHarness.named(ember(), 'Store')
    assert.strictEqual(await popup.text(), 'Main Street store')
    assert.true(await popup.hasCloseButton())
    await popup.close()
    assert.false(state.open)
    assert.true(await popup.isAbsent())
  })

  test('the control harnesses press the MapLibre buttons', async function (assert) {
    const c = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @initialViewState={{hash zoom=3}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.NavigationControl @showCompass={{false}} />
          <map.FullscreenControl />
          <map.GlobeControl />
          <map.GeolocateControl />
        </MeridianMap>
      </template>,
    )
    const navigation = new NavigationControlHarness(ember())
    assert.false(await navigation.hasCompass())
    const zoomed = c.map.once('zoomend')
    await navigation.zoomIn()
    await zoomed
    assert.ok(c.map.getZoom() > 3, `zoom is ${c.map.getZoom()}`)

    assert.false(await new FullscreenControlHarness(ember()).isFullscreen())
    const geolocate = new GeolocateControlHarness(ember())
    assert.false(await geolocate.isAbsent(), 'the harness finds the button in each state')
    assert.strictEqual(typeof (await geolocate.isAvailable()), 'boolean')
    const globe = new GlobeControlHarness(ember())
    assert.false(await globe.isGlobe())
    await globe.toggle()
    assert.true(await globe.isGlobe())
    assert.strictEqual(c.map.getProjection()?.type, 'globe')
  })

  test('PlaceAutocompleteHarness types, reads, moves with the keys and selects', async function (assert) {
    const { provider } = fakeGeocoding([place('Stanley Park'), place('Stanley Cup Bar')])
    const selected: Place[] = []
    const onSelect = (p: Place) => selected.push(p)
    await render(
      <template>
        <label for="where">Where</label>
        <PlaceAutocomplete @provider={{provider}} @onSelect={{onSelect}} @debounce={{0}} id="where">
          <:empty>No place</:empty>
        </PlaceAutocomplete>
      </template>,
    )
    const search = PlaceAutocompleteHarness.named(ember(), 'Where')
    assert.false(await search.isExpanded())
    await search.type('stan')
    assert.true(await search.isExpanded())
    assert.deepEqual(await search.options(), [
      'Stanley Park, Testland',
      'Stanley Cup Bar, Testland',
    ])
    await search.press('ArrowDown')
    assert.strictEqual(await search.activeOption(), 'Stanley Park, Testland')
    await search.press('ArrowDown')
    await search.press('Enter')
    assert.deepEqual(
      selected.map(p => p.name),
      ['Stanley Cup Bar'],
    )
    assert.strictEqual(await search.value(), 'Stanley Cup Bar, Testland')
    assert.deepEqual(await search.options(), [])

    await search.type('zzz')
    assert.strictEqual(await search.emptyText(), 'No place')
    await search.type('fail')
    assert.strictEqual(await search.error(), 'provider failed')
    await search.type('stanley c')
    await search.select(/Cup Bar/)
    assert.strictEqual(selected.length, 2)
  })

  test('GeocoderControlHarness finds the search box in the map', async function (assert) {
    const c = capture()
    const { provider } = fakeGeocoding([place('Stanley Park', -123.14, 49.3)])
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.GeocoderControl
            @provider={{provider}}
            @debounce={{0}}
            @animate={{false}}
            @zoom={{12}}
          />
        </MeridianMap>
      </template>,
    )
    const geocoder = new MapHarness(ember()).geocoder()
    await geocoder.type('stanley')
    await geocoder.select('Stanley Park, Testland')
    assert.strictEqual(c.map.getZoom(), 12)
    assert.strictEqual(await new MarkerHarness(ember()).count(), 1, 'a marker shows the place')
    assert.true(geocoder instanceof GeocoderControlHarness)
  })

  test('MapHarness reads a layer type and the zoom through the map instance', async function (assert) {
    const c = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          @initialViewState={{hash zoom=3}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    c.map.addSource('stores', {
      type: 'geojson',
      data: { type: 'FeatureCollection', features: [] },
    })
    c.map.addLayer({ id: 'stores', type: 'circle', source: 'stores' })
    const map = new MapHarness(ember())
    assert.strictEqual(await map.layerType(c.map, 'stores'), 'circle')
    assert.strictEqual(await map.layerType(c.map, 'parks'), null)
    assert.strictEqual(await map.zoom(c.map), 3)
  })

  test('DirectionsStepsHarness reads the steps, by the default name or another name', async function (assert) {
    const r = route([
      [0, 0],
      [1, 1],
    ])
    await render(
      <template>
        <DirectionsSteps @route={{r}} />
        <div data-testid="other"><DirectionsSteps @route={{r}} aria-label="Other steps" /></div>
      </template>,
    )
    const steps = new DirectionsStepsHarness(ember())
    assert.strictEqual(await steps.stepCount(), 2)
    assert.deepEqual(await steps.steps(), ['Head north 1.0 km', 'Turn left 234 m'])
    const other = DirectionsStepsHarness.named(ember(), 'Other steps', [testId('other')])
    assert.strictEqual(await other.stepCount(), 2)
  })

  test('MapHarness gives the corner of a control, and MarkerHarness the place of a marker', async function (assert) {
    class State {
      @tracked at: [number, number] = [0, 0]
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @initialViewState={{hash lng=0 lat=0 zoom=3}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <map.NavigationControl @position="bottom-left" />
          <map.FullscreenControl @position="top-right" />
          <map.Marker @lngLat={{state.at}} />
        </MeridianMap>
      </template>,
    )
    const map = new MapHarness(ember())
    assert.strictEqual(await map.corner(map.navigation()), 'bottom-left')
    assert.strictEqual(await map.corner(map.fullscreen()), 'top-right')
    const marker = map.markers()
    const before = await marker.position()
    state.at = [10, 10]
    await settled()
    const after = await marker.position()
    assert.true(after.x > before.x, 'east is to the right')
    assert.true(after.y < before.y, 'north is up')
  })

  test('PlaceAutocompleteHarness reads the ARIA state of the combobox', async function (assert) {
    const { provider } = fakeGeocoding([place('Stanley Park'), place('Stanley Cup Bar')])
    const onSelect = () => {}
    await render(
      <template>
        <PlaceAutocomplete
          @provider={{provider}}
          @onSelect={{onSelect}}
          @debounce={{0}}
          placeholder="Find"
        />
      </template>,
    )
    const search = new PlaceAutocompleteHarness(ember())
    assert.strictEqual(await search.placeholder(), 'Find')
    assert.strictEqual(await search.ariaAutocomplete(), 'list')
    assert.false(await search.isListShown())
    assert.false(await search.controlsList())
    assert.strictEqual(await search.activeDescendant(), null)
    await search.type('stan')
    assert.true(await search.isListShown())
    assert.true(await search.controlsList())
    await search.press('ArrowDown')
    assert.strictEqual(await search.activeDescendant(), 'Stanley Park, Testland')
  })
})
