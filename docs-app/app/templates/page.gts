import type { TOC } from '@ember/component/template-only'
import { pageTitle } from '../lib/page-title.ts'
import type { Page, Section } from '../pages.ts'

const PageTemplate: TOC<{ Args: { model: { section: Section; page: Page } | undefined } }> =
  <template>
    {{#if @model}}
      {{pageTitle @model.page.title}}
      <article class="page guide-prose" data-page="{{@model.section.slug}}/{{@model.page.slug}}">
        <h1>{{@model.page.title}}</h1>
        <p class="page__summary">{{@model.page.summary}}</p>
        <@model.page.component />
      </article>
    {{/if}}
  </template>

export default PageTemplate
