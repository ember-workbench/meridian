import { module, test } from 'qunit'
import { visit } from '@ember/test-helpers'
import { setupApplicationTest } from 'ember-qunit'
import { role } from '@harnessed-ts/core'
import { ember } from '@harnessed-ts/ember'
import { PaletteHarness, ScribeHarness } from '@scribe-ts/test-support'

// Harnessed 0.10 `.should` does not count as a QUnit assertion, so each test has at least one
// `assert.harness` check.
module('Acceptance | guide palette', function (hooks) {
  setupApplicationTest(hooks)

  test('Mod+K opens the palette, and a hit opens its page', async function (assert) {
    await visit('/')
    const palette = new PaletteHarness(ember())
    await assert.harness(palette).isAbsent()

    await ScribeHarness.at(ember(), role('main')).self.press('ControlOrMeta+k')
    await palette.type('terrain globe')
    await palette.labels.should.include('The map › Terrain and globe')

    await palette.choose('The map › Terrain and globe')
    await assert.harness(palette).isAbsent()
    const title = ScribeHarness.at(ember(), role('heading', { level: 1 }))
    await title.text.should.equal('Terrain and globe')
  })

  test('the search button opens the palette on a section of a page', async function (assert) {
    await visit('/')
    await ScribeHarness.at(ember(), role('button', { name: /^Search/ })).self.click()
    const palette = new PaletteHarness(ember())
    await assert.harness(palette).isPresent()
    await palette.type('open a cluster')
    await palette.labels.should.include('The map › Clusters › Open a cluster')
  })
})
