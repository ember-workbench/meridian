import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { fn } from '@ember/helper'
import { guidFor } from '@ember/object/internals'
import type { GeocodeOptions, Geocoding, Place } from '@meridian-ts/core'
import { translate } from '../i18n.ts'
import { messages } from '../messages.ts'
import { query } from '../query.ts'

export interface PlaceAutocompleteSignature {
  Element: HTMLInputElement
  Args: {
    /** An object with `autocomplete`, for example `meridian.geocoding`. */
    provider?: Pick<Geocoding, 'autocomplete'>
    /** A function that replaces `@provider`. */
    search?: (text: string, signal: AbortSignal) => Promise<Place[]>
    /** Options for `provider.autocomplete`: `limit`, `language`, `proximity`, `bbox`, `countries`. */
    options?: Omit<GeocodeOptions, 'signal'>
    onSelect: (place: Place) => void
    /** The text at the start. */
    value?: string
    /** Milliseconds. Default 250. */
    debounce?: number
    /** Default 2. */
    minLength?: number
    /** The accessible name of the list. Default "Places". */
    listLabel?: string
  }
  Blocks: {
    /** One option. Default: the label of the place. */
    option: [place: Place, active: boolean]
    /** Shown when the provider gives no places. */
    empty: []
    error: [error: Error]
  }
}

/** An attribute that is `"true"` or absent. */
const flag = (on: boolean) => (on ? 'true' : undefined)
/** An ARIA attribute that is always present. */
const ariaBoolean = (on: boolean) => (on ? 'true' : 'false')

/**
 * A place search box: a combobox (the WAI-ARIA pattern with a listbox popup). It has no styles;
 * `@meridian-ts/ember/theme.css` gives a default look. Attributes go to the `<input>`. The
 * input has no name of its own: give it an `aria-label`, or an `id` and a `<label for>`.
 */
export default class PlaceAutocomplete extends Component<PlaceAutocompleteSignature> {
  private id = guidFor(this)
  @tracked private text = this.args.value ?? ''
  @tracked private open = false
  @tracked private active = -1

  private results = query(this, {
    args: () => {
      const text = this.text.trim()
      const ready = this.open && text.length >= (this.args.minLength ?? 2)
      return ready ? ([text, this.args.provider, this.args.search] as const) : undefined
    },
    run: ([text, provider, search], signal) => {
      if (search) return search(text, signal)
      if (!provider) throw new Error('<PlaceAutocomplete> needs @provider or @search')
      return provider.autocomplete(text, { ...this.args.options, signal })
    },
    debounce: this.args.debounce ?? 250,
  })

  private get places(): Place[] {
    return this.results.value ?? []
  }

  private get error(): Error | undefined {
    const error = this.results.error
    if (error === undefined || error === null) return undefined
    return error instanceof Error ? error : new Error(String(error))
  }

  /**
   * `true` when the popup shows something: places, an error, or the `:empty` block. A template
   * knows if the consumer gave that block, so the template passes it.
   */
  private isExpanded = (hasEmptyBlock: boolean): boolean => {
    if (!this.open) return false
    if (this.error) return true
    return this.places.length > 0 || (hasEmptyBlock && this.results.value !== undefined)
  }

  private get listLabel(): string {
    return this.args.listLabel || translate(this, messages.placeAutocompleteListLabel)
  }

  private get listId(): string | undefined {
    return this.open && !this.error && this.places.length > 0 ? `${this.id}-list` : undefined
  }

  private get activeId(): string | undefined {
    return this.active >= 0 && this.active < this.places.length
      ? `${this.id}-option-${this.active}`
      : undefined
  }

  private optionId = (index: number) => `${this.id}-option-${index}`
  private isActive = (index: number) => index === this.active

  private input = (event: Event) => {
    this.text = (event.target as HTMLInputElement).value
    this.open = true
    this.active = -1
  }

  private keydown = (event: KeyboardEvent) => {
    if (event.key === 'Escape') {
      this.close()
    } else if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault()
      this.move(event.key === 'ArrowDown' ? 1 : -1)
    } else if (event.key === 'Enter' && this.activeId) {
      event.preventDefault()
      this.select(this.places[this.active]!)
    }
  }

  /** An arrow key opens the list when it is closed, then moves the active option. */
  private move(step: 1 | -1) {
    const count = this.places.length
    if (!this.open) {
      this.open = true
      return
    }
    if (count === 0) return
    // From "no option" (-1), ArrowUp goes to the last option.
    this.active =
      this.active === -1 && step === -1 ? count - 1 : (this.active + step + count) % count
  }

  private select = (place: Place) => {
    this.text = place.label
    this.open = false
    this.active = -1
    this.args.onSelect(place)
  }

  private close = () => {
    this.open = false
    this.active = -1
  }

  // `mousedown` on an option must not move focus out of the input: that closes the list
  // before the click arrives.
  private keepFocus = (event: Event) => event.preventDefault()

  <template>
    {{#let (this.isExpanded (has-block "empty")) as |expanded|}}
      <div
        class="meridian-autocomplete"
        data-open={{flag expanded}}
        data-loading={{flag this.results.isLoading}}
      >
        <input
          class="meridian-autocomplete__input"
          type="text"
          role="combobox"
          autocomplete="off"
          spellcheck="false"
          aria-autocomplete="list"
          aria-expanded={{ariaBoolean expanded}}
          aria-controls={{this.listId}}
          aria-activedescendant={{this.activeId}}
          value={{this.text}}
          {{on "input" this.input}}
          {{on "keydown" this.keydown}}
          {{on "blur" this.close}}
          ...attributes
        />
        {{#if expanded}}
          {{#if this.error}}
            <div class="meridian-autocomplete__status" role="alert">
              {{#if (has-block "error")}}
                {{yield this.error to="error"}}
              {{else}}
                {{this.error.message}}
              {{/if}}
            </div>
          {{else if this.places.length}}
            <ul
              class="meridian-autocomplete__list"
              id={{this.listId}}
              role="listbox"
              aria-label={{this.listLabel}}
            >
              {{#each this.places as |place index|}}
                {{! The keyboard works on the input, which owns the list (the combobox pattern). }}
                <li
                  class="meridian-autocomplete__option"
                  id={{this.optionId index}}
                  role="option"
                  aria-selected={{ariaBoolean (this.isActive index)}}
                  {{on "mousedown" this.keepFocus}}
                  {{on "click" (fn this.select place)}}
                >
                  {{#if (has-block "option")}}
                    {{yield place (this.isActive index) to="option"}}
                  {{else}}
                    {{place.label}}
                  {{/if}}
                </li>
              {{/each}}
            </ul>
          {{else}}
            <div class="meridian-autocomplete__status" role="status">{{yield to="empty"}}</div>
          {{/if}}
        {{/if}}
      </div>
    {{/let}}
  </template>
}
