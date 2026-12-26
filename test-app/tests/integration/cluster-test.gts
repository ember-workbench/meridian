import { module, test } from 'qunit'
import { render, settled } from '@ember/test-helpers'
import { hash } from '@ember/helper'
import { ember } from '@harnessed-ts/ember'
import { MeridianMap } from '@meridian-ts/ember'
import { Probe } from 'test-app/tests/helpers/probe.harness'
import { capture, EMPTY_STYLE, idle, setupRenderingTest } from 'test-app/tests/helpers'

const feature = (lng: number, lat: number, name: string) => ({
  type: 'Feature' as const,
  properties: { name },
  geometry: { type: 'Point' as const, coordinates: [lng, lat] },
})

// Three points near each other, and one far away.
const DATA = {
  type: 'FeatureCollection' as const,
  features: [
    feature(0, 0, 'a'),
    feature(0.01, 0.01, 'b'),
    feature(0.02, 0, 'c'),
    feature(40, 30, 'far'),
  ],
}

module('Integration | Cluster', function (hooks) {
  setupRenderingTest(hooks)

  test('it yields the clusters and the single points in view', async function (assert) {
    const c = capture()
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @initialViewState={{hash lng=20 lat=15 zoom=1}}
          @onLoad={{c.onLoad}}
          style="width: 600px; height: 400px"
          as |map|
        >
          <map.Cluster @id="stops" @data={{DATA}} @radius={{60}} as |cluster|>
            <cluster.Layer @id="cluster-dots" @type="circle" />
            {{#each cluster.clusters as |item|}}
              <map.Marker @lngLat={{item.location}}>
                <span data-testid="cluster">{{item.count}}</span>
              </map.Marker>
            {{/each}}
            {{#each cluster.points as |point|}}
              <map.Marker @lngLat={{point.location}}>
                <span data-testid="point">{{point.properties.name}}</span>
              </map.Marker>
            {{/each}}
          </map.Cluster>
        </MeridianMap>
      </template>,
    )
    await idle(c.map)
    await settled()
    const cluster = Probe.at(ember(), 'cluster')
    const point = Probe.at(ember(), 'point')
    await cluster.count().should.equal(1)
    await cluster.text().should.equal('3')
    await point.count().should.equal(1)
    await point.text().should.equal('far')
    assert.strictEqual(c.map.getLayer('cluster-dots')?.source, 'stops')
  })

  test('expand moves the camera to the zoom where the cluster opens', async function (assert) {
    const c = capture()
    let expand!: () => Promise<void>
    const keep = (fn: (item: never) => Promise<void>, item: unknown) => {
      expand = () => fn(item as never)
    }
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @initialViewState={{hash lng=0 lat=0 zoom=1}}
          @onLoad={{c.onLoad}}
          style="width: 600px; height: 400px"
          as |map|
        >
          <map.Cluster @data={{DATA}} as |cluster|>
            {{#each cluster.clusters as |item|}}
              {{keep cluster.expand item}}
            {{/each}}
          </map.Cluster>
        </MeridianMap>
      </template>,
    )
    await idle(c.map)
    await settled()
    const moved = c.map.once('moveend')
    await expand()
    await moved
    assert.ok(c.map.getZoom() > 1, `zoom is ${c.map.getZoom()}`)
  })

  test('it yields each point one time, by its id or by its position and properties', async function (assert) {
    const c = capture()
    const data = {
      type: 'FeatureCollection' as const,
      features: [
        { ...feature(0, 0, 'a'), id: 1 },
        { ...feature(0, 0, 'a'), id: 2 },
        feature(0, 0, 'b'),
        feature(0, 0, 'c'),
      ],
    }
    await render(
      <template>
        <MeridianMap
          @mapStyle={{EMPTY_STYLE}}
          @initialViewState={{hash lng=0 lat=0 zoom=3}}
          @onLoad={{c.onLoad}}
          style="width: 600px; height: 400px"
          as |map|
        >
          <map.Cluster @data={{data}} @maxZoom={{1}} as |cluster|>
            {{#each cluster.points as |point|}}
              <span data-test-point>{{point.properties.name}}</span>
            {{/each}}
          </map.Cluster>
        </MeridianMap>
      </template>,
    )
    await idle(c.map)
    await settled()
    const names = [...document.querySelectorAll('[data-test-point]')].map(e => e.textContent)
    // The point at 0, 0 is in four tiles.
    assert.deepEqual(names.sort(), ['a', 'a', 'b', 'c'])
  })
})
