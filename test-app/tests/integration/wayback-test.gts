import { module, test } from 'qunit'
import { render, settled, waitUntil } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { ember } from '@harnessed-ts/ember'
import type { Map as MapLibreMap } from 'maplibre-gl'
import type { StyleSpecification } from 'maplibre-gl'
import { MeridianMap } from '@meridian-ts/ember'
import { Wayback, WaybackChanges, WaybackSwipe, WaybackTimeline } from '@meridian-ts/wayback'
import {
  WaybackChangesHarness,
  WaybackSwipeHarness,
  WaybackTimelineHarness,
} from '@meridian-ts/test-support'
import { capture, EMPTY_STYLE, idle, setupRenderingTest } from 'test-app/tests/helpers'
import {
  fakeTimeline,
  holdTiles,
  imageryLayers,
  LABEL_STYLE,
  layerIds,
  TILES,
} from 'test-app/tests/helpers/imagery'

const SIZE = 'width: 400px; height: 300px'
const PROTOCOLS = { wbtest: TILES }

class Release {
  @tracked release?: string
  @tracked left?: string
  @tracked right?: string
  changes: (string | undefined)[] = []
  onChange = (id: string) => {
    this.changes.push(id)
    this.release = id
  }
}

module('Integration | Wayback', function (hooks) {
  setupRenderingTest(hooks)

  test('it shows the newest release below the labels, and yields the state', async function (assert) {
    const { timeline } = fakeTimeline()
    const map = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{LABEL_STYLE}}
          @protocols={{PROTOCOLS}}
          @onLoad={{map.onLoad}}
          style={{SIZE}}
          as |m|
        >
          <Wayback @map={{m}} @timeline={{timeline}} as |wb|>
            <p data-test-state>{{wb.releases.length}} {{wb.release.date}} {{wb.loading}}</p>
          </Wayback>
        </MeridianMap>
      </template>,
    )
    assert.dom('[data-test-state]').hasText('3 2024-05-01 false')
    assert.deepEqual(imageryLayers(map.map), ['30'])
    const ids = layerIds(map.map)
    assert.strictEqual(ids.at(-1), 'labels', 'the labels stay on top')
    assert.strictEqual(ids[0], 'land')
  })

  test('a new @release keeps the old tiles until the new tiles load', async function (assert) {
    const { timeline } = fakeTimeline()
    const map = capture()
    const state = new Release()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @protocols={{PROTOCOLS}}
          @onLoad={{map.onLoad}}
          style={{SIZE}}
          as |m|
        >
          <Wayback @map={{m}} @timeline={{timeline}} @release={{state.release}} @opacity={{0.5}} />
        </MeridianMap>
      </template>,
    )
    await idle(map.map)
    const send = holdTiles('20')
    state.release = '20'
    await waitUntil(() => imageryLayers(map.map).length === 2)
    assert.deepEqual(imageryLayers(map.map), ['30', '20'], 'the new release is on top of the old')
    send()
    await settled()
    assert.deepEqual(imageryLayers(map.map), ['20'])
    const layer = map.map.getStyle().layers.find(l => l.type === 'raster')
    assert.strictEqual(
      (layer as { paint?: Record<string, unknown> }).paint?.['raster-opacity'],
      0.5,
    )
  })

  test('with labels, the new release goes above the old one, below the labels', async function (assert) {
    const { timeline } = fakeTimeline()
    const map = capture()
    const state = new Release()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{LABEL_STYLE}}
          @protocols={{PROTOCOLS}}
          @onLoad={{map.onLoad}}
          style={{SIZE}}
          as |m|
        >
          <Wayback @map={{m}} @timeline={{timeline}} @release={{state.release}} />
        </MeridianMap>
      </template>,
    )
    await idle(map.map)
    const send = holdTiles('10')
    state.release = '10'
    await waitUntil(() => imageryLayers(map.map).length === 2)
    assert.deepEqual(imageryLayers(map.map), ['30', '10'], 'the new release is on top of the old')
    send()
    await settled()
    assert.deepEqual(imageryLayers(map.map), ['10'])
    assert.strictEqual(layerIds(map.map).at(-1), 'labels', 'the labels stay on top')
  })

  test('it adds the imagery again after a style change', async function (assert) {
    const { timeline } = fakeTimeline()
    const map = capture()
    class State {
      @tracked style: StyleSpecification = EMPTY_STYLE
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{state.style}}
          @protocols={{PROTOCOLS}}
          @onLoad={{map.onLoad}}
          style={{SIZE}}
          as |m|
        >
          <Wayback @map={{m}} @timeline={{timeline}} />
        </MeridianMap>
      </template>,
    )
    state.style = LABEL_STYLE
    await settled()
    await waitUntil(() => imageryLayers(map.map).length === 1)
    assert.deepEqual(imageryLayers(map.map), ['30'])
    assert.strictEqual(layerIds(map.map).at(-1), 'labels')
  })

  test('it loads the releases one time for each timeline, and shows an error', async function (assert) {
    const good = fakeTimeline()
    const bad = fakeTimeline({ fail: true })
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} @protocols={{PROTOCOLS}} style={{SIZE}} as |m|>
          <Wayback @map={{m}} @timeline={{good.timeline}} as |wb|>
            <wb.Timeline />
          </Wayback>
          <Wayback @map={{m}} @timeline={{good.timeline}} />
          <Wayback @map={{m}} @timeline={{bad.timeline}} as |wb|>
            {{#if wb.error}}<p data-test-error>failed</p>{{/if}}
          </Wayback>
          <WaybackTimeline @map={{m}} @timeline={{bad.timeline}} />
        </MeridianMap>
      </template>,
    )
    assert.strictEqual(good.calls.releases, 1)
    assert.dom('[data-test-error]').exists()
    const timelines = await new WaybackTimelineHarness(ember()).all()
    assert.strictEqual(await timelines[1]?.status(), 'The imagery dates did not load.')
  })
})

module('Integration | WaybackTimeline', function (hooks) {
  setupRenderingTest(hooks)

  test('the slider keys and the buttons call @onReleaseChange', async function (assert) {
    const { timeline } = fakeTimeline()
    const state = new Release()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} @protocols={{PROTOCOLS}} style={{SIZE}} as |m|>
          <Wayback
            @map={{m}}
            @timeline={{timeline}}
            @release={{state.release}}
            @onReleaseChange={{state.onChange}}
            as |wb|
          >
            <wb.Timeline />
          </Wayback>
        </MeridianMap>
      </template>,
    )
    const bar = new WaybackTimelineHarness(ember())
    assert.strictEqual(await bar.date(), 'May 1, 2024')
    await bar.press('ArrowLeft')
    assert.strictEqual(await bar.date(), 'Mar 10, 2021')
    await bar.press('Home')
    await bar.next()
    await bar.press('End')
    await bar.previous()
    assert.deepEqual(state.changes, ['20', '10', '20', '30', '20'])
    await bar.press('ArrowUp')
    await bar.press('ArrowUp')
    assert.deepEqual(state.changes.slice(5), ['30'], 'no call after the newest release')
  })

  test('playback goes to each release after the map is idle, and stops at the end', async function (assert) {
    const { timeline } = fakeTimeline()
    const state = new Release()
    state.release = '10'
    const map = capture()
    const loaded: boolean[] = []
    const onChange = (id: string) => {
      loaded.push(map.map.loaded())
      state.onChange(id)
    }
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @protocols={{PROTOCOLS}}
          @onLoad={{map.onLoad}}
          style={{SIZE}}
          as |m|
        >
          <Wayback
            @map={{m}}
            @timeline={{timeline}}
            @release={{state.release}}
            @onReleaseChange={{onChange}}
            as |wb|
          >
            <wb.Timeline />
          </Wayback>
        </MeridianMap>
      </template>,
    )
    const bar = new WaybackTimelineHarness(ember())
    await bar.setSpeed(4)
    await bar.play()
    await settled()
    assert.deepEqual(state.changes, ['20', '30'])
    assert.deepEqual(loaded, [true, true], 'each step waits for the tiles')
    assert.false(await bar.isPlaying())
    // The click waits for the test waiters, so for the whole playback.
    await bar.play()
    assert.deepEqual(
      state.changes.slice(2),
      ['10', '20', '30'],
      'play at the end starts again at the oldest release',
    )
  })

  test('pause stops the playback', async function (assert) {
    const { timeline } = fakeTimeline()
    const state = new Release()
    state.release = '10'
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} @protocols={{PROTOCOLS}} style={{SIZE}} as |m|>
          <WaybackTimeline
            @map={{m}}
            @timeline={{timeline}}
            @release={{state.release}}
            @onReleaseChange={{state.onChange}}
          />
        </MeridianMap>
      </template>,
    )
    const bar = new WaybackTimelineHarness(ember())
    // The click settles only when the playback ends, so do not wait for it here.
    const playing = bar.play()
    await waitUntil(() => document.querySelector('[aria-label="Pause"]'))
    await bar.pause()
    await playing
    assert.false(await bar.isPlaying())
    assert.deepEqual(state.changes, [], 'no step before the first interval ends')
  })

  test('pause and play in one moment give one playback, not two', async function (assert) {
    const { timeline } = fakeTimeline()
    const state = new Release()
    state.release = '10'
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} @protocols={{PROTOCOLS}} style={{SIZE}} as |m|>
          <WaybackTimeline
            @map={{m}}
            @timeline={{timeline}}
            @release={{state.release}}
            @onReleaseChange={{state.onChange}}
          />
        </MeridianMap>
      </template>,
    )
    const bar = new WaybackTimelineHarness(ember())
    const playing = bar.play()
    await waitUntil(() => document.querySelector('[aria-label="Pause"]'))
    // Two clicks before a render: Pause, then Play again.
    const button = document.querySelector<HTMLButtonElement>('[aria-label="Pause"]')!
    button.click()
    const start = performance.now()
    button.click()
    await waitUntil(() => state.changes.length > 0, { timeout: 3000 })
    // The old playback must not step: the first step of the new one waits one interval (1 s).
    assert.true(performance.now() - start >= 800, 'the first step waits for the interval')
    assert.deepEqual(state.changes, ['20'], 'one step, from one playback')
    document.querySelector<HTMLButtonElement>('[aria-label="Pause"]')?.click()
    await playing
  })

  test('"Changes here only" steps through the releases that changed', async function (assert) {
    const { timeline } = fakeTimeline({ changes: ['30', '10'] })
    const plain = fakeTimeline({ changes: false })
    const state = new Release()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} @protocols={{PROTOCOLS}} style={{SIZE}} as |m|>
          <WaybackTimeline
            @map={{m}}
            @timeline={{timeline}}
            @release={{state.release}}
            @onReleaseChange={{state.onChange}}
          />
          <WaybackTimeline @map={{m}} @timeline={{plain.timeline}} />
        </MeridianMap>
      </template>,
    )
    const [bar, other] = await new WaybackTimelineHarness(ember()).all()
    assert.false(await other!.hasChangesOnly(), 'no switch without changesAt')
    assert.false(await bar!.changesOnly())
    await bar!.toggleChangesOnly()
    assert.true(await bar!.changesOnly())
    await bar!.previous()
    assert.deepEqual(state.changes, ['10'], 'it skips the release with no change')
  })

  test('the compact design has a list grouped by year', async function (assert) {
    const { timeline } = fakeTimeline()
    const state = new Release()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} @protocols={{PROTOCOLS}} style={{SIZE}} as |m|>
          <WaybackTimeline
            @variant="compact"
            @map={{m}}
            @timeline={{timeline}}
            @release={{state.release}}
            @onReleaseChange={{state.onChange}}
          />
        </MeridianMap>
      </template>,
    )
    const compact = new WaybackTimelineHarness(ember())
    assert.dom('optgroup').exists({ count: 3 })
    assert.dom('optgroup').hasAttribute('label', '2024')
    assert.strictEqual(await compact.date(), 'May 1, 2024')
    await compact.select('10')
    assert.strictEqual(await compact.date(), 'Nov 20, 2019')
    await compact.next()
    assert.deepEqual(state.changes, ['10', '20'])
    assert.dom('[role="slider"]').doesNotExist()
  })
})

module('Integration | WaybackSwipe', function (hooks) {
  setupRenderingTest(hooks)

  test('it shows a second map with a synced camera, and a divider for the keyboard', async function (assert) {
    const { timeline } = fakeTimeline()
    const state = new Release()
    state.left = '10'
    const map = capture()
    let overlay: MapLibreMap | undefined
    const onOverlay = (instance: MapLibreMap) => (overlay = instance)
    class Show {
      @tracked swipe = true
    }
    const show = new Show()
    const onLeft = (id: string) => (state.left = id)
    const onRight = (id: string) => (state.right = id)
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @protocols={{PROTOCOLS}}
          @onLoad={{map.onLoad}}
          @initialViewState={{hash lng=10 lat=20 zoom=3}}
          style={{SIZE}}
          as |m|
        >
          {{#if show.swipe}}
            <WaybackSwipe
              @map={{m}}
              @timeline={{timeline}}
              @left={{state.left}}
              @right={{state.right}}
              @onLeftChange={{onLeft}}
              @onRightChange={{onRight}}
              @onLoad={{onOverlay}}
            />
          {{/if}}
        </MeridianMap>
      </template>,
    )
    assert.dom('canvas.maplibregl-canvas').exists({ count: 2 })
    assert.deepEqual(imageryLayers(map.map), ['10'])
    assert.deepEqual(imageryLayers(overlay!), ['30'])
    assert.strictEqual(overlay!.getZoom(), 3)

    const swipe = new WaybackSwipeHarness(ember())
    assert.strictEqual(await swipe.position(), 50)
    await swipe.press('ArrowRight')
    assert.strictEqual(await swipe.position(), 55)
    await swipe.press('ArrowLeft')
    await swipe.press('ArrowLeft')
    assert.strictEqual(await swipe.position(), 45)
    await swipe.press('End')
    assert.strictEqual(await swipe.position(), 100)

    assert.strictEqual(await swipe.left(), '10')
    assert.strictEqual(await swipe.right(), '30')
    await swipe.selectLeft('20')
    await swipe.selectRight('10')
    await settled()
    assert.deepEqual(imageryLayers(map.map), ['20'])
    assert.deepEqual(imageryLayers(overlay!), ['10'])

    map.map.jumpTo({ center: [5, 6], zoom: 4 })
    assert.strictEqual(overlay!.getZoom(), 4, 'the second map follows the first')
    overlay!.jumpTo({ center: [7, 8], zoom: 5 })
    assert.strictEqual(map.map.getZoom(), 5, 'and the first map follows the second')

    show.swipe = false
    await settled()
    assert.dom('canvas.maplibregl-canvas').exists({ count: 1 })
    assert.deepEqual(imageryLayers(map.map), [])
  })
})

module('Integration | WaybackChanges', function (hooks) {
  setupRenderingTest(hooks)

  test('it lists the changes at the centre, and selects one', async function (assert) {
    const { timeline, calls } = fakeTimeline({ changes: ['30', '10'] })
    const state = new Release()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @protocols={{PROTOCOLS}}
          @initialViewState={{hash lng=10 lat=20 zoom=12}}
          style={{SIZE}}
          as |m|
        >
          <Wayback
            @map={{m}}
            @timeline={{timeline}}
            @release={{state.release}}
            @onReleaseChange={{state.onChange}}
            as |wb|
          >
            <wb.Changes />
          </Wayback>
        </MeridianMap>
      </template>,
    )
    const changes = new WaybackChangesHarness(ember())
    assert.deepEqual(await changes.changes(), ['May 1, 2024', 'Nov 20, 2019'])
    assert.deepEqual(calls.captureAt, [], 'the list asks for no capture details')
    assert.strictEqual(await changes.summary(), '2 of 3 releases changed at this place.')
    assert.deepEqual(calls.changesAt[0]?.at, { lat: 20, lng: 10 })
    assert.strictEqual(calls.changesAt[0]?.zoom, 12)
    assert.strictEqual(await changes.current(), 'May 1, 2024')
    await changes.select(/Nov 20, 2019/)
    assert.deepEqual(state.changes, ['10'])
    assert.strictEqual(await changes.current(), 'Nov 20, 2019')
  })

  test('a move aborts the old search', async function (assert) {
    const { timeline, calls } = fakeTimeline({ hang: true })
    const map = capture()
    // The first search waits for its abort, so `render` settles only after the move.
    const rendering = render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @protocols={{PROTOCOLS}}
          @onLoad={{map.onLoad}}
          style={{SIZE}}
          as |m|
        >
          <WaybackChanges @map={{m}} @timeline={{timeline}} />
        </MeridianMap>
      </template>,
    )
    await waitUntil(() => calls.changesAt.length === 1)
    map.map.jumpTo({ center: [3, 4], zoom: 6 })
    await rendering
    assert.true(calls.changesAt[0]?.signal?.aborted)
    assert.false(calls.changesAt[1]?.signal?.aborted)
    assert.strictEqual(calls.changesAt[1]?.zoom, 6)
  })

  test('a click on the map shows the capture details', async function (assert) {
    const { timeline, calls } = fakeTimeline({ changes: false })
    const map = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @protocols={{PROTOCOLS}}
          @onLoad={{map.onLoad}}
          style={{SIZE}}
          as |m|
        >
          <Wayback @map={{m}} @timeline={{timeline}} @release="20" as |wb|>
            <wb.Changes />
          </Wayback>
        </MeridianMap>
      </template>,
    )
    const changes = new WaybackChangesHarness(ember())
    assert.true(await changes.isAbsent(), 'no change list without changesAt')
    map.map.fire('click', { lngLat: { lng: 1, lat: 2 }, point: { x: 10, y: 10 } })
    await settled()
    assert.strictEqual(
      await changes.capture(),
      'Captured Aug 2, 2023 In release Mar 10, 2021 Source: Sample Imaging Co. Resolution: 0.3 m',
    )
    assert.strictEqual(calls.captureAt[0]?.release.id, '20')
    assert.deepEqual(calls.captureAt[0]?.at, { lat: 2, lng: 1 })
  })
})
