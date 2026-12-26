import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { maptiler } from '@meridian-ts/maptiler'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import MaptilerExample from './examples/maptiler.gts'
import source from './examples/maptiler.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/maptiler`

const COPY = `npx @meridian-ts/cli add maptiler`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { maptiler } from '@meridian-ts/maptiler'

const provider = maptiler({ apiKey: 'YOUR_MAPTILER_API_KEY' })

export const meridian = defineMeridian({
  geocoding: provider,
  elevation: provider,
  staticMap: provider,
  ipLocation: provider,
})

const places = await meridian.geocoding.forward('Zurich')`

const PROVIDER = maptiler()

<template>
  <h2>Install</h2>
  <Code @code={{INSTALL}} @lang="bash" />
  <p>
    Or copy the source of the adapter into your app, so that you can change it (<LinkTo
      @route="page"
      @models={{array "start" "copy"}}
    >Copy the source</LinkTo>):
  </p>
  <Code @code={{COPY}} @lang="bash" />
  <Code @code={{CONFIG}} @lang="typescript" />

  <h2>Options</h2>
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Option</t.Head><t.Head
          scope="col"
        >Function</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Head scope="row"><code>apiKey</code></t.Head><t.Cell>The MapTiler API key. The
          adapter sends it as the
          <code>key</code>
          query parameter. Omit it when
          <code>baseUrl</code>
          is your proxy.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your proxy. The adapter then
          sends no key.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />

  <h2>Limits and decisions</h2>
  <ul>
    <li>MapTiler accepts only ISO 639-1 language codes. Thus the adapter sends
      <code>en</code>
      for
      <code>en-GB</code>.</li>
    <li><code>geocoding.reverse</code>
      applies
      <code>limit</code>
      to the results, because MapTiler accepts a limit larger than 1 only with one type filter.</li>
    <li><code>elevation.at</code>
      makes one request. MapTiler accepts 50 positions in a request.</li>
    <li><code>staticMap.url</code>: the default
      <code>style</code>
      is
      <code>streets-v4</code>.</li>
    <li>MapTiler gives no id for an IP location. The
      <code>id</code>
      of that place is its coordinates.</li>
  </ul>

  <h2>Key</h2>
  <p>
    To restrict the key, set the allowed HTTP origins of the key in your
    <a href="https://docs.maptiler.com/guides/developer/credentials/api-key/#secure-key">MapTiler
      account</a>. To keep the key on your server, pass the URL of your proxy as
    <code>baseUrl</code>. Omit
    <code>apiKey</code>.
  </p>

  <p role="note">
    <strong>Warning:</strong>
    without
    <code>baseUrl</code>, the URL that
    <code>staticMap.url</code>
    gives contains the key. Use a key that you restricted at the provider, or a proxy. A proxy must
    send the path without change. It must not decode
    <code>%2F</code>
    in a path.
  </p>

  <h2>Example</h2>
  <Example
    @title="Geocoding, elevation and IP location with MapTiler"
    @source={{source}}
    @map={{false}}
  >
    <:default><MaptilerExample /></:default>
    <:note>Recorded response. Add your key to call the live API:
      <code>maptiler({ apiKey: 'YOUR_KEY' })</code>.</:note>
  </Example>
</template>
