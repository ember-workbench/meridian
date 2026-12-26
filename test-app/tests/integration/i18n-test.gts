import { module, test } from 'qunit'
import { render } from '@ember/test-helpers'
import { hash } from '@ember/helper'
import { ember } from '@harnessed-ts/ember'
import { pseudo } from 'msgid'
import { DirectionsSteps, MeridianMap, PlaceAutocomplete, messages } from '@meridian-ts/ember'
import {
  DirectionsStepsHarness,
  PlaceAutocompleteHarness,
  PopupHarness,
} from '@meridian-ts/test-support'
import { EMPTY_STYLE, setupRenderingTest } from 'test-app/tests/helpers'
import { fakeGeocoding, place, route } from 'test-app/tests/helpers/providers'

// The built-in strings of @meridian-ts/ember go through the translator of the app
// (`translator:main`, the msgid contract): msgid's pseudo-locale wraps each name. An argument still beats the translator.
// msgid's pseudo-locale: each translated string is `⟦` + accented English + `⟧`.
const translator = pseudo()

module('Integration | i18n', function (hooks) {
  setupRenderingTest(hooks)

  hooks.beforeEach(function () {
    this.owner.register('translator:main', translator, { instantiate: false })
  })

  test('a translator changes the names of the steps, the popup, the place list and the geocoder', async function () {
    const r = route([
      [0, 0],
      [1, 1],
    ])
    const { provider } = fakeGeocoding([place('Stanley Park')])
    const onSelect = () => {}
    await render(
      <template>
        <DirectionsSteps @route={{r}} />
        <label for="where">Where</label>
        <PlaceAutocomplete
          @provider={{provider}}
          @onSelect={{onSelect}}
          @debounce={{0}}
          id="where"
        />
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          <map.Popup @lngLat={{hash lat=0 lng=0}}>one</map.Popup>
          <map.GeocoderControl @provider={{provider}} @debounce={{0}} />
        </MeridianMap>
      </template>,
    )
    await DirectionsStepsHarness.named(
      ember(),
      translator.t(messages.directionsStepsLabel),
    ).stepCount.should.be.above(0)
    await PopupHarness.named(ember(), translator.t(messages.popupLabel)).text.should.equal('one')
    const search = PlaceAutocompleteHarness.named(ember(), 'Where')
    await search.type('stan')
    await search.listLabel.should.equal(translator.t(messages.placeAutocompleteListLabel))
    await PlaceAutocompleteHarness.named(
      ember(),
      translator.t(messages.geocoderControlLabel),
    ).value.should.equal('')
  })

  test('an argument beats the translator', async function () {
    const r = route([
      [0, 0],
      [1, 1],
    ])
    await render(
      <template>
        <DirectionsSteps @route={{r}} aria-label="Steps to the store" />
        <MeridianMap @mapStyle={{EMPTY_STYLE}} style="width: 400px; height: 300px" as |map|>
          <map.Popup @lngLat={{hash lat=0 lng=0}} @label="Store">one</map.Popup>
        </MeridianMap>
      </template>,
    )
    await DirectionsStepsHarness.named(ember(), 'Steps to the store').stepCount.should.be.above(0)
    await PopupHarness.named(ember(), 'Store').text.should.equal('one')
  })
})
