import { module, test } from 'qunit'
import { render, settled, triggerEvent } from '@ember/test-helpers'
import { ember } from '@harnessed-ts/ember'
import { MarkerHarness, PopupHarness } from '@meridian-ts/test-support'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { MeridianMap } from '@meridian-ts/ember'
import { EMPTY_STYLE, setupRenderingTest } from 'test-app/tests/helpers'

module('Integration | Marker and Popup', function (hooks) {
  setupRenderingTest(hooks)

  test('a marker with no block is the default pin', async function () {
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          <map.Marker @lngLat={{hash lat=0 lng=0}} @color="#ff0000" />
        </MeridianMap>
      </template>,
    )
    const marker = new MarkerHarness(ember())
    await marker.count().should.equal(1)
    // The default pin is an SVG: it has no text.
    await marker.text().should.equal('')
  })

  test('the block is the marker, and it stays reactive', async function (assert) {
    class State {
      @tracked label = 'A'
      @tracked at: { lat: number; lng: number } | [number, number] = { lat: 0, lng: 0 }
      @tracked show = true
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
          {{#if state.show}}
            <map.Marker @lngLat={{state.at}}>
              <b>{{state.label}}</b>
            </map.Marker>
          {{/if}}
        </MeridianMap>
      </template>,
    )
    const marker = new MarkerHarness(ember())
    await marker.text().should.equal('A')
    const before = await marker.position()

    state.label = 'B'
    state.at = [10, 10]
    await settled()
    await marker.text().should.equal('B')
    await marker.position().should.not.eql(before)

    state.show = false
    await settled()
    assert.true(await marker.isAbsent())
  })

  test('marker clicks and drags go to the arguments', async function (assert) {
    const seen: string[] = []
    const onClick = () => seen.push('click')
    const onDragEnd = (event: { lngLat: { lat: number; lng: number } }) =>
      seen.push(event.lngLat.lng > 0 ? 'dragend east' : 'dragend')
    class State {
      @tracked draggable = false
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          <map.Marker
            @lngLat={{hash lat=0 lng=0}}
            @draggable={{state.draggable}}
            @onClick={{onClick}}
            @onDragEnd={{onDragEnd}}
          ><span data-test-pin>x</span></map.Marker>
        </MeridianMap>
      </template>,
    )
    const marker = new MarkerHarness(ember())
    // MapLibre drags a marker on mouse events, not on the drag events of HTML.
    const dragEast = async () => {
      const { x, y } = await marker.position()
      for (const [type, clientX] of [
        ['mousedown', x],
        ['mousemove', x + 40],
        ['mouseup', x + 40],
      ] as const) {
        await triggerEvent('[data-test-pin]', type, { clientX, clientY: y, button: 0, buttons: 1 })
      }
    }
    await marker.click()
    assert.deepEqual(seen, ['click'])
    await dragEast()
    assert.deepEqual(seen, ['click'], 'the marker is not draggable')

    state.draggable = true
    await settled()
    await dragEast()
    assert.deepEqual(seen, ['click', 'dragend east'])
  })

  test('the block is the popup content, and close tells the consumer', async function (assert) {
    class State {
      @tracked open = true
      @tracked text = 'Hello'
      closed = 0
      close = () => {
        this.closed++
        this.open = false
      }
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          {{#if state.open}}
            <map.Popup
              @lngLat={{hash lat=0 lng=0}}
              @onClose={{state.close}}
              @closeOnClick={{false}}
            >
              <p data-test-popup>{{state.text}}</p>
            </map.Popup>
          {{/if}}
        </MeridianMap>
      </template>,
    )
    const popup = new PopupHarness(ember())
    assert.strictEqual(await popup.text(), 'Hello')
    state.text = 'Bye'
    await settled()
    assert.strictEqual(await popup.text(), 'Bye')

    await popup.close()
    assert.strictEqual(state.closed, 1)
    assert.true(await popup.isAbsent())
  })

  test('a popup that the template removes sends no close', async function (assert) {
    class State {
      @tracked open = true
      closed = 0
      close = () => this.closed++
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          {{#if state.open}}
            <map.Popup @lngLat={{hash lat=0 lng=0}} @onClose={{state.close}}>x</map.Popup>
          {{/if}}
        </MeridianMap>
      </template>,
    )
    state.open = false
    await settled()
    assert.true(await new PopupHarness(ember()).isAbsent())
    assert.strictEqual(state.closed, 0)
  })
})
