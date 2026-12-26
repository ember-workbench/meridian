import Component from '@glimmer/component'
import { service } from '@ember/service'
import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import type RouterService from '@ember/routing/router-service'
import { SECTIONS } from '../pages.ts'
import WorkbenchHeader from '../components/workbench-header.gts'
import WorkbenchFooter from '../components/workbench-footer.gts'
import GuidePalette from '../guide-palette.gts'

/** On a phone the contents start closed, so the page comes first. */
const WIDE = window.matchMedia('(min-width: 861px)').matches

export default class ApplicationTemplate extends Component {
  @service declare router: RouterService

  // An embed is one example in an `<iframe>`: it gets no guide header and no guide navigation.
  get isEmbed() {
    return this.router.currentRouteName === 'embed'
  }

  <template>
    {{#if this.isEmbed}}
      {{outlet}}
    {{else}}
      <a class="skip" href="#main">Skip to the content</a>
      <WorkbenchHeader />
      <GuidePalette />
      <div class="guide-layout">
        <details class="guide-sidebar" open={{WIDE}}>
          <summary>Contents</summary>
          <nav aria-label="Guide pages">
            <ul>
              {{#each SECTIONS as |section|}}
                <li>
                  {{section.title}}
                  <ul>
                    {{#each section.pages as |page|}}
                      <li>
                        <LinkTo
                          @route="page"
                          @models={{array section.slug page.slug}}
                        >{{page.title}}</LinkTo>
                      </li>
                    {{/each}}
                  </ul>
                </li>
              {{/each}}
            </ul>
          </nav>
        </details>
        <main id="main" class="guide-main">
          {{outlet}}
        </main>
      </div>
      <WorkbenchFooter />
    {{/if}}
  </template>
}
