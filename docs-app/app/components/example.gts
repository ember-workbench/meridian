import type { TOC } from '@ember/component/template-only'
import Code from 'docs-app/components/code'

export interface ExampleSignature {
  Element: HTMLElement
  Args: {
    title: string
    /** The source of the example: import the file with `?raw`. */
    source?: string
    /** `false`: the example is not a map, so it gets no fixed height. */
    map?: boolean
  }
  Blocks: {
    /** The live example. */
    default: []
    /** Text below the example. */
    note: []
  }
}

/** A live example with its source code. */
const Example: TOC<ExampleSignature> = <template>
  <figure class="example" data-example ...attributes>
    <figcaption class="example-title">{{@title}}</figcaption>
    <div class="example__live {{unless (isFalse @map) 'example__live--map'}}">{{yield}}</div>
    {{#if (has-block "note")}}
      <p class="example__note">{{yield to="note"}}</p>
    {{/if}}
    {{#if @source}}
      <details class="example__source">
        <summary>Source</summary>
        <Code @code={{@source}} @lang="glimmer-ts" />
      </details>
    {{/if}}
  </figure>
</template>

const isFalse = (value: unknown) => value === false

export default Example
