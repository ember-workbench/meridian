import { module, test } from 'qunit'
import { render, settled } from '@ember/test-helpers'
import { ember } from '@harnessed-ts/ember'
import { role } from '@harnessed-ts/core'
import {
  DirectionsStepsHarness,
  GeocoderControlHarness,
  MapHarness,
  MarkerHarness,
} from '@meridian-ts/test-support'
import { tracked } from '@glimmer/tracking'
import { fn, hash } from '@ember/helper'
import { on } from '@ember/modifier'
import type * as GeoJSON from 'geojson'
import type { GeoJSONSource } from 'maplibre-gl'
import { DirectionsSteps, formatDistance, formatDuration, MeridianMap } from '@meridian-ts/ember'
import { capture, EMPTY_STYLE, setupRenderingTest } from 'test-app/tests/helpers'
import { Probe } from 'test-app/tests/helpers/probe.harness'
import { fakeGeocoding, fakeRouting, place, route } from 'test-app/tests/helpers/providers'

module('Integration | GeocoderControl and Directions', function (hooks) {
  setupRenderingTest(hooks)

  test('the geocoder control moves the camera to the selected place', async function (assert) {
    const c = capture()
    const { provider } = fakeGeocoding([
      place('Stanley Park', -123.14, 49.3),
      place('Whole City', -123.1, 49.25, { bbox: [-123.3, 49.2, -123.0, 49.3] }),
    ])
    const selected: string[] = []
    const onSelect = (p: { name: string }) => selected.push(p.name)
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          style="width: 600px; height: 400px"
          as |map|
        >
          <map.GeocoderControl
            @provider={{provider}}
            @position="top-left"
            @debounce={{0}}
            @zoom={{12}}
            @animate={{false}}
            @onSelect={{onSelect}}
          />
        </MeridianMap>
      </template>,
    )
    const geocoder = new GeocoderControlHarness(ember())
    await new MapHarness(ember()).corner(geocoder).should.equal('top-left')
    await geocoder.type('stanley')
    await geocoder.select('Stanley Park, Testland')
    assert.deepEqual(selected, ['Stanley Park'])
    assert.strictEqual(c.map.getCenter().lng.toFixed(2), '-123.14')
    assert.strictEqual(c.map.getZoom(), 12)
    assert.strictEqual(await new MarkerHarness(ember()).count(), 1, 'a marker shows the place')

    await geocoder.type('whole')
    await geocoder.select('Whole City, Testland')
    const bounds = c.map.getBounds()
    assert.ok(bounds.getWest() <= -123.3 && bounds.getEast() >= -123.0, 'the camera fits the bbox')
  })

  test('directions draw the route and yield the routes', async function (assert) {
    const c = capture()
    const { provider, calls } = fakeRouting()
    class State {
      @tracked waypoints: [number, number][] = [
        [0, 0],
        [1, 1],
      ]
      @tracked mode: 'drive' | 'walk' = 'drive'
    }
    const state = new State()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @onLoad={{c.onLoad}}
          style="width: 600px; height: 400px"
          as |map|
        >
          <map.Directions
            @id="trip"
            @provider={{provider}}
            @waypoints={{state.waypoints}}
            @mode={{state.mode}}
            @paint={{hash line-color="#0000ff" line-width=4}}
            as |d|
          >
            <p data-testid="count">{{d.routes.length}}</p>
            <p data-testid="selected">{{d.selectedIndex}}</p>
            <button
              type="button"
              data-testid="second"
              {{on "click" (fn d.select 1)}}
            >second</button>
            {{#if d.route}}
              <DirectionsSteps @route={{d.route}} />
            {{/if}}
          </map.Directions>
        </MeridianMap>
      </template>,
    )
    await Probe.at(ember(), 'count').text().should.equal('2')
    const source = c.map.getSource<GeoJSONSource>('trip')!
    const data = (await source.getData()) as GeoJSON.FeatureCollection<GeoJSON.LineString>
    assert.deepEqual(data.features[0]!.geometry.coordinates, [
      [0, 0],
      [1, 1],
    ])
    const line = c.map.getStyle().layers.find(layer => 'source' in layer && layer.source === 'trip')
    assert.strictEqual(line?.type, 'line')
    const steps = await new DirectionsStepsHarness(ember()).steps()
    assert.strictEqual(steps.length, 2)
    assert.ok(steps[0]!.includes('Head north'))
    assert.ok(steps[0]!.includes('1.0 km'))

    await Probe.at(ember(), 'second').click()
    await Probe.at(ember(), 'selected').text().should.equal('1')
    const second = (await source.getData()) as GeoJSON.FeatureCollection<GeoJSON.LineString>
    assert.deepEqual(second.features[0]!.geometry.coordinates[0], [1, 1])

    state.mode = 'walk'
    await settled()
    assert.deepEqual(
      calls.map(call => call.mode),
      ['drive', 'walk'],
    )
    // New routes select the first one.
    await Probe.at(ember(), 'selected').text().should.equal('0')
  })

  test('directions wait for two waypoints', async function (assert) {
    const { provider, calls } = fakeRouting()
    const one: [number, number][] = [[0, 0]]
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 600px; height: 400px" as |map|>
          <map.Directions @provider={{provider}} @waypoints={{one}} as |d|>
            <p data-testid="count">{{d.routes.length}}</p>
          </map.Directions>
        </MeridianMap>
      </template>,
    )
    assert.strictEqual(calls.length, 0)
    await Probe.at(ember(), 'count').text().should.equal('0')
  })

  test('DirectionsSteps yields each step to a block', async function () {
    const r = route([
      [0, 0],
      [1, 1],
    ])
    await render(
      <template>
        <DirectionsSteps @route={{r}} as |step|><b
            data-testid="step"
          >{{step.maneuver}}</b></DirectionsSteps>
      </template>,
    )
    await new DirectionsStepsHarness(ember()).stepCount().should.equal(2)
    await Probe.at(ember(), 'step', [role('list', { name: 'Route steps' })])
      .count()
      .should.equal(2)
  })

  test('the formatters give short text', function (assert) {
    assert.strictEqual(formatDistance(234), '234 m')
    assert.strictEqual(formatDistance(1234), '1.2 km')
    assert.strictEqual(formatDistance(23456), '23 km')
    assert.strictEqual(formatDuration(40), '1 min')
    assert.strictEqual(formatDuration(600), '10 min')
    assert.strictEqual(formatDuration(5400), '1 h 30 min')
  })
})
