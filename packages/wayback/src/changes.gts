import Component from '@glimmer/component'
import type { TOC } from '@ember/component/template-only'
import { tracked } from '@glimmer/tracking'
import { fn } from '@ember/helper'
import { on } from '@ember/modifier'
import type { ImageryCapture, ImageryRelease, ImageryTimeline } from '@meridian-ts/core'
import { query, type MapApi } from '@meridian-ts/ember'
import type { MapMouseEvent } from 'maplibre-gl'
import { eq } from './parts.gts'
import { formatDate, MapView, pick, releasesOf } from './releases.ts'

interface Point {
  lngLat: { lat: number; lng: number }
  zoom: number
}

const CaptureDetails: TOC<{
  Args: { loading: boolean; capture: ImageryCapture | undefined; current: ImageryRelease | undefined }
}> = <template>
  {{#if @loading}}
    <p class="meridian-wayback__muted">Loading…</p>
  {{else if @capture}}
    <div class="meridian-wayback__title">
      {{#if @capture.date}}
        Captured
        {{formatDate @capture.date}}
      {{else}}
        Capture details
      {{/if}}
    </div>
    {{#if @current}}
      <div>In release {{formatDate @current.date}}</div>
    {{/if}}
    <CaptureSource @capture={{@capture}} />
    {{#if @capture.resolution}}
      <div>Resolution: {{@capture.resolution}} m</div>
    {{/if}}
    {{#if @capture.accuracy}}
      <div>Accuracy: {{@capture.accuracy}} m</div>
    {{/if}}
  {{else}}
    <p class="meridian-wayback__muted">No capture details here.</p>
  {{/if}}
</template>

const CaptureSource: TOC<{ Args: { capture: ImageryCapture } }> = <template>
  {{#if @capture.provider}}
    <div>Source: {{@capture.provider}}</div>
  {{else if @capture.source}}
    <div>Source: {{@capture.source}}</div>
  {{/if}}
</template>

export interface WaybackChangesSignature {
  Element: HTMLElement
  Args: {
    /** The value that `<MeridianMap>` yields. */
    map: MapApi
    timeline: ImageryTimeline
    /** The id of the release on the map. Default: the newest release. */
    release?: string
    /** The user selected a change in the list. */
    onReleaseChange?: (id: string) => void
  }
}

/**
 * The change finder. With `changesAt`, a list of the releases in which the imagery at the map
 * centre changed; it searches again after each move. With `captureAt`, a click on the map
 * shows the capture details of the point in a popup.
 */
export default class WaybackChanges extends Component<WaybackChangesSignature> {
  private list = releasesOf(this, () => this.args.timeline)
  private view = new MapView(this, this.args.map.instance)
  @tracked private point?: Point

  private found = query(this, {
    args: () => {
      const { timeline } = this.args
      return timeline.changesAt ? ([timeline, this.view.center, this.view.zoom] as const) : undefined
    },
    run: async ([timeline, at, zoom], signal) => {
      // Only the dates: a capture request for each change after each move costs too much. A
      // click on the map gives the capture details of one point.
      const changes = (await timeline.changesAt?.(at, zoom, { signal })) ?? []
      return changes.map(release => ({ release }))
    },
  })

  private capture = query(this, {
    args: () => {
      const { timeline } = this.args
      const release = this.current
      return this.point && release && timeline.captureAt
        ? ([timeline, release, this.point] as const)
        : undefined
    },
    run: ([timeline, release, point], signal) =>
      timeline.captureAt?.(release, point.lngLat, point.zoom, { signal }) ??
      Promise.resolve(undefined),
  })

  constructor(owner: unknown, args: WaybackChangesSignature['Args']) {
    super(owner as never, args)
    args.map.instance.on('click', this.onClick)
  }

  private onClick = (event: MapMouseEvent) => {
    if (!this.args.timeline.captureAt) return
    const { lat, lng } = event.lngLat
    this.point = { lngLat: { lat, lng }, zoom: this.args.map.instance.getZoom() }
  }

  private close = () => {
    this.point = undefined
  }

  private get current(): ImageryRelease | undefined {
    return pick(this.list.value ?? [], this.args.release)
  }

  private get hasChanges() {
    return Boolean(this.args.timeline.changesAt)
  }

  private get items(): { release: ImageryRelease }[] {
    return this.found.value ?? []
  }

  private get summary(): string {
    if (this.found.isLoading) return 'Searching for changes…'
    const total = this.list.value?.length ?? 0
    return `${this.items.length} of ${total} releases changed at this place.`
  }

  private select = (id: string) => this.args.onReleaseChange?.(id)

  override willDestroy() {
    super.willDestroy()
    this.args.map.instance.off('click', this.onClick)
  }

  <template>
    {{#if this.hasChanges}}
      <section class="meridian-wayback-changes" aria-label="Changes here" ...attributes>
        <div class="meridian-wayback__row">
          <b class="meridian-wayback__title meridian-wayback__grow">Changes here</b>
          <span class="meridian-wayback__badge">{{this.items.length}}</span>
        </div>
        <p class="meridian-wayback__muted" role="status">{{this.summary}}</p>
        {{#if this.found.error}}
          <p class="meridian-wayback__status" role="alert">The changes did not load.</p>
        {{/if}}
        <ul class="meridian-wayback-changes__list">
          {{#each this.items as |item|}}
            <li>
              <button
                type="button"
                class="meridian-wayback-changes__item"
                aria-current={{if (eq item.release.id this.current.id) "true" "false"}}
                {{on "click" (fn this.select item.release.id)}}
              >
                <span class="meridian-wayback-changes__date">{{formatDate item.release.date}}</span>
              </button>
            </li>
          {{/each}}
        </ul>
      </section>
    {{/if}}
    {{#if this.point}}
      <@map.Popup
        @lngLat={{this.point.lngLat}}
        @label="Capture details"
        @className="meridian-wayback-capture"
        @onClose={{this.close}}
      >
        <CaptureDetails
          @loading={{this.capture.isLoading}}
          @capture={{this.capture.value}}
          @current={{this.current}}
        />
      </@map.Popup>
    {{/if}}
  </template>
}
