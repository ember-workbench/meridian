import { module, test } from 'qunit'
import { fillIn, render, waitFor } from '@ember/test-helpers'
import { ember } from '@harnessed-ts/ember'
import { PlaceAutocompleteHarness } from '@meridian-ts/test-support'
import { a11yAudit } from 'ember-a11y-testing/test-support'
import type { Place } from '@meridian-ts/core'
import { PlaceAutocomplete } from '@meridian-ts/ember'
import { setupRenderingTest } from 'test-app/tests/helpers'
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
    assert.dom('input[role="combobox"]').hasAttribute('aria-expanded', 'false')
    assert.dom('input').hasAttribute('aria-autocomplete', 'list')
    assert.dom('input').hasAttribute('placeholder', 'Find')
    assert.dom('[role="listbox"]').doesNotExist()

    await search.type('stan')
    assert.dom('input').hasAttribute('aria-expanded', 'true')
    assert.dom('[role="listbox"] [role="option"]').exists({ count: 2 })
    assert.deepEqual(await search.options(), [
      'Stanley Park, Testland',
      'Stanley Cup Bar, Testland',
    ])
    assert.dom('[role="option"]:first-child').hasText('Stanley Park, Testland')
    const listId = document.querySelector('[role="listbox"]')!.id
    assert.dom('input').hasAttribute('aria-controls', listId)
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
    assert.dom('[role="listbox"]').doesNotExist()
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
    const first = document.querySelector('[role="option"]')!
    assert.dom('input').hasAttribute('aria-activedescendant', first.id)
    assert.dom(first).hasAttribute('aria-selected', 'true')
    await search.press('ArrowDown')
    await search.press('ArrowDown')
    assert.dom('[role="option"]:first-child').hasAttribute('aria-selected', 'true', 'it wraps')
    await search.press('ArrowUp')
    assert.dom('[role="option"]:last-child').hasAttribute('aria-selected', 'true')
    await search.press('Enter')

    assert.deepEqual(
      selected.map(p => p.name),
      ['Stanley Cup Bar'],
    )
    assert.strictEqual(await search.value(), 'Stanley Cup Bar, Testland')
    assert.dom('[role="listbox"]').doesNotExist()
    assert.dom('input').hasAttribute('aria-expanded', 'false')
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
    assert.dom('[role="listbox"]').doesNotExist()
    await search.type('stanl')
    await search.select(/Stanley Park/)
    assert.strictEqual(selected[0]?.name, 'Stanley Park')
  })

  test('the blocks render an option, the empty state and the error', async function (assert) {
    const { provider } = fakeGeocoding(PLACES)
    const onSelect = () => {}
    await render(
      <template>
        <PlaceAutocomplete @provider={{provider}} @onSelect={{onSelect}} @debounce={{0}}>
          <:option as |p active|><i data-test-custom data-active={{active}}>{{p.name}}</i></:option>
          <:empty><span data-test-empty>Nothing</span></:empty>
          <:error as |e|><span data-test-error>{{e.message}}</span></:error>
        </PlaceAutocomplete>
      </template>,
    )
    const search = new PlaceAutocompleteHarness(ember())
    await search.type('stan')
    assert.dom('[role="option"] [data-test-custom]').exists({ count: 2 })
    await search.type('zzz')
    assert.dom('[data-test-empty]').hasText('Nothing')
    assert.strictEqual(await search.emptyText(), 'Nothing')
    await search.type('fail')
    assert.dom('[data-test-error]').hasText('provider failed')
    assert.strictEqual(await search.error(), 'provider failed')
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
