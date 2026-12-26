import { module, test } from 'qunit'
import { render, settled } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { array, hash } from '@ember/helper'
import { ember } from '@harnessed-ts/ember'
import { MeridianMap, type MapLib, type MoveEvent, type ViewState } from '@meridian-ts/ember'
import { MapHarness } from '@meridian-ts/test-support'
import { capture, EMPTY_STYLE, setupRenderingTest } from 'test-app/tests/helpers'
import { Probe } from 'test-app/tests/helpers/probe.harness'

module('Integration | MeridianMap', function (hooks) {
  setupRenderingTest(hooks)

  test('it renders a map and yields after the style loads', async function (assert) {
    const c = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <span data-testid="ready">{{if map.instance "ready"}}</span>
        </MeridianMap>
      </template>,
    )
    await new MapHarness(ember()).isShown().should.be.true()
    await Probe.at(ember(), 'ready').text().should.equal('ready')
    assert.strictEqual(typeof c.map.getZoom(), 'number')
  })

  test('it applies @initialViewState one time', async function (assert) {
    const c = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @initialViewState={{hash lng=-123.1 lat=49.28 zoom=11 bearing=20 pitch=30}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    assert.strictEqual(c.map.getZoom(), 11)
    assert.strictEqual(c.map.getBearing(), 20)
    assert.strictEqual(c.map.getPitch(), 30)
    assert.deepEqual(
      [c.map.getCenter().lng.toFixed(2), c.map.getCenter().lat.toFixed(2)],
      ['-123.10', '49.28'],
    )
  })

  test('controlled: a change of @viewState moves the camera', async function (assert) {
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
    assert.strictEqual(c.map.getZoom(), 2)
    state.view = { lng: 10, lat: 20, zoom: 5 }
    await settled()
    assert.strictEqual(c.map.getZoom(), 5)
    assert.strictEqual(Math.round(c.map.getCenter().lng), 10)
    assert.strictEqual(Math.round(c.map.getCenter().lat), 20)
  })

  test('controlled: the camera follows the state that @onMove sets', async function (assert) {
    const c = capture()
    class State {
      @tracked view: Partial<ViewState> = { lng: 0, lat: 0, zoom: 2 }
      events: MoveEvent[] = []
      onMove = (event: MoveEvent) => {
        this.events.push(event)
        this.view = event.viewState
      }
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @viewState={{state.view}}
          @onMove={{state.onMove}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    c.map.jumpTo({ zoom: 7 })
    await settled()
    assert.strictEqual(c.map.getZoom(), 7, 'the camera keeps the new zoom')
    assert.strictEqual(state.view.zoom, 7)
    assert.strictEqual(state.events.at(-1)?.viewState.zoom, 7)
  })

  test('controlled: a bearing of 270 does not stop a camera animation', async function (assert) {
    const c = capture()
    class State {
      @tracked zoom = 1
      onMove = (event: MoveEvent) => {
        this.zoom = event.viewState.zoom
      }
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @viewState={{hash lng=190 lat=0 zoom=state.zoom bearing=270}}
          @onMove={{state.onMove}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    // MapLibre gives this camera back with the bearing -90 and the longitude -170.
    const moved = new Promise(resolve => void c.map.once('moveend', resolve))
    c.map.zoomTo(3, { duration: 100, essential: true })
    await moved
    await settled()
    assert.strictEqual(c.map.getZoom(), 3)
  })

  test('controlled: the camera goes back when the state does not change', async function (assert) {
    const c = capture()
    const view = { lng: 0, lat: 0, zoom: 2 }
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @viewState={{view}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    c.map.jumpTo({ zoom: 9 })
    await settled()
    await new Promise(resolve => setTimeout(resolve, 0))
    assert.strictEqual(c.map.getZoom(), 2)
  })

  test('uncontrolled: the map owns the camera', async function (assert) {
    const c = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @initialViewState={{hash zoom=3}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    c.map.jumpTo({ zoom: 9 })
    await settled()
    assert.strictEqual(c.map.getZoom(), 9)
  })

  test('it applies map settings and their changes', async function (assert) {
    const c = capture()
    class State {
      @tracked maxZoom = 10
      @tracked scrollZoom = true
      @tracked cursor = 'crosshair'
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @maxZoom={{state.maxZoom}}
          @scrollZoom={{state.scrollZoom}}
          @cursor={{state.cursor}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    assert.strictEqual(c.map.getMaxZoom(), 10)
    assert.true(c.map.scrollZoom.isEnabled())
    assert.strictEqual(c.map.getCanvas().style.cursor, 'crosshair')
    state.maxZoom = 12
    state.scrollZoom = false
    state.cursor = ''
    await settled()
    assert.strictEqual(c.map.getMaxZoom(), 12)
    assert.false(c.map.scrollZoom.isEnabled())
    assert.strictEqual(c.map.getCanvas().style.cursor, '')
  })

  test('it sends map events to the matching argument', async function (assert) {
    const c = capture()
    const seen: string[] = []
    const onClick = () => seen.push('click')
    const onZoomEnd = () => seen.push('zoomend')
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onClick={{onClick}}
          @onZoomEnd={{onZoomEnd}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    c.map.fire('click', { lngLat: { lng: 0, lat: 0 }, point: { x: 1, y: 1 } })
    c.map.jumpTo({ zoom: 4 })
    assert.deepEqual(seen, ['click', 'zoomend'])
  })

  test('it removes the map when the component goes away', async function (assert) {
    const c = capture()
    class State {
      @tracked show = true
    }
    const state = new State()
    let removed = false
    const onRemove = () => (removed = true)
    await render(
      <template>
        {{#if state.show}}
          <MeridianMap
            @mapStyle={{EMPTY_STYLE}}
            @onLoad={{c.onLoad}}
            @onRemove={{onRemove}}
            style="width: 400px; height: 300px"
          />
        {{/if}}
      </template>,
    )
    assert.ok(c.map)
    state.show = false
    await settled()
    assert.true(removed)
    await new MapHarness(ember()).isShown().should.be.false()
  })

  test('it shows the loading block before the map is ready', async function () {
    let release!: (lib: MapLib) => void
    const mapLib = new Promise<MapLib>(resolve => (release = resolve))
    const done = render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @mapLib={{mapLib}}
          style="width: 400px; height: 300px"
        >
          <:loading><span data-testid="loading">loading</span></:loading>
          <:default><span data-testid="ready">ready</span></:default>
        </MeridianMap>
      </template>,
    )
    await new Promise(resolve => setTimeout(resolve, 20))
    const loading = Probe.at(ember(), 'loading')
    const ready = Probe.at(ember(), 'ready')
    await loading.count().should.equal(1)
    await ready.count().should.equal(0)
    release(await import('maplibre-gl'))
    await done
    await loading.count().should.equal(0)
    await ready.count().should.equal(1)
  })

  test('it applies the options, the handlers and the bounds at the start', async function (assert) {
    const c = capture()
    class State {
      @tracked scrollZoom: boolean | undefined = false
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @initialViewState={{hash bounds=(array 10 20 30 40) fitBoundsOptions=(hash padding=20)}}
          @options={{hash maxTileCacheSize=7 boxZoom=false}}
          @scrollZoom={{state.scrollZoom}}
          @onLoad={{c.onLoad}}
          style="width: 400px; height: 300px"
        />
      </template>,
    )
    assert.false(c.map.scrollZoom.isEnabled())
    assert.false(c.map.boxZoom.isEnabled(), 'an option')
    assert.true(c.map.dragPan.isEnabled())
    assert.strictEqual(Math.round(c.map.getCenter().lng), 20)
    assert.true(c.map.getBounds().contains([10, 20]))
    assert.true(c.map.getBounds().contains([30, 40]))
    assert.true(c.map.getZoom() > 2)

    state.scrollZoom = undefined
    await settled()
    assert.true(c.map.scrollZoom.isEnabled())
    c.map.scrollZoom.disable()
    state.scrollZoom = true
    await settled()
    assert.true(c.map.scrollZoom.isEnabled())
  })
})
