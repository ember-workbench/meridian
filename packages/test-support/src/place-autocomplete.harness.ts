import { ComponentHarness, Harness, createQuery, role } from '@harnessed-ts/core'
import type { EnvConfig, Query, Selector } from '@harnessed-ts/core'
import { withName } from './named'

/**
 * A `<PlaceAutocomplete>`: a `combobox` input with a `listbox` of places (the WAI-ARIA combobox
 * pattern). The list, the empty state and the error are next to the input, in the same scope:
 * with two search boxes on one screen, give a `parentScope` that holds one of them.
 */
@Harness({ host: role('combobox') })
export class PlaceAutocompleteHarness extends ComponentHarness {
  /** The search box with this accessible name (its `aria-label` or `<label>`). */
  static named(env: EnvConfig, name: string | RegExp, parentScope: readonly Selector[] = []) {
    return withName(PlaceAutocompleteHarness, 'combobox', env, name, parentScope)
  }

  #near(selector: Selector): Query {
    return createQuery(this._env, this._parentScope, selector)
  }

  get #options(): Query {
    return createQuery(this._env, [...this._parentScope, role('listbox')], role('option'))
  }

  /** Types the text, as a person does. The search runs after its debounce. */
  async type(text: string): Promise<void> {
    await this.self.fill(text)
  }

  /** The text in the input. */
  async value(): Promise<string> {
    return this.self.inputValue()
  }

  /** The `placeholder` of the input, or `null`. */
  async placeholder(): Promise<string | null> {
    return this.self.attribute('placeholder')
  }

  /** The `aria-autocomplete` of the input: `'list'` for this combobox. */
  async ariaAutocomplete(): Promise<string | null> {
    return this.self.attribute('aria-autocomplete')
  }

  /** `true` when the list of places (the `listbox`) is on the screen. */
  async isListShown(): Promise<boolean> {
    return (await this.#near(role('listbox')).count()) > 0
  }

  /** `true` when the `aria-controls` of the input is the id of the list on the screen. */
  async controlsList(): Promise<boolean> {
    const controls = await this.self.attribute('aria-controls')
    if (!controls || !(await this.isListShown())) return false
    return (await this.#near(role('listbox')).attribute('id')) === controls
  }

  /** The text of the option that the `aria-activedescendant` of the input names, or `null`. */
  async activeDescendant(): Promise<string | null> {
    const id = await this.self.attribute('aria-activedescendant')
    if (!id || (await this.#options.count()) === 0) return null
    const named = await this.#options.filter(async option => (await option.attribute('id')) === id)
    return named[0] ? (await named[0].text()).trim() : null
  }

  /** `true` while the popup shows places, the empty state or an error. */
  async isExpanded(): Promise<boolean> {
    return (await this.self.attribute('aria-expanded')) === 'true'
  }

  /** The accessible name of the list of places, or `null` when the list is closed. */
  async listLabel(): Promise<string | null> {
    const list = this.#near(role('listbox'))
    return (await list.count()) > 0 ? list.attribute('aria-label') : null
  }

  /** The text of each place in the list, in order. Empty when the list is closed. */
  async options(): Promise<string[]> {
    if ((await this.#options.count()) === 0) return []
    return (await this.#options.texts()).map(text => text.trim())
  }

  /** The text of the option that the arrow keys selected, or `null`. */
  async activeOption(): Promise<string | null> {
    const active = await this.#options.filter(
      async option => (await option.attribute('aria-selected')) === 'true',
    )
    return active[0] ? (await active[0].text()).trim() : null
  }

  /** Clicks the place whose text matches. */
  async select(name: string | RegExp): Promise<void> {
    await createQuery(
      this._env,
      [...this._parentScope, role('listbox')],
      role('option', { name }),
    ).click()
  }

  /** Presses a key in the input: `ArrowDown`, `ArrowUp`, `Enter` or `Escape`. */
  async press(key: string): Promise<void> {
    await this.self.press(key)
  }

  /** The text of the empty state (`:empty` block), or `null`. */
  async emptyText(): Promise<string | null> {
    const status = this.#near(role('status'))
    return (await status.count()) > 0 ? (await status.text()).trim() : null
  }

  /** The text of the error (`:error` block, or the message), or `null`. */
  async error(): Promise<string | null> {
    const alert = this.#near(role('alert'))
    return (await alert.count()) > 0 ? (await alert.text()).trim() : null
  }
}

/** `<map.GeocoderControl>`: a place search box named "Search places" in a map control. */
@Harness({ host: role('combobox', { name: 'Search places' }) })
export class GeocoderControlHarness extends PlaceAutocompleteHarness {}
