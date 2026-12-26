import type { TOC } from '@ember/component/template-only'
import { on } from '@ember/modifier'

/** `===`, for a template. */
export const eq = (a: unknown, b: unknown): boolean => a === b

export const PlaybackButtons: TOC<{
  Args: {
    playing: boolean
    onPrevious: () => void
    onToggle: () => void
    onNext: () => void
  }
}> = <template>
  <div class="meridian-wayback__buttons" role="group" aria-label="Playback">
    <button
      type="button"
      class="meridian-wayback__button"
      aria-label="Previous release"
      {{on "click" @onPrevious}}
    >
      <svg width="14" height="14" viewBox="0 0 24 24" aria-hidden="true">
        <path d="M15 18l-6-6 6-6" fill="none" stroke="currentColor" stroke-width="2" />
      </svg>
    </button>
    <button
      type="button"
      class="meridian-wayback__button"
      aria-label={{if @playing "Pause" "Play"}}
      {{on "click" @onToggle}}
    >
      <svg width="14" height="14" viewBox="0 0 24 24" aria-hidden="true" fill="currentColor">
        {{#if @playing}}
          <path d="M6 4h4v16H6zM14 4h4v16h-4z" />
        {{else}}
          <path d="M7 4l13 8-13 8z" />
        {{/if}}
      </svg>
    </button>
    <button
      type="button"
      class="meridian-wayback__button"
      aria-label="Next release"
      {{on "click" @onNext}}
    >
      <svg width="14" height="14" viewBox="0 0 24 24" aria-hidden="true">
        <path d="M9 18l6-6-6-6" fill="none" stroke="currentColor" stroke-width="2" />
      </svg>
    </button>
  </div>
</template>

export const Switch: TOC<{ Args: { checked: boolean; label: string; onToggle: () => void } }> =
  <template>
    <label class="meridian-wayback__switch-label">
      <button
        type="button"
        role="switch"
        class="meridian-wayback__switch"
        aria-checked={{if @checked "true" "false"}}
        {{on "click" @onToggle}}
      ><span class="meridian-wayback__switch-thumb"></span></button>
      {{@label}}
    </label>
  </template>
