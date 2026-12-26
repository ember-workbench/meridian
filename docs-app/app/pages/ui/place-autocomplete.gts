import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Basic from './examples/autocomplete-basic.gts'
import basicSource from './examples/autocomplete-basic.gts?raw'
import Blocks from './examples/autocomplete-blocks.gts'
import blocksSource from './examples/autocomplete-blocks.gts?raw'
import { Table } from '@ember-joinery/ember'

const LABEL = `{{! 1. A name with no visible label. }}
<PlaceAutocomplete aria-label="Search a store" @provider={{meridian.geocoding}} @onSelect={{this.select}} />

{{! 2. A visible label. }}
<label for="store">Search a store</label>
<PlaceAutocomplete id="store" @provider={{meridian.geocoding}} @onSelect={{this.select}} />`

const ProviderForm = <template>
  <h2>The provider form</h2>
  <p>
    <code>&lt;PlaceAutocomplete&gt;</code>
    is a search box for places. Give it an object with an
    <code>autocomplete</code>
    function as
    <code>@provider</code>, for example
    <code>meridian.geocoding</code>. When the user selects a place, the component calls
    <code>@onSelect</code>
    with the
    <code>Place</code>. The component also puts the label of the place in the input.
  </p>
  <Example @title="A search box with a provider" @source={{basicSource}} @map={{false}}>
    <Basic />
  </Example>
  <p>
    The component has no styles. The guide imports
    <code>@meridian-ts/ember/theme.css</code>
    for the default look.
  </p>
</template>

const Arguments = <template>
  <h2>Arguments</h2>
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Argument</t.Head><t.Head scope="col">Function</t.Head><t.Head
          scope="col"
        >Default</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row><t.Head scope="row"><code>@provider</code></t.Head><t.Cell>An object with
          <code>autocomplete(text, options)</code>.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@search</code></t.Head><t.Cell>A function
          <code>(text, signal) =&gt; Promise&lt;Place[]&gt;</code>
          that replaces
          <code>@provider</code>.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@options</code></t.Head><t.Cell>Options for
          <code>provider.autocomplete</code>:
          <code>limit</code>,
          <code>language</code>,
          <code>proximity</code>,
          <code>bbox</code>,
          <code>countries</code>.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@onSelect</code></t.Head><t.Cell>Gets the selected
          <code>Place</code>. It is mandatory.</t.Cell><t.Cell /></t.Row>
      <t.Row><t.Head scope="row"><code>@value</code></t.Head><t.Cell>The text at the start.</t.Cell><t.Cell
        >Empty</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@debounce</code></t.Head><t.Cell>Milliseconds to wait after
          the last key before the request starts.</t.Cell><t.Cell>250</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@minLength</code></t.Head><t.Cell>The smallest number of
          characters for a request.</t.Cell><t.Cell>2</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>@listLabel</code></t.Head><t.Cell>The accessible name of the
          list.</t.Cell><t.Cell>"Places"</t.Cell></t.Row>
    </t.Body>
  </Table>
  <p>
    Attributes go to the
    <code>&lt;input&gt;</code>
    element, for example
    <code>placeholder</code>,
    <code>id</code>
    and
    <code>aria-label</code>.
  </p>
</template>

const SearchForm = <template>
  <h2>The search function form and the blocks</h2>
  <p>
    Use
    <code>@search</code>
    when the places do not come from a geocoding provider. Examples are your own API, a list in
    memory and a provider function with other options. The function gets the text and an
    <code>AbortSignal</code>.
  </p>
  <p>The component has three named blocks:</p>
  <ul>
    <li><code>:option</code>
      renders one option. It gets the
      <code>Place</code>
      and
      <code>true</code>
      when the option is the active one. The default is the label of the place.</li>
    <li><code>:empty</code>
      shows when the search gives no places. Without this block, the list stays closed.</li>
    <li><code>:error</code>
      shows when the search fails. It gets the
      <code>Error</code>. The default is the message of the error.</li>
  </ul>
  <Example @title="A search function and the three blocks" @source={{blocksSource}} @map={{false}}>
    <Blocks />
  </Example>
</template>

const Keyboard = <template>
  <h2>Keyboard</h2>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Key</t.Head><t.Head
          scope="col"
        >Effect</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Head scope="row">Text</t.Head><t.Cell>Opens the list after the debounce time, when
          the text has the minimum length.</t.Cell></t.Row>
      <t.Row><t.Head scope="row">Arrow down</t.Head><t.Cell>Opens a closed list. In an open list, it
          makes the next option active. After the last option, it goes to the first one.</t.Cell></t.Row>
      <t.Row><t.Head scope="row">Arrow up</t.Head><t.Cell>Opens a closed list. In an open list, it
          makes the option before active. From no option, it goes to the last one.</t.Cell></t.Row>
      <t.Row><t.Head scope="row">Enter</t.Head><t.Cell>Selects the active option.</t.Cell></t.Row>
      <t.Row><t.Head scope="row">Escape</t.Head><t.Cell>Closes the list.</t.Cell></t.Row>
    </t.Body>
  </Table>
  <p>
    The focus stays in the input. A click on an option selects it. The list closes when the input
    loses the focus.
  </p>
</template>

const AriaPattern = <template>
  <h2>The ARIA pattern</h2>
  <p>
    The component is the WAI-ARIA combobox pattern with a listbox popup.
  </p>
  <ul>
    <li>The input has
      <code>role="combobox"</code>,
      <code>aria-autocomplete="list"</code>
      and
      <code>aria-expanded</code>.</li>
    <li><code>aria-controls</code>
      has the id of the list. The input has this attribute only while the list shows.</li>
    <li>With no places and no
      <code>:empty</code>
      block, the search box is closed:
      <code>aria-expanded</code>
      is
      <code>false</code>.</li>
    <li><code>aria-activedescendant</code>
      on the input has the id of the active option.</li>
    <li>The list has
      <code>role="listbox"</code>
      and an accessible name. Each option has
      <code>role="option"</code>
      and
      <code>aria-selected</code>.</li>
    <li>The empty block is in an element with
      <code>role="status"</code>. The error block is in an element with
      <code>role="alert"</code>.</li>
    <li>The root element has
      <code>data-open</code>
      and
      <code>data-loading</code>
      attributes for your CSS.</li>
  </ul>
</template>

const InputLabel = <template>
  <h2>Label the input</h2>
  <p>
    The input has no accessible name of its own. Give each search box a name that tells the user
    what it finds. Use an
    <code>aria-label</code>
    attribute, or an
    <code>id</code>
    attribute and a
    <code>&lt;label for&gt;</code>
    element.
  </p>
  <Code @code={{LABEL}} @lang="handlebars" />
</template>

<template>
  <ProviderForm />

  <Arguments />

  <SearchForm />

  <Keyboard />

  <AriaPattern />

  <InputLabel />
</template>
