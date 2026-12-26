import { module, test } from 'qunit'
import { click, render, settled, waitFor } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { hash } from '@ember/helper'
import type { ControlPosition, IControl } from 'maplibre-gl'
import { ember } from '@harnessed-ts/ember'
import {
  FullscreenControlHarness,
  GeolocateControlHarness,
  GlobeControlHarness,
  NavigationControlHarness,
} from '@meridian-ts/test-support'
import { MeridianMap, type MapLib } from '@meridian-ts/ember'
import { capture, EMPTY_STYLE, setupRenderingTest } from 'test-app/tests/helpers'

module('Integration | Controls', function (hooks) {
  setupRenderingTest(hooks)

  test('each built-in control renders in its corner', async function (assert) {
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @options={{hash attributionControl=false}}
          style="width: 600px; height: 400px"
          as |map|
        >
          <map.NavigationControl @position="top-right" @showCompass={{false}} />
          <map.GeolocateControl @position="top-left" />
          <map.FullscreenControl @position="top-left" />
          <map.ScaleControl @position="bottom-left" @unit="imperial" />
          <map.AttributionControl @position="bottom-right" @customAttribution="Meridian test" />
          <map.GlobeControl @position="bottom-right" />
        </MeridianMap>
      </template>,
    )
    assert.dom('.maplibregl-ctrl-top-right .maplibregl-ctrl-zoom-in').exists()
    assert.false(
      await new NavigationControlHarness(ember()).hasCompass(),
      '@showCompass is an option',
    )
    // MapLibre asks the browser for the geolocation permission, and then names the button.
    await waitFor('.maplibregl-ctrl-geolocate[aria-label]')
    assert.false(await new GeolocateControlHarness(ember()).isAbsent())
    assert.false(await new FullscreenControlHarness(ember()).isAbsent())
    assert.false(await new GlobeControlHarness(ember()).isAbsent())
    assert.dom('.maplibregl-ctrl-top-left .maplibregl-ctrl-geolocate').exists()
    assert.dom('.maplibregl-ctrl-top-left .maplibregl-ctrl-fullscreen').exists()
    assert.dom('.maplibregl-ctrl-bottom-left .maplibregl-ctrl-scale').includesText('mi')
    assert
      .dom('.maplibregl-ctrl-bottom-right .maplibregl-ctrl-attrib')
      .includesText('Meridian test')
    assert.dom('.maplibregl-ctrl-bottom-right .maplibregl-ctrl-globe').exists()
  })

  test('a control moves when @position changes, and leaves with its component', async function (assert) {
    class State {
      @tracked position: ControlPosition = 'top-right'
      @tracked show = true
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          {{#if state.show}}
            <map.NavigationControl @position={{state.position}} />
          {{/if}}
        </MeridianMap>
      </template>,
    )
    state.position = 'bottom-left'
    await settled()
    assert.dom('.maplibregl-ctrl-bottom-left .maplibregl-ctrl-zoom-in').exists()
    assert.dom('.maplibregl-ctrl-top-right .maplibregl-ctrl-zoom-in').doesNotExist()
    state.show = false
    await settled()
    assert.true(await new NavigationControlHarness(ember()).isAbsent())
  })

  test('the block of <map.Control> is a custom control', async function (assert) {
    const c = capture()
    class State {
      @tracked count = 0
      add = () => this.count++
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
          <map.Control @position="top-left">
            <button type="button" data-test-custom {{on "click" state.add}}>{{state.count}}</button>
          </map.Control>
        </MeridianMap>
      </template>,
    )
    assert.dom('.maplibregl-ctrl-top-left .maplibregl-ctrl [data-test-custom]').hasText('0')
    await click('[data-test-custom]')
    assert.dom('[data-test-custom]').hasText('1')
  })

  test('@create adds a control from a plugin, and @onCreate gets it', async function (assert) {
    let added = 0
    let removed = 0
    let got: IControl | undefined
    const create = (lib: MapLib): IControl => {
      assert.strictEqual(typeof lib.Map, 'function', '@create gets the maplibre-gl module')
      const element = document.createElement('div')
      element.dataset.testPlugin = ''
      return {
        onAdd: () => (added++, element),
        onRemove: () => (removed++, element.remove()),
      }
    }
    const onCreate = (control: IControl) => (got = control)
    class State {
      @tracked show = true
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          {{#if state.show}}
            <map.Control @create={{create}} @onCreate={{onCreate}} @position="top-left" />
          {{/if}}
        </MeridianMap>
      </template>,
    )
    assert.dom('.maplibregl-ctrl-top-left [data-test-plugin]').exists()
    assert.strictEqual(added, 1)
    assert.strictEqual(typeof got?.onAdd, 'function')
    state.show = false
    await settled()
    assert.strictEqual(removed, 1)
  })
})
