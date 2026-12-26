import type { TOC } from '@ember/component/template-only'
import { fn } from '@ember/helper'
import { on } from '@ember/modifier'
import type { htmlSafe } from '@ember/template'
import type { ImageryRelease } from '@meridian-ts/core'
import { eq, PlaybackButtons, Switch } from './parts.gts'
import { formatDate } from './releases.ts'

const SPEEDS = [1, 2, 4] as const

type Style = ReturnType<typeof htmlSafe>

interface Playback {
  playing: boolean
  onPrevious: () => void
  onToggle: () => void
  onNext: () => void
}

interface ChangesOnly {
  hasChanges: boolean
  only: boolean
  onToggleOnly: () => void
}

export const CompactView: TOC<{
  Args: Playback &
    ChangesOnly & {
      current: ImageryRelease
      back: string
      years: { year: string; releases: ImageryRelease[] }[]
      isChanged: (release: ImageryRelease) => boolean
      onSelect: (event: Event) => void
      note: string
    }
}> = <template>
  <div class="meridian-wayback__row meridian-wayback__row--spread">
    <b class="meridian-wayback__title">Imagery date</b>
    <span class="meridian-wayback__badge">{{@back}}</span>
  </div>
  <select class="meridian-wayback__select" aria-label="Imagery release" {{on "change" @onSelect}}>
    {{#each @years as |group|}}
      <optgroup label={{group.year}}>
        {{#each group.releases as |release|}}
          <option
            value={{release.id}}
            selected={{eq release.id @current.id}}
          >{{formatDate release.date}}{{if (@isChanged release) " (changed)"}}</option>
        {{/each}}
      </optgroup>
    {{/each}}
  </select>
  <div class="meridian-wayback__row">
    <PlaybackButtons
      @playing={{@playing}}
      @onPrevious={{@onPrevious}}
      @onToggle={{@onToggle}}
      @onNext={{@onNext}}
    />
    {{#if @hasChanges}}
      <Switch @checked={{@only}} @label="Changes only" @onToggle={{@onToggleOnly}} />
    {{/if}}
  </div>
  {{#if @note}}<p class="meridian-wayback__muted">{{@note}}</p>{{/if}}
</template>

const Speeds: TOC<{ Args: { speed: number; onSpeed: (speed: number) => void } }> = <template>
  <div class="meridian-wayback__speeds" role="group" aria-label="Speed">
    {{#each SPEEDS as |speed|}}
      <button
        type="button"
        class="meridian-wayback__speed"
        aria-pressed={{if (eq speed @speed) "true" "false"}}
        {{on "click" (fn @onSpeed speed)}}
      >{{speed}}×</button>
    {{/each}}
  </div>
</template>

export interface Tick {
  style: Style
  changed: boolean
  year: string | undefined
}

const Ticks: TOC<{ Args: { ticks: Tick[] } }> = <template>
  <div class="meridian-wayback-timeline__ticks" aria-hidden="true">
    {{#each @ticks as |tick|}}
      <i class={{if tick.changed "is-changed"}} style={{tick.style}}></i>
    {{/each}}
  </div>
  <div class="meridian-wayback-timeline__years" aria-hidden="true">
    {{#each @ticks as |tick|}}
      {{#if tick.year}}<span style={{tick.style}}>{{tick.year}}</span>{{/if}}
    {{/each}}
  </div>
</template>

export const BarView: TOC<{
  Args: Playback &
    ChangesOnly & {
      current: ImageryRelease
      note: string
      speed: number
      onSpeed: (speed: number) => void
      onPointerDown: (event: PointerEvent) => void
      onPointerMove: (event: PointerEvent) => void
      onPointerUp: () => void
      rangeStyle: Style
      max: number
      index: number
      thumbStyle: Style
      onKey: (event: KeyboardEvent) => void
      ticks: Tick[]
    }
}> = <template>
  <div class="meridian-wayback__row">
    <PlaybackButtons
      @playing={{@playing}}
      @onPrevious={{@onPrevious}}
      @onToggle={{@onToggle}}
      @onNext={{@onNext}}
    />
    <div class="meridian-wayback__grow">
      <div class="meridian-wayback__date">Release {{formatDate @current.date}}</div>
      <div class="meridian-wayback__muted">{{@note}}</div>
    </div>
    <Speeds @speed={{@speed}} @onSpeed={{@onSpeed}} />
    {{#if @hasChanges}}
      <Switch @checked={{@only}} @label="Changes here only" @onToggle={{@onToggleOnly}} />
    {{/if}}
  </div>
  <div
    class="meridian-wayback-timeline__track"
    {{on "pointerdown" @onPointerDown}}
    {{on "pointermove" @onPointerMove}}
    {{on "pointerup" @onPointerUp}}
    {{on "pointercancel" @onPointerUp}}
  >
    <span class="meridian-wayback-timeline__rail">
      <span class="meridian-wayback-timeline__range" style={{@rangeStyle}}></span>
    </span>
    <span
      class="meridian-wayback-timeline__thumb"
      role="slider"
      tabindex="0"
      aria-label="Imagery release"
      aria-valuemin="0"
      aria-valuemax={{@max}}
      aria-valuenow={{@index}}
      aria-valuetext={{formatDate @current.date}}
      style={{@thumbStyle}}
      {{on "keydown" @onKey}}
    ></span>
  </div>
  <Ticks @ticks={{@ticks}} />
</template>
