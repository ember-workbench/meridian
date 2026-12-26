import { module, test } from 'qunit'
import { visit } from '@ember/test-helpers'
import { setupApplicationTest } from 'ember-qunit'
import { role } from '@harnessed-ts/core'
import { ember } from '@harnessed-ts/ember'
import { PaletteHarness, ScribeHarness } from '@scribe-ts/test-support'

/** The search control of the shared header. */
const SEARCH = role('link', { name: 'Search this site and the Workbench' })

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

  test('the search of the header opens the palette on a section of a page', async function (assert) {
    await visit('/')
    await ScribeHarness.at(ember(), SEARCH).self.click()
    const palette = new PaletteHarness(ember())
    await assert.harness(palette).isPresent()
    await palette.type('open a cluster')
    await palette.labels.should.include('The map › Clusters › Open a cluster')
  })

  test('on ember-workbench.dev the palette of the Workbench takes its place', async function (assert) {
    // The type keeps the browser from loading the script.
    const boot = document.createElement('script')
    boot.type = 'text/plain'
    boot.src = '/command-palette/boot.js'
    document.head.append(boot)
    let taken: boolean | undefined
    // The link of the control must not leave the test page.
    const stay = (event: Event) => {
      taken = event.defaultPrevented
      event.preventDefault()
    }
    window.addEventListener('click', stay)
    try {
      await visit('/')
      const palette = new PaletteHarness(ember())
      await ScribeHarness.at(ember(), role('main')).self.press('ControlOrMeta+k')
      await assert.harness(palette).isAbsent()
      await ScribeHarness.at(ember(), SEARCH).self.click()
      await assert.harness(palette).isAbsent()
      assert.false(taken, 'the guide leaves the click to the Workbench')
    } finally {
      window.removeEventListener('click', stay)
      boot.remove()
    }
  })
})
