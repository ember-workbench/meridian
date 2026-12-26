import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import { aws } from '@meridian-ts/aws'
import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Functions from './functions.gts'
import AwsExample from './examples/aws.gts'
import source from './examples/aws.gts?raw'
import { Table } from '@ember-joinery/ember'

const INSTALL = `pnpm add @meridian-ts/core @meridian-ts/aws`

const COPY = `npx @meridian-ts/cli add aws`

const CONFIG = `import { defineMeridian } from '@meridian-ts/core'
import { aws } from '@meridian-ts/aws'

const provider = aws({ apiKey: 'YOUR_API_KEY', region: 'eu-central-1' })

export const meridian = defineMeridian({ geocoding: provider, routing: provider })

const places = await meridian.geocoding.forward('510 W Georgia St, Vancouver, BC')`

// The key and the Region are mandatory in the options type. No request uses these values.
const PROVIDER = aws({ apiKey: '', region: 'us-east-1' })

<template>
  <p>
    The adapter uses the Places, Routes and Maps APIs (version 2) of Amazon Location Service with an
    API key. It does not use the AWS SDK or SigV4.
  </p>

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
      <t.Row><t.Head scope="row"><code>apiKey</code></t.Head><t.Cell>An Amazon Location API key. It
          is mandatory. The adapter sends it as the
          <code>key</code>
          query parameter.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>region</code></t.Head><t.Cell>The AWS Region of the key, for
          example
          <code>eu-central-1</code>. It is mandatory.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>baseUrl</code></t.Head><t.Cell>Your proxy. The adapter then
          sends no key, and each service keeps a path prefix.</t.Cell></t.Row>
      <t.Row><t.Head scope="row"><code>fetch</code></t.Head><t.Cell>A replacement for the global
          <code>fetch</code>, for a test.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Functions</h2>
  <Functions @provider={{PROVIDER}} />
  <Table as |t|>
    <t.Header><t.Row><t.Head scope="col">Function</t.Head><t.Head
          scope="col"
        >API</t.Head></t.Row></t.Header>
    <t.Body>
      <t.Row><t.Cell><code>geocoding.forward</code></t.Cell><t.Cell><code>Geocode</code>. It has no
          bounding box filter:
          <code>bbox</code>
          has no effect.</t.Cell></t.Row>
      <t.Row><t.Cell><code>geocoding.reverse</code></t.Cell><t.Cell><code
          >ReverseGeocode</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>geocoding.autocomplete</code></t.Cell><t.Cell><code
          >Suggest</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>places.search</code></t.Cell><t.Cell><code>SearchText</code>. It has no
          category filter.</t.Cell></t.Row>
      <t.Row><t.Cell><code>places.nearby</code></t.Cell><t.Cell><code
          >SearchNearby</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>places.details</code></t.Cell><t.Cell><code
          >GetPlace</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.directions</code></t.Cell><t.Cell><code
          >CalculateRoutes</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.isochrone</code></t.Cell><t.Cell><code
          >CalculateIsolines</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>routing.matrix</code></t.Cell><t.Cell><code
          >CalculateRouteMatrix</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>staticMap.url</code></t.Cell><t.Cell><code>GetStaticMap</code>.
          <code>style</code>
          is
          <code>Standard</code>
          or
          <code>Satellite</code>.</t.Cell></t.Row>
    </t.Body>
  </Table>

  <h2>Limits and decisions</h2>
  <ul>
    <li><code>geocoding.autocomplete</code>
      uses
      <code>Suggest</code>
      with the
      <code>Core</code>
      feature, because the
      <code>Autocomplete</code>
      API gives no position.
      <code>Core</code>
      has a higher price than the default request. The function gives the
      <code>Place</code>
      suggestions only: a
      <code>Query</code>
      suggestion (a category or a chain) has no position.</li>
    <li><code>places.search</code>
      needs
      <code>proximity</code>
      or
      <code>bbox</code>. The API accepts only one:
      <code>bbox</code>
      has priority.
      <code>geocoding.autocomplete</code>
      obeys the same rule.</li>
    <li>The travel modes are
      <code>drive</code>
      and
      <code>walk</code>. Amazon Location has no bicycle mode:
      <code>bike</code>
      gives a
      <code>MeridianError</code>.</li>
    <li><code>routing.isochrone</code>
      accepts
      <code>minutes</code>
      or
      <code>meters</code>, not the two together.
      <code>minutes</code>
      has priority.</li>
    <li><code>routing.matrix</code>
      gives
      <code>null</code>
      for a pair that has no route.</li>
  </ul>

  <h2>Key</h2>
  <p>
    To restrict the key, open the
    <a href="https://docs.aws.amazon.com/location/latest/developerguide/using-apikeys.html">API keys</a>
    page of the Amazon Location console. Set the permitted actions, resources and referers (your
    domains) of the key.
  </p>
  <p>
    With a proxy, each service keeps a path prefix. The table is on the
    <LinkTo @route="page" @models={{array "providers" "keys-and-proxy"}}>Keys and a proxy</LinkTo>
    page.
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
  <Example @title="Geocoding and place search with AWS" @source={{source}} @map={{false}}>
    <:default><AwsExample /></:default>
    <:note>Recorded response. Add your key to call the live API:
      <code>aws({ apiKey: 'YOUR_API_KEY', region: 'eu-central-1' })</code>.</:note>
  </Example>
</template>
