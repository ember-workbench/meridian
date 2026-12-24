import { module, test } from 'qunit'
import { render, settled, waitUntil } from '@ember/test-helpers'
import { hash } from '@ember/helper'
import { tracked } from '@glimmer/tracking'
import type { TerraDraw } from 'terra-draw'
import type { Map as MapLibreMap } from 'maplibre-gl'
import { MeridianMap } from '@meridian-ts/ember'
import { Draw, type DrawFeature } from '@meridian-ts/draw'
import { EMPTY_STYLE, setupRenderingTest } from 'test-app/tests/helpers'

const point = (lng: number, lat: number): DrawFeature => ({
  type: 'Feature',
  properties: { mode: 'point' },
  geometry: { type: 'Point', coordinates: [lng, lat] },
})

// terra-draw accepts only UUID v4 ids by default.
const withId = (feature: DrawFeature): DrawFeature => ({ ...feature, id: crypto.randomUUID() })

// One click of the user on the map canvas, at a pixel of the canvas.
function click(map: MapLibreMap, x: number, y: number) {
  const canvas = map.getCanvas()
  const box = canvas.getBoundingClientRect()
  const init = { clientX: box.left + x, clientY: box.top + y, isPrimary: true, bubbles: true }
  canvas.dispatchEvent(new PointerEvent('pointerdown', init))
  canvas.dispatchEvent(new PointerEvent('pointerup', init))
}

module('Integration | Draw', function (hooks) {
  setupRenderingTest(hooks)

  test('it starts terra-draw with the mode and the features', async function (assert) {
    let draw!: TerraDraw
    const onReady = (instance: TerraDraw) => (draw = instance)
    class State {
      @tracked mode = 'polygon'
      @tracked features = [point(0, 0), point(1, 1)]
      @tracked show = true
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          {{#if state.show}}
            <Draw
              @map={{map}}
              @mode={{state.mode}}
              @features={{state.features}}
              @onReady={{onReady}}
              as |d|
            >
              <span data-test-mode>{{d.mode}}</span>
            </Draw>
          {{/if}}
        </MeridianMap>
      </template>,
    )
    assert.true(draw.enabled)
    assert.strictEqual(draw.getMode(), 'polygon')
    assert.strictEqual(draw.getSnapshot().length, 2)
    assert.dom('[data-test-mode]').hasText('polygon')

    state.mode = 'select'
    state.features = [point(2, 2)]
    await settled()
    assert.strictEqual(draw.getMode(), 'select')
    assert.deepEqual(
      draw.getSnapshot().map(f => f.geometry.coordinates),
      [[2, 2]],
    )

    state.show = false
    await settled()
    assert.false(draw.enabled, 'terra-draw stops with the component')
  })

  test('it sends the features after a change, and clear removes them', async function (assert) {
    let draw!: TerraDraw
    const onReady = (instance: TerraDraw) => (draw = instance)
    const changes: DrawFeature[][] = []
    const onChange = (features: DrawFeature[]) => changes.push(features)
    let clear!: () => void
    const keep = (fn: () => void) => {
      clear = fn
    }
    const features = [point(0, 0)]
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          <Draw
            @map={{map}}
            @features={{features}}
            @onReady={{onReady}}
            @onChange={{onChange}}
            as |d|
          >
            {{keep d.clear}}
          </Draw>
        </MeridianMap>
      </template>,
    )
    assert.strictEqual(draw.getMode(), 'static', 'the default mode draws nothing')
    draw.addFeatures([point(5, 5)])
    await settled()
    assert.strictEqual(changes.at(-1)?.length, 2)
    clear()
    await settled()
    assert.deepEqual(changes.at(-1), [])
    assert.strictEqual(draw.getSnapshot().length, 0)
  })

  test('it adds, updates and removes features by id', async function (assert) {
    let draw!: TerraDraw
    const onReady = (instance: TerraDraw) => (draw = instance)
    const a = withId(point(0, 0))
    const b = withId(point(1, 1))
    class State {
      @tracked features = [a, b]
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          <Draw @map={{map}} @mode="select" @features={{state.features}} @onReady={{onReady}} />
        </MeridianMap>
      </template>,
    )
    draw.selectFeature(a.id!)
    const c = withId(point(3, 3))
    state.features = [a, { ...b, geometry: { type: 'Point', coordinates: [2, 2] } }, c]
    await settled()
    assert.true(
      draw.getSnapshotFeature(a.id!)?.properties.selected,
      'a feature that did not change stays selected',
    )
    assert.deepEqual(draw.getSnapshotFeature(b.id!)?.geometry.coordinates, [2, 2])
    assert.true(draw.hasFeature(c.id!))

    state.features = [c]
    await settled()
    assert.false(draw.hasFeature(a.id!))
    assert.false(draw.hasFeature(b.id!))
    assert.deepEqual(
      draw
        .getSnapshot()
        .filter(f => f.properties.mode === 'point')
        .map(f => f.id),
      [c.id],
    )
  })

  test('a remote change keeps the shape that the user draws', async function (assert) {
    let draw!: TerraDraw
    let map!: MapLibreMap
    const onReady = (instance: TerraDraw) => (draw = instance)
    const onLoad = (instance: MapLibreMap) => (map = instance)
    const a = withId(point(0, 0))
    class State {
      @tracked features = [a]
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <Draw @map={{map}} @mode="linestring" @features={{state.features}} @onReady={{onReady}} />
        </MeridianMap>
      </template>,
    )
    click(map, 100, 100)
    click(map, 200, 150)
    await settled()
    const drawing = () => draw.getSnapshot().filter(f => f.properties.currentlyDrawing)
    assert.strictEqual(drawing().length, 1, 'the user draws a line')
    const id = drawing()[0]!.id

    // A remote change: another user removes `a` and adds `b`.
    const b = withId(point(1, 1))
    state.features = [b]
    await settled()
    assert.deepEqual(
      drawing().map(f => f.id),
      [id],
      'the line in progress stays',
    )
    assert.false(draw.hasFeature(a.id!))
    assert.true(draw.hasFeature(b.id!))

    click(map, 300, 100)
    click(map, 300, 100)
    await settled()
    assert.strictEqual(drawing().length, 0, 'the user completes the line')
    assert.strictEqual(draw.getSnapshotFeature(id!)?.geometry.type, 'LineString')
  })

  test('a feature that another user draws comes in as a normal feature', async function (assert) {
    let draw!: TerraDraw
    const onReady = (instance: TerraDraw) => (draw = instance)
    // `@onChange` of another map sends its shape in progress with `currentlyDrawing`.
    const remote: DrawFeature = {
      id: crypto.randomUUID(),
      type: 'Feature',
      properties: { mode: 'linestring', currentlyDrawing: true },
      geometry: {
        type: 'LineString',
        coordinates: [
          [0, 0],
          [1, 1],
        ],
      },
    }
    class State {
      @tracked features = [remote]
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          <Draw @map={{map}} @features={{state.features}} @onReady={{onReady}} />
        </MeridianMap>
      </template>,
    )
    assert.true(draw.hasFeature(remote.id!))
    assert.notOk(draw.getSnapshotFeature(remote.id!)?.properties.currentlyDrawing)

    state.features = []
    await settled()
    assert.false(draw.hasFeature(remote.id!), 'the remote removal removes it')
  })

  test('a remote change keeps the polygon that the user draws', async function (assert) {
    let draw!: TerraDraw
    let map!: MapLibreMap
    const onReady = (instance: TerraDraw) => (draw = instance)
    const onLoad = (instance: MapLibreMap) => (map = instance)
    const changes: DrawFeature[][] = []
    const onChange = (features: DrawFeature[]) => changes.push(features)
    class State {
      @tracked features: DrawFeature[] = []
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{onLoad}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <Draw
            @map={{map}}
            @mode="polygon"
            @features={{state.features}}
            @onReady={{onReady}}
            @onChange={{onChange}}
          />
        </MeridianMap>
      </template>,
    )
    click(map, 100, 100)
    click(map, 200, 100)
    click(map, 200, 200)
    await settled()
    const drawing = () => draw.getSnapshot().filter(f => f.properties.currentlyDrawing)
    assert.strictEqual(drawing().length, 1, 'the user draws a polygon')
    const id = drawing()[0]!.id
    assert.true(
      changes.at(-1)!.every(f => !f.properties.closingPoint),
      '@onChange does not send the closing points',
    )

    const b = withId(point(1, 1))
    state.features = [b]
    await settled()
    assert.deepEqual(
      drawing().map(f => f.id),
      [id],
      'the polygon in progress stays',
    )
    assert.true(draw.hasFeature(b.id!))

    click(map, 100, 200)
    click(map, 100, 100)
    await settled()
    assert.strictEqual(drawing().length, 0, 'the user completes the polygon')
    assert.strictEqual(draw.getSnapshotFeature(id!)?.geometry.type, 'Polygon')
  })

  test('it starts after the load of a style that loads slowly', async function (assert) {
    let draw: TerraDraw | undefined
    const onReady = (instance: TerraDraw) => (draw = instance)
    let send!: () => void
    const gate = new Promise<void>(resolve => (send = resolve))
    const slow = async () => {
      await gate
      return { data: EMPTY_STYLE }
    }
    const features = [withId(point(0, 0))]
    class State {
      @tracked style: string | typeof EMPTY_STYLE = EMPTY_STYLE
      @tracked show = false
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{state.style}}
          @protocols={{hash drawslow=slow}}
          style="width: 400px; height: 300px"
          as |map|
        >
          {{#if state.show}}
            <Draw @map={{map}} @mode="point" @features={{features}} @onReady={{onReady}} />
          {{/if}}
        </MeridianMap>
      </template>,
    )
    state.style = 'drawslow://style'
    await settled()
    state.show = true
    await settled()
    assert.notOk(draw?.enabled, 'terra-draw does not start on a style that is not loaded')
    send()
    await waitUntil(() => draw?.enabled)
    await settled()
    assert.strictEqual(draw!.getMode(), 'point')
    assert.true(draw!.hasFeature(features[0]!.id!))
  })

  test('clear and remove work while a new style loads', async function (assert) {
    let draw!: TerraDraw
    const onReady = (instance: TerraDraw) => (draw = instance)
    const changes: DrawFeature[][] = []
    type Api = { clear: () => void; remove: (ids: (string | number)[]) => void }
    let api!: Api
    const keep = (value: Api) => {
      api = value
    }
    const [a, b] = [withId(point(0, 0)), withId(point(1, 1))]
    let send: (() => void) | undefined
    const load = async () => {
      await new Promise<void>(resolve => (send = resolve))
      return { data: EMPTY_STYLE }
    }
    class State {
      @tracked style: string | typeof EMPTY_STYLE = EMPTY_STYLE
      @tracked features = [a, b]
    }
    const state = new State()
    const onChange = (features: DrawFeature[]) => {
      changes.push(features)
      state.features = features
    }
    await render(
      <template>
        <MeridianMap
          @mapStyle={{state.style}}
          @protocols={{hash drawpause=load}}
          style="width: 400px; height: 300px"
          as |map|
        >
          <Draw
            @map={{map}}
            @features={{state.features}}
            @onReady={{onReady}}
            @onChange={{onChange}}
            as |d|
          >
            {{keep d}}
          </Draw>
        </MeridianMap>
      </template>,
    )
    const change = async (name: string, action: () => void) => {
      send = undefined
      state.style = `drawpause://${name}`
      await settled()
      assert.false(draw.enabled, 'terra-draw is stopped')
      action()
      ;(await waitUntil(() => send))()
      await waitUntil(() => draw.enabled)
      await settled()
    }
    await change('one', () => api.remove([a.id!]))
    assert.deepEqual(
      draw.getSnapshot().map(f => f.id),
      [b.id],
    )
    assert.deepEqual(
      changes.at(-1)!.map(f => f.id),
      [b.id],
    )
    await change('two', () => api.clear())
    assert.deepEqual(draw.getSnapshot(), [])
    assert.deepEqual(changes.at(-1), [])

    draw.addFeatures([withId(point(4, 4))])
    api.clear()
    assert.deepEqual(draw.getSnapshot(), [], 'clear works again after the load')
  })
})
