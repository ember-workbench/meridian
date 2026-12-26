import { array } from '@ember/helper'
import { LinkTo } from '@ember/routing'
import { SECTIONS } from '../pages.ts'

<template>
  <article class="page guide-prose" data-page="index">
    <h1>Meridian guide</h1>
    <p class="page__summary">
      Maps and locations for Ember. Each page has live examples with their source code.
    </p>
    {{#each SECTIONS as |group|}}
      <section class="toc">
        <h2>{{group.title}}</h2>
        <ul>
          {{#each group.pages as |page|}}
            <li>
              <LinkTo @route="page" @models={{array group.slug page.slug}}>{{page.title}}</LinkTo>
              <span>{{page.summary}}</span>
            </li>
          {{/each}}
        </ul>
      </section>
    {{/each}}
  </article>
</template>
