import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { htmlSafe } from '@ember/template'
import { buildWaiter } from '@ember/test-waiters'
import type { ImageryRelease, ImageryTimeline } from '@meridian-ts/core'
import { query, type MapApi } from '@meridian-ts/ember'
import { BarView, CompactView } from './timeline-views.gts'
import { formatDate, MapView, pick, releasesOf } from './releases.ts'

const waiter = buildWaiter('@meridian-ts/wayback:playback')

/** The time that playback shows each release at 1×, after its tiles load. */
const STEP_MS = 1000

const percent = (value: number) => htmlSafe(`left: ${value}%`)

export interface WaybackTimelineSignature {
  Element: HTMLDivElement
  Args: {
    /** The value that `<MeridianMap>` yields. */
    map: MapApi
    timeline: ImageryTimeline
    /** The id of the release on the map. Default: the newest release. */
    release?: string
    /** Each change of the control calls it. */
    onReleaseChange?: (id: string) => void
    /** `bar` (default): a slider for the full width. `compact`: a list of dates. */
    variant?: 'bar' | 'compact'
  }
}

/**
 * The timeline of the releases: step, play, and (with `changesAt`) "Changes here only". The
 * playback goes to the next release only after the map loads the tiles in view.
 */
export default class WaybackTimeline extends Component<WaybackTimelineSignature> {
  private list = releasesOf(this, () => this.args.timeline)
  private view = new MapView(this, this.args.map.instance)
  private changes = query(this, {
    args: () => {
      const { timeline } = this.args
      return timeline.changesAt ? ([timeline, this.view.center, this.view.zoom] as const) : undefined
    },
    run: ([timeline, at, zoom], signal) =>
      timeline.changesAt?.(at, zoom, { signal }) ?? Promise.resolve([]),
  })

  @tracked private only = false
  @tracked private playing = false
  @tracked private speed: number = 1
  private dragging = false
  private wake?: () => void

  private get compact() {
    return this.args.variant === 'compact'
  }

  private get hasChanges() {
    return Boolean(this.args.timeline.changesAt)
  }

  /** The releases, the oldest first: the order of the slider. */
  private get chrono(): ImageryRelease[] {
    return [...(this.list.value ?? [])].reverse()
  }

  private get current(): ImageryRelease | undefined {
    return pick(this.list.value ?? [], this.args.release)
  }

  private get index(): number {
    const id = this.current?.id
    return this.chrono.findIndex(release => release.id === id)
  }

  private get changed(): Set<string> {
    return new Set((this.changes.value ?? []).map(release => release.id))
  }

  private isChanged = (release: ImageryRelease) => this.changed.has(release.id)

  /** The indexes that the buttons, the keys and the playback go to. */
  private get stops(): number[] {
    const all = this.chrono.map((_, index) => index)
    if (!this.only || this.changed.size === 0) return all
    return all.filter(index => this.changed.has(this.chrono[index]!.id))
  }

  private get note(): string {
    const changed = this.changed
    if (changed.size === 0 || !this.current) return ''
    if (changed.has(this.current.id)) return 'The imagery changed here in this release.'
    const same = this.chrono
      .slice(0, this.index)
      .reverse()
      .find(release => changed.has(release.id))
    return same ? `Same imagery here as ${formatDate(same.date)}.` : ''
  }

  private go(index: number | undefined): boolean {
    const release = index === undefined ? undefined : this.chrono[index]
    if (!release || index === this.index) return false
    this.args.onReleaseChange?.(release.id)
    return true
  }

  /** Goes to the next stop in the direction. `false` when there is none. */
  private step(direction: 1 | -1): boolean {
    const index = this.index
    const stops = direction > 0 ? this.stops : [...this.stops].reverse()
    return this.go(stops.find(stop => (direction > 0 ? stop > index : stop < index)))
  }

  private previous = () => this.step(-1)
  private next = () => this.step(1)

  private toggleOnly = () => {
    this.only = !this.only
  }

  private setSpeed = (speed: number) => {
    this.speed = speed
  }

  private onKey = (event: KeyboardEvent) => {
    const stops = this.stops
    const moves: Record<string, () => unknown> = {
      ArrowLeft: this.previous,
      ArrowDown: this.previous,
      ArrowRight: this.next,
      ArrowUp: this.next,
      Home: () => this.go(stops[0]),
      End: () => this.go(stops.at(-1)),
    }
    const move = moves[event.key]
    if (!move) return
    event.preventDefault()
    move()
  }

  private pointAt(event: PointerEvent) {
    const track = event.currentTarget as HTMLElement
    const box = track.getBoundingClientRect()
    const ratio = Math.min(1, Math.max(0, (event.clientX - box.left) / (box.width || 1)))
    this.go(Math.round(ratio * (this.chrono.length - 1)))
  }

  private onPointerDown = (event: PointerEvent) => {
    this.dragging = true
    ;(event.currentTarget as HTMLElement).setPointerCapture?.(event.pointerId)
    this.pointAt(event)
  }

  private onPointerMove = (event: PointerEvent) => {
    if (this.dragging) this.pointAt(event)
  }

  // `pointercancel` too: the browser can take the pointer, for example for a scroll.
  private onPointerUp = () => {
    this.dragging = false
  }

  private onSelect = (event: Event) => {
    this.args.onReleaseChange?.((event.target as HTMLSelectElement).value)
  }

  private toggle = () => {
    if (this.playing) {
      this.stop()
      return
    }
    if (this.index === this.stops.at(-1)) this.go(this.stops[0])
    this.playing = true
    void this.play(++this.run)
  }

  // Each playback has a number. A stop or a new play ends the old one, also while it waits.
  private run = 0

  private stop() {
    this.run++
    this.playing = false
    this.wake?.()
  }

  private async play(run: number) {
    const token = waiter.beginAsync()
    const live = () => run === this.run && !this.isDestroying
    try {
      while (live() && (await this.playStep(live))) {
        // Each step goes to the next release.
      }
    } finally {
      if (live()) this.playing = false
      waiter.endAsync(token)
    }
  }

  /** One step of the playback. `false` when the playback must end. */
  private async playStep(live: () => boolean): Promise<boolean> {
    await this.idle()
    if (!live()) return false
    await this.wait(STEP_MS / this.speed)
    if (!live()) return false
    const before = this.index
    if (!this.next()) return false
    // Let the app render the new `@release`. An app that does not accept it stops the play.
    await this.wait(0)
    return live() && this.index !== before
  }

  /** Waits until the map has loaded the tiles in view. */
  private idle(): Promise<void> {
    const map = this.args.map.instance
    if (map.loaded() || !this.args.map.context.alive) return Promise.resolve()
    return new Promise(resolve => {
      const done = () => {
        map.off('idle', done)
        resolve()
      }
      this.wake = done
      map.once('idle', done)
    })
  }

  private wait(ms: number): Promise<void> {
    return new Promise(resolve => {
      const timer = setTimeout(resolve, ms)
      this.wake = () => {
        clearTimeout(timer)
        resolve()
      }
    })
  }

  // The slider: the ticks of the releases, and a year label at the first release of each even year.
  private get ticks() {
    const last = Math.max(1, this.chrono.length - 1)
    return this.chrono.map((release, index) => {
      const year = release.date.slice(0, 4)
      const first = this.chrono[index - 1]?.date.slice(0, 4) !== year
      return {
        style: percent((index / last) * 100),
        changed: this.changed.has(release.id),
        year: first && Number(year) % 2 === 0 ? year : undefined,
      }
    })
  }

  private get position() {
    return (this.index / Math.max(1, this.chrono.length - 1)) * 100
  }

  private get max() {
    return this.chrono.length - 1
  }

  private get thumbStyle() {
    return percent(this.position)
  }

  private get rangeStyle() {
    return htmlSafe(`width: ${this.position}%`)
  }

  /** The releases of each year, the newest first, for the list of the compact design. */
  private get years() {
    const groups: { year: string; releases: ImageryRelease[] }[] = []
    for (const release of this.list.value ?? []) {
      if (this.hidden(release)) continue
      const year = release.date.slice(0, 4)
      if (groups.at(-1)?.year !== year) groups.push({ year, releases: [] })
      groups.at(-1)!.releases.push(release)
    }
    return groups
  }

  /** `true` when "Changes only" is on and the release is not a change or the current one. */
  private hidden(release: ImageryRelease): boolean {
    const changed = this.changed
    return this.only && changed.size > 0 && !changed.has(release.id) && release !== this.current
  }

  private get back(): string {
    const back = (this.list.value ?? []).findIndex(release => release.id === this.current?.id)
    return back === 0 ? 'Latest' : `${back} back`
  }

  override willDestroy() {
    super.willDestroy()
    this.stop()
  }

  <template>
    <div
      class="meridian-wayback-timeline"
      data-variant={{if this.compact "compact" "bar"}}
      role="group"
      aria-label="Imagery timeline"
      ...attributes
    >
      {{#if this.list.error}}
        <p class="meridian-wayback__status" role="alert">The imagery dates did not load.</p>
      {{else if this.current}}
        {{#if this.compact}}
          <CompactView
            @current={{this.current}}
            @back={{this.back}}
            @years={{this.years}}
            @isChanged={{this.isChanged}}
            @onSelect={{this.onSelect}}
            @playing={{this.playing}}
            @onPrevious={{this.previous}}
            @onToggle={{this.toggle}}
            @onNext={{this.next}}
            @hasChanges={{this.hasChanges}}
            @only={{this.only}}
            @onToggleOnly={{this.toggleOnly}}
            @note={{this.note}}
          />
        {{else}}
          <BarView
            @current={{this.current}}
            @note={{this.note}}
            @playing={{this.playing}}
            @onPrevious={{this.previous}}
            @onToggle={{this.toggle}}
            @onNext={{this.next}}
            @speed={{this.speed}}
            @onSpeed={{this.setSpeed}}
            @hasChanges={{this.hasChanges}}
            @only={{this.only}}
            @onToggleOnly={{this.toggleOnly}}
            @onPointerDown={{this.onPointerDown}}
            @onPointerMove={{this.onPointerMove}}
            @onPointerUp={{this.onPointerUp}}
            @rangeStyle={{this.rangeStyle}}
            @max={{this.max}}
            @index={{this.index}}
            @thumbStyle={{this.thumbStyle}}
            @onKey={{this.onKey}}
            @ticks={{this.ticks}}
          />
        {{/if}}
      {{else}}
        <p class="meridian-wayback__status" role="status">Loading imagery dates…</p>
      {{/if}}
    </div>
  </template>
}
