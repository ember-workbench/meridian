import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { on } from '@ember/modifier'
import { htmlSafe } from '@ember/template'
import type { ImageryRelease, ImageryTimeline } from '@meridian-ts/core'
import { MeridianMap, type MapApi } from '@meridian-ts/ember'
import type { Map as MapLibreMap, StyleSpecification } from 'maplibre-gl'
import ReleaseLayer from './release-layer.gts'
import { eq } from './parts.gts'
import { formatDate, pick, releasesOf } from './releases.ts'

// Functional layout: the swipe works without the theme. The theme gives the look only.
const ROOT = htmlSafe('position: absolute; inset: 0; z-index: 1; pointer-events: none')
const LEFT_CARD = htmlSafe('position: absolute; top: 10px; left: 10px; pointer-events: auto')
const RIGHT_CARD = htmlSafe('position: absolute; top: 10px; right: 50px; pointer-events: auto')
/** Words of a label that only a screen reader reads. */
const HIDDEN = htmlSafe(
  'position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap',
)
const FILL = htmlSafe('width: 100%; height: 100%')
const KEYS: Record<string, (position: number) => number> = {
  ArrowLeft: position => position - 5,
  ArrowDown: position => position - 5,
  ArrowRight: position => position + 5,
  ArrowUp: position => position + 5,
  Home: () => 0,
  End: () => 100,
}

const camera = (map: MapLibreMap) => ({
  center: map.getCenter(),
  zoom: map.getZoom(),
  bearing: map.getBearing(),
  pitch: map.getPitch(),
})

export interface WaybackSwipeSignature {
  Element: HTMLDivElement
  Args: {
    /** The value that `<MeridianMap>` yields. */
    map: MapApi
    timeline: ImageryTimeline
    /** The id of the release on the left. Default: the oldest release. */
    left?: string
    /** The id of the release on the right. Default: the newest release. */
    right?: string
    onLeftChange?: (id: string) => void
    onRightChange?: (id: string) => void
    /** Gets the `maplibregl.Map` of the right side after it loads. */
    onLoad?: (map: MapLibreMap) => void
  }
}

/**
 * Compares two releases with a swipe. The left release is on the map. The right release is
 * on a second map over the first, with the same camera, and a CSS clip at the divider. The
 * second map exists only while the component renders.
 */
export default class WaybackSwipe extends Component<WaybackSwipeSignature> {
  private list = releasesOf(this, () => this.args.timeline)
  @tracked private position = 50
  private overlay?: MapLibreMap
  private syncing = false
  private dragging = false
  private initialView = (() => {
    const { lng, lat } = this.args.map.instance.getCenter()
    const map = this.args.map.instance
    return { lng, lat, zoom: map.getZoom(), bearing: map.getBearing(), pitch: map.getPitch() }
  })()

  constructor(owner: unknown, args: WaybackSwipeSignature['Args']) {
    super(owner as never, args)
    args.map.instance.on('move', this.fromMain)
  }

  private get releases(): ImageryRelease[] {
    return this.list.value ?? []
  }

  private get left(): ImageryRelease | undefined {
    const { left } = this.args
    return this.releases.find(release => release.id === left) ?? this.releases.at(-1)
  }

  private get right(): ImageryRelease | undefined {
    return pick(this.releases, this.args.right)
  }

  /** The style of the first map, without the sources and layers that Meridian added. */
  private get style(): StyleSpecification {
    const { context, instance } = this.args.map
    void context.styleEpoch
    const style = instance.getStyle()
    const own = (id: string) => id.startsWith('meridian-')
    return {
      ...style,
      sources: Object.fromEntries(Object.entries(style.sources).filter(([id]) => !own(id))),
      layers: style.layers.filter(
        layer => !own(layer.id) && !('source' in layer && own(String(layer.source))),
      ),
    }
  }

  private get clip() {
    return htmlSafe(`position: absolute; inset: 0; pointer-events: auto; clip-path: inset(0 0 0 ${this.position}%)`)
  }

  private get dividerStyle() {
    return htmlSafe(
      `position: absolute; top: 0; bottom: 0; left: ${this.position}%; pointer-events: auto`,
    )
  }

  private fromMain = () => this.sync(this.args.map.instance, this.overlay)
  private fromOverlay = () => this.sync(this.overlay, this.args.map.instance)

  private sync(from: MapLibreMap | undefined, to: MapLibreMap | undefined) {
    if (this.syncing || !from || !to) return
    this.syncing = true
    try {
      to.jumpTo(camera(from))
    } finally {
      this.syncing = false
    }
  }

  private onOverlayLoad = (map: MapLibreMap) => {
    this.overlay = map
    map.on('move', this.fromOverlay)
    this.sync(this.args.map.instance, map)
    this.args.onLoad?.(map)
  }

  private onKey = (event: KeyboardEvent) => {
    const move = KEYS[event.key]
    if (!move) return
    event.preventDefault()
    this.position = Math.min(100, Math.max(0, move(this.position)))
  }

  private onPointerDown = (event: PointerEvent) => {
    this.dragging = true
    ;(event.currentTarget as HTMLElement).setPointerCapture?.(event.pointerId)
  }

  private onPointerMove = (event: PointerEvent) => {
    if (!this.dragging) return
    const box = this.args.map.instance.getContainer().getBoundingClientRect()
    const position = ((event.clientX - box.left) / (box.width || 1)) * 100
    this.position = Math.round(Math.min(100, Math.max(0, position)))
  }

  private onPointerUp = () => {
    this.dragging = false
  }

  private onLeft = (event: Event) => {
    this.args.onLeftChange?.((event.target as HTMLSelectElement).value)
  }

  private onRight = (event: Event) => {
    this.args.onRightChange?.((event.target as HTMLSelectElement).value)
  }

  override willDestroy() {
    super.willDestroy()
    this.args.map.instance.off('move', this.fromMain)
    this.overlay?.off('move', this.fromOverlay)
  }

  <template>
    {{#if this.left}}
      <ReleaseLayer @map={{@map}} @release={{this.left}} />
    {{/if}}
    <div class="meridian-wayback-swipe" style={{ROOT}} ...attributes>
      <div class="meridian-wayback-swipe__overlay" style={{this.clip}}>
        <MeridianMap
          @mapLib={{@map.lib}}
          @mapStyle={{this.style}}
          @initialViewState={{this.initialView}}
          @options={{hash attributionControl=false}}
          @onLoad={{this.onOverlayLoad}}
          style={{FILL}}
          as |overlay|
        >
          {{#if this.right}}
            <ReleaseLayer @map={{overlay}} @release={{this.right}} />
          {{/if}}
        </MeridianMap>
      </div>
      <div
        class="meridian-wayback-swipe__divider"
        role="separator"
        aria-orientation="vertical"
        aria-label="Swipe position"
        aria-valuemin="0"
        aria-valuemax="100"
        aria-valuenow={{this.position}}
        tabindex="0"
        style={{this.dividerStyle}}
        {{on "keydown" this.onKey}}
        {{on "pointerdown" this.onPointerDown}}
        {{on "pointermove" this.onPointerMove}}
        {{on "pointerup" this.onPointerUp}}
        {{on "pointercancel" this.onPointerUp}}
      ><span class="meridian-wayback-swipe__handle" aria-hidden="true">⇔</span></div>
      <label class="meridian-wayback-swipe__card" style={{LEFT_CARD}}>
        <span class="meridian-wayback__muted">Left <span style={{HIDDEN}}>release</span></span>
        <select class="meridian-wayback__select" {{on "change" this.onLeft}}>
          {{#each this.releases as |release|}}
            <option value={{release.id}} selected={{eq release.id this.left.id}}>{{formatDate
                release.date
              }}</option>
          {{/each}}
        </select>
      </label>
      <label class="meridian-wayback-swipe__card" style={{RIGHT_CARD}}>
        <span class="meridian-wayback__muted">Right <span style={{HIDDEN}}>release</span></span>
        <select class="meridian-wayback__select" {{on "change" this.onRight}}>
          {{#each this.releases as |release|}}
            <option value={{release.id}} selected={{eq release.id this.right.id}}>{{formatDate
                release.date
              }}</option>
          {{/each}}
        </select>
      </label>
    </div>
  </template>
}
