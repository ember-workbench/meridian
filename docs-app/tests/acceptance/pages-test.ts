import { module, test } from 'qunit'
import { click, findAll, visit } from '@ember/test-helpers'
import { setupApplicationTest } from 'ember-qunit'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import { ember } from '@harnessed-ts/ember'
import { SECTIONS } from 'docs-app/pages'
import { GuideHarness } from 'docs-app/tests/harnesses/guide.harness'

// Each page of the guide renders, with its examples, and passes the accessibility audit. The
// examples use an empty map style and recorded responses here, so no request leaves the suite.
// The audit covers the application only: not the test runner's own frame. The WebGL canvas of
// a map is not content that axe can read, and the map controls belong to MapLibre.
// A new object for each audit: axe changes the context object that it gets.
const auditContext = () => ({
  include: ['#ember-testing-container'],
  exclude: [
    '.maplibregl-canvas-container',
    '.maplibregl-control-container',
    // The connection frame of the test runner.
    'iframe[src*="/testem/"]',
  ],
})

/**
 * The first line of each code block of the page that has no colour. Shiki puts each line of a
 * block in a `span.line`, and each token of the line in a `span` with a colour. A `<pre>` in
 * the live part of an example shows the state of the demo, not code, so it stays plain.
 * shortcut: a harness selector cannot find the colour of a token span, so this reads the DOM;
 * move it to `GuideHarness` when the guide marks its highlighted blocks with a role or test id.
 */
function plainCodeBlocks(): string[] {
  const app = document.querySelector('#ember-testing')
  if (!app) throw new Error('the application is not on the screen')
  return [...app.querySelectorAll('pre')]
    .filter(pre => !pre.closest('.example__live'))
    .filter(pre => !pre.querySelector('code > span.line > span[style*="color"]'))
    .map(pre => (pre.textContent ?? '').trim().split('\n')[0] ?? '')
}

module('Acceptance | guide pages', function (hooks) {
  setupApplicationTest(hooks)

  test('the index lists each page', async function (assert) {
    await visit('/')
    const count = SECTIONS.reduce((total, section) => total + section.pages.length, 0)
    assert.ok(count > 0, 'the guide has pages')
    const guide = new GuideHarness(ember())
    await guide.title().should.equal('Meridian guide')
    await guide.contents().should.have.length(count)
    await a11yAudit(auditContext())
  })

  for (const section of SECTIONS) {
    for (const page of section.pages) {
      test(`${section.slug}/${page.slug} renders`, async function (assert) {
        await visit(`/${section.slug}/${page.slug}`)
        const guide = new GuideHarness(ember())
        await guide.title().should.equal(page.title)
        await guide.hasNavigation().should.be.true()
        assert.strictEqual(document.title, `${page.title} · Meridian guide`)
        assert.deepEqual(plainCodeBlocks(), [], 'each code block and example source has colour')
        await a11yAudit(auditContext())
      })
    }
  }

  test('map/escape-hatch: the count of the features shows, also when it is zero', async function (assert) {
    await visit('/map/escape-hatch')
    const count = findAll('button').find(button => button.textContent?.startsWith('Count'))!
    assert.strictEqual(count.textContent, 'Count the features')
    // The style of the test suite is empty, so the map has no features.
    await click(count)
    assert.strictEqual(count.textContent, 'Count the features: 0')
  })
})
