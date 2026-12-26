import type { TOC } from '@ember/component/template-only'
import type { Route, RouteStep } from '@meridian-ts/core'
import { t } from '../i18n.ts'
import { messages } from '../messages.ts'
import { formatDistance } from '../format.ts'

export interface DirectionsStepsSignature {
  Element: HTMLOListElement
  Args: { route: Route }
  Blocks: {
    /** One step. Default: the instruction and the distance. */
    default: [step: RouteStep, index: number]
  }
}

const steps = (route: Route): RouteStep[] => route.legs.flatMap(leg => leg.steps)

/** The turn-by-turn steps of a route, as an ordered list. */
const DirectionsSteps: TOC<DirectionsStepsSignature> = <template>
  <ol class="meridian-steps" aria-label={{t messages.directionsStepsLabel}} ...attributes>
    {{#each (steps @route) as |step index|}}
      <li class="meridian-steps__step" data-maneuver={{step.maneuver}}>
        {{#if (has-block)}}
          {{yield step index}}
        {{else}}
          <span class="meridian-steps__instruction">{{step.instruction}}</span>
          <span class="meridian-steps__distance">{{formatDistance step.distance}}</span>
        {{/if}}
      </li>
    {{/each}}
  </ol>
</template>

export default DirectionsSteps
