import { ComponentHarness, Harness, createQuery, role } from '@harnessed-ts/core'
import type { Query } from '@harnessed-ts/core'

/**
 * `<WaybackTimeline>`: a `group` named "Imagery timeline". The `bar` design has a slider, and the
 * `compact` design has a list of dates.
 */
@Harness({ host: role('group', { name: 'Imagery timeline' }) })
export class WaybackTimelineHarness extends ComponentHarness {
  get #slider(): Query {
    return this.elementBy(role('slider', { name: 'Imagery release' }))
  }

  get #list(): Query {
    return this.elementBy(role('combobox', { name: 'Imagery release' }))
  }

  get #switch(): Query {
    return this.elementBy(role('switch'))
  }

  /** The date of the release on the map, as the control shows it, for example "May 1, 2024". */
  async date(): Promise<string> {
    if ((await this.#slider.count()) > 0)
      return (await this.#slider.attribute('aria-valuetext')) ?? ''
    const [value] = await this.#list.selectedOptions()
    const options = await this.elementBy(role('option')).filter(
      async option => (await option.attribute('value')) === value,
    )
    return options[0] ? (await options[0].text()).replace('(changed)', '').trim() : ''
  }

  async previous(): Promise<void> {
    await this.elementBy(role('button', { name: 'Previous release' })).click()
  }

  async next(): Promise<void> {
    await this.elementBy(role('button', { name: 'Next release' })).click()
  }

  /** Starts the playback. It goes to the next release after the tiles of the map load. */
  async play(): Promise<void> {
    await this.elementBy(role('button', { name: 'Play' })).click()
  }

  async pause(): Promise<void> {
    await this.elementBy(role('button', { name: 'Pause' })).click()
  }

  async isPlaying(): Promise<boolean> {
    return (await this.elementBy(role('button', { name: 'Pause' })).count()) > 0
  }

  /** Sets the playback speed: 1, 2 or 4 (the `bar` design only). */
  async setSpeed(speed: 1 | 2 | 4): Promise<void> {
    await this.elementBy(role('button', { name: `${speed}×` })).click()
  }

  /** Presses a key on the slider: an arrow key, `Home` or `End`. */
  async press(key: string): Promise<void> {
    await this.#slider.press(key)
  }

  /** Selects a release in the list of the `compact` design, by its value (the release id). */
  async select(id: string): Promise<void> {
    await this.#list.selectOption(id)
  }

  /** `true` when the timeline can find the changes at the map centre. */
  async hasChangesOnly(): Promise<boolean> {
    return (await this.#switch.count()) > 0
  }

  async changesOnly(): Promise<boolean> {
    return (await this.#switch.attribute('aria-checked')) === 'true'
  }

  /** Turns "Changes here only" on or off. */
  async toggleChangesOnly(): Promise<void> {
    await this.#switch.click()
  }

  /** The text of the loading state or the error, or `null`. */
  async status(): Promise<string | null> {
    for (const name of ['alert', 'status']) {
      const status = this.elementBy(role(name))
      if ((await status.count()) > 0) return (await status.text()).trim()
    }
    return null
  }
}

/**
 * `<WaybackSwipe>`: the divider, a `separator` named "Swipe position". The lists of the two
 * sides are next to it, in the same scope.
 */
@Harness({ host: role('separator', { name: 'Swipe position' }) })
export class WaybackSwipeHarness extends ComponentHarness {
  #near(name: string): Query {
    return createQuery(this._env, this._parentScope, role('combobox', { name }))
  }

  /** The position of the divider, from 0 (left edge) to 100 (right edge). */
  async position(): Promise<number> {
    return Number(await this.self.attribute('aria-valuenow'))
  }

  /** Presses a key on the divider: `ArrowLeft`, `ArrowRight`, `Home` or `End`. */
  async press(key: string): Promise<void> {
    await this.self.press(key)
  }

  /** Selects the release of the left side, by its id. */
  async selectLeft(id: string): Promise<void> {
    await this.#near('Left release').selectOption(id)
  }

  async selectRight(id: string): Promise<void> {
    await this.#near('Right release').selectOption(id)
  }

  /** The id of the release of the left side. */
  async left(): Promise<string> {
    return this.#near('Left release').inputValue()
  }

  async right(): Promise<string> {
    return this.#near('Right release').inputValue()
  }
}

/**
 * `<WaybackChanges>`: a `region` named "Changes here", with the releases in which the imagery
 * at the map centre changed. The capture popup is a `dialog` named "Capture details".
 */
@Harness({ host: role('region', { name: 'Changes here' }) })
export class WaybackChangesHarness extends ComponentHarness {
  get #items(): Query {
    return this.elementBy(role('button'))
  }

  get #capture(): Query {
    return createQuery(this._env, [], role('dialog', { name: 'Capture details' }))
  }

  /** The text of each change, newest first: the date of each release. */
  async changes(): Promise<string[]> {
    if ((await this.#items.count()) === 0) return []
    return (await this.#items.texts()).map(text => text.replace(/\s+/g, ' ').trim())
  }

  /** Shows the release whose text matches. */
  async select(name: string | RegExp): Promise<void> {
    await this.elementBy(role('button', { name })).click()
  }

  /** The text of the release on the map, or `null` when it is not in the list. */
  async current(): Promise<string | null> {
    const current = await this.#items.filter(
      async item => (await item.attribute('aria-current')) === 'true',
    )
    return current[0] ? (await current[0].text()).replace(/\s+/g, ' ').trim() : null
  }

  /** The text of the summary line, for example "2 of 3 releases changed at this place." */
  async summary(): Promise<string> {
    return (await this.elementBy(role('status')).text()).trim()
  }

  /** The text of the capture popup, or `null` when it is closed. */
  async capture(): Promise<string | null> {
    if ((await this.#capture.count()) === 0) return null
    // The close button of the popup shows "×".
    return (await this.#capture.text()).replace('×', '').replace(/\s+/g, ' ').trim()
  }
}
