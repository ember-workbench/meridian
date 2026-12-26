import Component from '@glimmer/component'
import { service } from '@ember/service'
import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import type RouterService from '@ember/routing/router-service'
import { SECTIONS } from '../pages.ts'
import WorkbenchFooter from '../components/workbench-footer.gts'
import GuidePalette from '../guide-palette.gts'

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
      <div class="guide">
        <header class="guide__header">
          <a class="guide__brand" href="../"><img src="../logo.svg" alt="" width="28" height="28" />
            Meridian</a>
          <LinkTo @route="index">Guide</LinkTo>
          <a href="https://github.com/ember-workbench/meridian">GitHub</a>
          <GuidePalette />
        </header>
        <nav class="guide__nav" aria-label="Guide pages">
          {{#each SECTIONS as |section|}}
            <h2>{{section.title}}</h2>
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
          {{/each}}
        </nav>
        <main id="main" class="guide__main">
          {{outlet}}
        </main>
      </div>
      <WorkbenchFooter />
    {{/if}}
  </template>
}
