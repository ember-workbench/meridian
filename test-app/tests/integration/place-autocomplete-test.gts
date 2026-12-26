import { module, test } from 'qunit'
import { fillIn, render, waitFor } from '@ember/test-helpers'
import { ember } from '@harnessed-ts/ember'
import { role } from '@harnessed-ts/core'
import { PlaceAutocompleteHarness } from '@meridian-ts/test-support'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import type { Place } from '@meridian-ts/core'
import { PlaceAutocomplete } from '@meridian-ts/ember'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { Probe } from 'test-app/tests/helpers/probe.harness'
import { fakeGeocoding, place } from 'test-app/tests/helpers/providers'

const PLACES = [place('Stanley Park', -123.14, 49.3), place('Stanley Cup Bar', -123.1, 49.28)]

module('Integration | PlaceAutocomplete', function (hooks) {
  setupRenderingTest(hooks)

  test('it is a combobox that lists the places of the provider', async function (assert) {
    const { provider, calls } = fakeGeocoding(PLACES)
    const onSelect = () => {}
    await render(
      <template>
        <PlaceAutocomplete
          @provider={{provider}}
          @onSelect={{onSelect}}
          @debounce={{0}}
          placeholder="Find"
        />
      </template>,
    )
    const search = new PlaceAutocompleteHarness(ember())
    await search.isExpanded().should.be.false()
    await search.ariaAutocomplete().should.equal('list')
    await search.placeholder().should.equal('Find')
    await search.isListShown().should.be.false()

    await search.type('stan')
    await search.isExpanded().should.be.true()
    await search.options().should.eql(['Stanley Park, Testland', 'Stanley Cup Bar, Testland'])
    await search.controlsList().should.be.true()
    assert.deepEqual(
      calls.map(c => c.text),
      ['stan'],
    )
    await a11yAudit()
  })

  test('it makes no request for text shorter than @minLength', async function (assert) {
    const { provider, calls } = fakeGeocoding(PLACES)
    const onSelect = () => {}
    await render(
      <template>
        <PlaceAutocomplete
          @provider={{provider}}
          @onSelect={{onSelect}}
          @debounce={{0}}
          @minLength={{3}}
        />
      </template>,
    )
    const search = new PlaceAutocompleteHarness(ember())
    await search.type('st')
    assert.strictEqual(calls.length, 0)
    await search.isListShown().should.be.false()
  })

  test('the arrow keys move the active option, and Enter selects it', async function (assert) {
    const { provider } = fakeGeocoding(PLACES)
    const selected: Place[] = []
    const onSelect = (p: Place) => selected.push(p)
    await render(
      <template>
        <PlaceAutocomplete @provider={{provider}} @onSelect={{onSelect}} @debounce={{0}} />
      </template>,
    )
    const search = new PlaceAutocompleteHarness(ember())
    await search.type('stan')
    await search.press('ArrowDown')
    await search.activeDescendant().should.equal('Stanley Park, Testland')
    await search.activeOption().should.equal('Stanley Park, Testland')
    await search.press('ArrowDown')
    await search.press('ArrowDown')
    // It wraps.
    await search.activeOption().should.equal('Stanley Park, Testland')
    await search.press('ArrowUp')
    await search.activeOption().should.equal('Stanley Cup Bar, Testland')
    await search.press('Enter')

    assert.deepEqual(
      selected.map(p => p.name),
      ['Stanley Cup Bar'],
    )
    await search.value().should.equal('Stanley Cup Bar, Testland')
    await search.isListShown().should.be.false()
    await search.isExpanded().should.be.false()
  })

  test('a click selects, and Escape closes the list', async function (assert) {
    const { provider } = fakeGeocoding(PLACES)
    const selected: Place[] = []
    const onSelect = (p: Place) => selected.push(p)
    await render(
      <template>
        <PlaceAutocomplete @provider={{provider}} @onSelect={{onSelect}} @debounce={{0}} />
      </template>,
    )
    const search = new PlaceAutocompleteHarness(ember())
    await search.type('stan')
    await search.press('Escape')
    await search.isListShown().should.be.false()
    await search.type('stanl')
    await search.select(/Stanley Park/)
    assert.strictEqual(selected[0]?.name, 'Stanley Park')
  })

  test('the blocks render an option, the empty state and the error', async function () {
    const { provider } = fakeGeocoding(PLACES)
    const onSelect = () => {}
    await render(
      <template>
        <PlaceAutocomplete @provider={{provider}} @onSelect={{onSelect}} @debounce={{0}}>
          <:option as |p active|><i
              data-testid="custom"
              data-active={{active}}
            >{{p.name}}</i></:option>
          <:empty><span data-testid="empty">Nothing</span></:empty>
          <:error as |e|><span data-testid="error">{{e.message}}</span></:error>
        </PlaceAutocomplete>
      </template>,
    )
    const search = new PlaceAutocompleteHarness(ember())
    await search.type('stan')
    await Probe.at(ember(), 'custom', [role('listbox')])
      .count()
      .should.equal(2)
    await search.type('zzz')
    await Probe.at(ember(), 'empty').text().should.equal('Nothing')
    await search.emptyText().should.equal('Nothing')
    await search.type('fail')
    await Probe.at(ember(), 'error').text().should.equal('provider failed')
    await search.error().should.equal('provider failed')
  })

  test('@search replaces the provider', async function (assert) {
    const search = async (text: string) => [place(`Result for ${text}`)]
    const onSelect = () => {}
    await render(
      <template>
        <PlaceAutocomplete @search={{search}} @onSelect={{onSelect}} @debounce={{0}} />
      </template>,
    )
    const box = new PlaceAutocompleteHarness(ember())
    await box.type('abc')
    assert.deepEqual(await box.options(), ['Result for abc, Testland'])
  })

  test('the box has data attributes for its state', async function (assert) {
    let answer!: (places: Place[]) => void
    const search = () => new Promise<Place[]>(resolve => (answer = resolve))
    const onSelect = () => {}
    await render(
      <template>
        <PlaceAutocomplete @search={{search}} @onSelect={{onSelect}} @debounce={{0}} />
      </template>,
    )
    const box = '.meridian-autocomplete'
    assert.dom(box).doesNotHaveAttribute('data-open')
    assert.dom(box).doesNotHaveAttribute('data-loading')
    const typed = fillIn('input', 'stan')
    await waitFor(`${box}[data-loading="true"]`)
    assert.dom(box).doesNotHaveAttribute('data-open')
    answer(PLACES)
    await typed
    assert.dom(box).doesNotHaveAttribute('data-loading')
    assert.dom(box).hasAttribute('data-open', 'true')
    assert.dom('[role="option"]').hasAttribute('aria-selected', 'false')
  })
})
