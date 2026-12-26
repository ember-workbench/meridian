import { module, test } from 'qunit'
import { render } from '@ember/test-helpers'
import { hash } from '@ember/helper'
import { ember } from '@harnessed-ts/ember'
import { DirectionsSteps, MeridianMap } from '@meridian-ts/ember'
import { DirectionsStepsHarness, PopupHarness } from '@meridian-ts/test-support'
import { EMPTY_STYLE, setupRenderingTest } from 'test-app/tests/helpers'
import { route } from 'test-app/tests/helpers/providers'

// The roles and names that the harnesses of @meridian-ts/test-support find (ADR 0013).
module('Integration | ARIA of the harness hosts', function (hooks) {
  setupRenderingTest(hooks)

  test('a popup is a dialog named "Map popup", and @label changes the name', async function () {
    await render(
      <template>
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          <map.Popup @lngLat={{hash lat=0 lng=0}}>one</map.Popup>
          <map.Popup @lngLat={{hash lat=1 lng=1}} @label="Store details">two</map.Popup>
        </MeridianMap>
      </template>,
    )
    await new PopupHarness(ember()).text().should.equal('one')
    await PopupHarness.named(ember(), 'Store details').text().should.equal('two')
  })

  test('the steps list is named "Route steps", and aria-label changes the name', async function () {
    const r = route([
      [0, 0],
      [1, 1],
    ])
    await render(
      <template>
        <DirectionsSteps @route={{r}} />
        <DirectionsSteps @route={{r}} aria-label="Steps to the store" />
      </template>,
    )
    await new DirectionsStepsHarness(ember()).count().should.equal(1)
    await DirectionsStepsHarness.named(ember(), 'Steps to the store').count().should.equal(1)
  })
})
