import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Theme from './examples/theme.gts'
import source from './examples/theme.gts?raw'
import { Table } from '@ember-joinery/ember'

const IMPORT = `// app/app.ts
import '@meridian-ts/ember/theme.css'`

const COPY = `npx @meridian-ts/cli add theme`

const IMPORT_COPY = `// app/app.ts
import './meridian/theme.css'`

const CHANGE = `/* For the whole application. */
:root {
  --meridian-accent: #0f766e;
  --meridian-radius: 4px;
}

/* For one part of the page. */
.sidebar {
  --meridian-width: 100%;
}`

const DARK = `/* The dark values for an application with its own switch. */
[data-theme='dark'] {
  --meridian-surface: #1f2933;
  --meridian-text: #f5f7fa;
  --meridian-muted: #cbd2d9;
  --meridian-border: #52606d;
  --meridian-accent: #8ab4f8;
  --meridian-accent-surface: #2b3a55;
  --meridian-danger: #ffa29a;
}`

// The values of `packages/ember/src/theme.css`.
const PROPERTIES = [
  ['--meridian-font', 'system-ui, sans-serif', '', 'The font of the components.'],
  ['--meridian-surface', '#ffffff', '#1f2933', 'The background of the input and the list.'],
  ['--meridian-text', '#1f2933', '#f5f7fa', 'The text.'],
  ['--meridian-muted', '#616e7c', '#cbd2d9', 'The empty state and the distance of a step.'],
  ['--meridian-border', '#cbd2d9', '#52606d', 'The borders and the lines between steps.'],
  ['--meridian-accent', '#2563eb', '#8ab4f8', 'The focus outline of the input.'],
  ['--meridian-accent-surface', '#e8f0fe', '#2b3a55', 'The background of the active option.'],
  ['--meridian-danger', '#b42318', '#ffa29a', 'The text of an error.'],
  ['--meridian-radius', '8px', '', 'The corner radius.'],
  ['--meridian-shadow', '0 4px 16px rgb(0 0 0 / 0.16)', '', 'The shadow of the list.'],
  ['--meridian-width', '18rem', '', 'The width of the search box.'],
].map(([name, light, dark, use]) => ({ name, light, dark, use }))

<template>
  <h2>The default look</h2>
  <p>
    No Meridian component has styles of its own.
    <code>theme.css</code>
    is an optional stylesheet. It gives the search box, the geocoder control and the steps list a
    default look. Import it one time.
  </p>
  <Code @code={{IMPORT}} @lang="typescript" />
  <p>
    Or copy
    <code>theme.css</code>
    into your app, so that you can change it (<LinkTo
      @route="page"
      @models={{array "start" "copy"}}
    >Copy the source</LinkTo>). Then import your copy:
  </p>
  <Code @code={{COPY}} @lang="bash" />
  <Code @code={{IMPORT_COPY}} @lang="typescript" />
  <p>
    Without the theme, style the class names of the components. The class names are
    <code>.meridian-autocomplete</code>,
    <code>.meridian-autocomplete__input</code>,
    <code>.meridian-autocomplete__list</code>,
    <code>.meridian-autocomplete__option</code>,
    <code>.meridian-autocomplete__status</code>,
    <code>.meridian-geocoder</code>,
    <code>.meridian-steps</code>,
    <code>.meridian-steps__step</code>,
    <code>.meridian-steps__instruction</code>
    and
    <code>.meridian-steps__distance</code>.
  </p>

  <h2>The custom properties</h2>
  <Table as |t|>
    <t.Header>
      <t.Row>
        <t.Head scope="col">Property</t.Head>
        <t.Head scope="col">Light value</t.Head>
        <t.Head scope="col">Dark value</t.Head>
        <t.Head scope="col">Use</t.Head>
      </t.Row>
    </t.Header>
    <t.Body>
      {{#each PROPERTIES as |property|}}
        <t.Row>
          <t.Head scope="row"><code>{{property.name}}</code></t.Head>
          <t.Cell><code>{{property.light}}</code></t.Cell>
          <t.Cell>{{#if property.dark}}<code>{{property.dark}}</code>{{else}}The same{{/if}}</t.Cell>
          <t.Cell>{{property.use}}</t.Cell>
        </t.Row>
      {{/each}}
    </t.Body>
  </Table>

  <h2>Change the look</h2>
  <p>
    Set a custom property on
    <code>:root</code>, or on a parent element of the components.
  </p>
  <Code @code={{CHANGE}} @lang="css" />
  <Example @title="Change the custom properties" @source={{source}} @map={{false}}>
    <Theme />
  </Example>

  <h2>Dark mode</h2>
  <p>
    The theme has dark values for the colors. The browser applies them when the user prefers a dark
    color scheme (<code>prefers-color-scheme: dark</code>). You do nothing for that.
  </p>
  <p>
    If your application has its own switch, set the dark values on the element that has the switch
    state. The "Dark values" control of the example does this for one element.
  </p>
  <Code @code={{DARK}} @lang="css" />
</template>
