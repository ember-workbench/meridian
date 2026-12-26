import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Proxy from './examples/proxy.gts'
import proxySource from './examples/proxy.gts?raw'
import { Table } from '@ember-joinery/ember'

const PUBLIC = `import { maptiler } from '@meridian-ts/maptiler'

// The browser sends this key. Restrict it to your domains in the account of the provider.
const provider = maptiler({ apiKey: config.maptilerKey })`

const PROXIED = `// The adapter sends each request to your server, and sends no key.
const provider = maptiler({ baseUrl: '/api/geo/maptiler' })`

const HANDLER = `// A Node fetch handler for /api/geo/maptiler/*. Till gives the key: till.yml declares
// MAPTILER_KEY as a secret, and \`till gen\` writes src/till.gen.ts.
import { load } from '@till-ts/node'
import { manifest } from './till.gen.ts'

const env = await load(manifest)

export async function maptilerProxy(request: Request): Promise<Response> {
  const { pathname, search } = new URL(request.url)
  const path = pathname.replace('/api/geo/maptiler', '')
  const target = new URL(path + search, 'https://api.maptiler.com')
  // The key is on the server only.
  target.searchParams.set('key', env.MAPTILER_KEY)
  return fetch(target, {
    method: request.method,
    headers: { 'Content-Type': 'application/json' },
    body: request.method === 'GET' ? undefined : await request.text(),
  })
}`

const TILL_YML = `# till.yml: a reference to the store, never the key itself
keys:
  MAPTILER_KEY:
    kind: secret
    development: op://Dev/MapTiler/key
    production: aws-sm://geo/production/maptiler#key`

const PublicKey = <template>
  <h2>A public key</h2>
  <p>
    With a key option, the adapter sends the key from the browser. Each user can read that key. Thus
    use a key that the provider restricts to your domains. The page of each adapter tells you where
    to do that.
  </p>
  <Code @code={{PUBLIC}} @lang="typescript" />
  <Table as |t|>
    <t.Header>
      <t.Row>
        <t.Head scope="col">Adapter</t.Head>
        <t.Head scope="col">Option</t.Head>
        <t.Head scope="col">How the adapter sends the key</t.Head>
      </t.Row>
    </t.Header>
    <t.Body>
      <t.Row><t.Head scope="row">Nominatim, Photon, Valhalla</t.Head><t.Cell>None</t.Cell><t.Cell
        >These need no key.</t.Cell></t.Row>
      <t.Row><t.Head scope="row">Pelias</t.Head><t.Cell><code>apiKey</code></t.Cell><t.Cell><code
          >api_key</code>
          query parameter</t.Cell></t.Row>
      <t.Row><t.Head scope="row">Stadia Maps</t.Head><t.Cell><code>apiKey</code></t.Cell><t.Cell
        ><code>api_key</code>
          query parameter</t.Cell></t.Row>
      <t.Row><t.Head scope="row">MapTiler</t.Head><t.Cell><code>apiKey</code></t.Cell><t.Cell><code
          >key</code>
          query parameter</t.Cell></t.Row>
      <t.Row><t.Head scope="row">Mapbox</t.Head><t.Cell><code>accessToken</code></t.Cell><t.Cell
        ><code>access_token</code>
          query parameter</t.Cell></t.Row>
      <t.Row><t.Head scope="row">Google</t.Head><t.Cell><code>apiKey</code></t.Cell><t.Cell><code
          >key</code>
          query parameter, or the
          <code>X-Goog-Api-Key</code>
          header for Places and Routes</t.Cell></t.Row>
      <t.Row><t.Head scope="row">HERE</t.Head><t.Cell><code>apiKey</code></t.Cell><t.Cell><code
          >apiKey</code>
          query parameter</t.Cell></t.Row>
      <t.Row><t.Head scope="row">Esri</t.Head><t.Cell><code>apiKey</code></t.Cell><t.Cell><code
          >token</code>
          query parameter, or the
          <code>X-Esri-Authorization</code>
          header for elevation</t.Cell></t.Row>
      <t.Row><t.Head scope="row">AWS</t.Head><t.Cell><code>apiKey</code></t.Cell><t.Cell><code
          >key</code>
          query parameter</t.Cell></t.Row>
    </t.Body>
  </Table>
</template>

const OwnProxy = <template>
  <h2>A proxy</h2>
  <p>
    To keep the key on your server, give the adapter the URL of your proxy as
    <code>baseUrl</code>. The adapter then sends the same path and the same query to the proxy, and
    it sends no key.
  </p>
  <Code @code={{PROXIED}} @lang="typescript" />
  <Example @title="The URL with a key and with a proxy" @source={{proxySource}} @map={{false}}>
    <Proxy />
  </Example>
  <p>
    The proxy adds the key and sends the request to the provider. It does not change the path, the
    query or the body.
  </p>
  <Code @code={{HANDLER}} @lang="typescript" />
  <p>
    The sample reads the key with
    <a href="https://ember-workbench.dev/till/">Till</a>. The manifest
    <code>till.yml</code>
    has a reference to the store of the key. The key is not in the code or in a file.
  </p>
  <Code @code={{TILL_YML}} @lang="yaml" />
  <p>
    A proxy must send the path without change. It must not decode
    <code>%2F</code>
    in a path.
  </p>
  <p>
    A proxy is a public endpoint of your server. Protect it as you protect your other endpoints.
  </p>
</template>

const StaticMapKey = <template>
  <h2>The key in a static map URL</h2>
  <p role="note">
    <strong>Warning:</strong>
    without
    <code>baseUrl</code>, the URL that
    <code>staticMap.url</code>
    gives contains the key. Use a key that you restricted at the provider, or a proxy.
  </p>
</template>

const GoogleHosts = <template>
  <h3>Google</h3>
  <Table as |t|>
    <t.Header>
      <t.Row>
        <t.Head scope="col">Path after <code>baseUrl</code></t.Head>
        <t.Head scope="col">Host</t.Head>
        <t.Head scope="col">How the proxy adds the key</t.Head>
      </t.Row>
    </t.Header>
    <t.Body>
      <t.Row><t.Cell><code>/maps/api/geocode/json</code></t.Cell><t.Cell><code
          >maps.googleapis.com</code></t.Cell><t.Cell><code>key</code>
          query parameter</t.Cell></t.Row>
      <t.Row><t.Cell><code>/maps/api/elevation/json</code></t.Cell><t.Cell><code
          >maps.googleapis.com</code></t.Cell><t.Cell><code>key</code>
          query parameter</t.Cell></t.Row>
      <t.Row><t.Cell><code>/maps/api/timezone/json</code></t.Cell><t.Cell><code
          >maps.googleapis.com</code></t.Cell><t.Cell><code>key</code>
          query parameter</t.Cell></t.Row>
      <t.Row><t.Cell><code>/maps/api/staticmap</code></t.Cell><t.Cell><code
          >maps.googleapis.com</code></t.Cell><t.Cell><code>key</code>
          query parameter</t.Cell></t.Row>
      <t.Row><t.Cell><code>/v1/places:searchText</code>,
          <code>/v1/places:searchNearby</code>,
          <code>/v1/places/{id}</code></t.Cell><t.Cell><code
          >places.googleapis.com</code></t.Cell><t.Cell><code>X-Goog-Api-Key</code>
          header</t.Cell></t.Row>
      <t.Row><t.Cell><code>/directions/v2:computeRoutes</code></t.Cell><t.Cell><code
          >routes.googleapis.com</code></t.Cell><t.Cell><code>X-Goog-Api-Key</code>
          header</t.Cell></t.Row>
      <t.Row><t.Cell><code>/distanceMatrix/v2:computeRouteMatrix</code></t.Cell><t.Cell><code
          >routes.googleapis.com</code></t.Cell><t.Cell><code>X-Goog-Api-Key</code>
          header</t.Cell></t.Row>
      <t.Row><t.Cell><code>/geolocation/v1/geolocate</code></t.Cell><t.Cell><code
          >www.googleapis.com</code></t.Cell><t.Cell><code>key</code>
          query parameter</t.Cell></t.Row>
    </t.Body>
  </Table>
</template>

const HereHosts = <template>
  <h3>HERE</h3>
  <p>The proxy adds the <code>apiKey</code> query parameter.</p>
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Path after <code>baseUrl</code></t.Head><t.Head
          scope="col"
        >Host</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row><t.Cell><code>/v1/geocode</code></t.Cell><t.Cell><code
          >geocode.search.hereapi.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/v1/revgeocode</code></t.Cell><t.Cell><code
          >revgeocode.search.hereapi.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/v1/autosuggest</code></t.Cell><t.Cell><code
          >autosuggest.search.hereapi.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/v1/discover</code></t.Cell><t.Cell><code
          >discover.search.hereapi.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/v1/browse</code></t.Cell><t.Cell><code
          >browse.search.hereapi.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/v1/lookup</code></t.Cell><t.Cell><code
          >lookup.search.hereapi.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/v8/routes</code></t.Cell><t.Cell><code
          >router.hereapi.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/v8/isolines</code></t.Cell><t.Cell><code
          >isoline.router.hereapi.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/v8/matrix</code></t.Cell><t.Cell><code
          >matrix.router.hereapi.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/mia/v3/…</code></t.Cell><t.Cell><code
          >image.maps.hereapi.com</code></t.Cell></t.Row>
    </t.Body>
  </Table>
</template>

const EsriHosts = <template>
  <h3>Esri</h3>
  <p>
    With
    <code>baseUrl</code>, each service keeps a path prefix. The proxy adds the key and sends the
    request to the host of the service.
  </p>
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Proxy path</t.Head><t.Head scope="col">Provider URL</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row><t.Cell><code>{baseUrl}/geocode/…</code></t.Cell><t.Cell><code
          >https://geocode-api.arcgis.com/arcgis/rest/services/World/GeocodeServer/…</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>{baseUrl}/places/…</code></t.Cell><t.Cell><code
          >https://places-api.arcgis.com/arcgis/rest/services/places-service/v1/…</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>{baseUrl}/route/…</code></t.Cell><t.Cell><code
          >https://route-api.arcgis.com/arcgis/rest/services/World/…</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>{baseUrl}/elevation/…</code></t.Cell><t.Cell><code
          >https://elevation-api.arcgis.com/arcgis/rest/services/elevation-service/v1/…</code></t.Cell></t.Row>
    </t.Body>
  </Table>
  <p>
    The paths below
    <code>/route</code>
    are
    <code>Route/NAServer/Route_World/solve</code>,
    <code>ServiceAreas/NAServer/ServiceArea_World/solveServiceArea</code>
    and
    <code
    >OriginDestinationCostMatrix/NAServer/OriginDestinationCostMatrix_World/solveODCostMatrix</code>.
  </p>
</template>

const AwsHosts = <template>
  <h3>AWS</h3>
  <p>
    With
    <code>baseUrl</code>, each service keeps a path prefix. The proxy adds the
    <code>key</code>
    parameter and sends the request to the host of the service.
  </p>
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Proxy path</t.Head><t.Head scope="col">Provider URL</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row><t.Cell><code>{baseUrl}/places/v2/…</code></t.Cell><t.Cell><code
          >https://places.geo.{region}.amazonaws.com/v2/…</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>{baseUrl}/routes/v2/…</code></t.Cell><t.Cell><code
          >https://routes.geo.{region}.amazonaws.com/v2/…</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>{baseUrl}/maps/v2/static/…</code></t.Cell><t.Cell><code
          >https://maps.geo.{region}.amazonaws.com/v2/static/…</code></t.Cell></t.Row>
    </t.Body>
  </Table>
</template>

const StadiaHosts = <template>
  <h3>Stadia Maps</h3>
  <p>The proxy adds the <code>api_key</code> query parameter.</p>
  <Table as |t|>
    <t.Header>
      <t.Row><t.Head scope="col">Path after <code>baseUrl</code></t.Head><t.Head
          scope="col"
        >Host</t.Head></t.Row>
    </t.Header>
    <t.Body>
      <t.Row><t.Cell><code>/geocoding/v1/…</code>,
          <code>/route/v1</code>,
          <code>/isochrone/v1</code>,
          <code>/matrix/v1</code>,
          <code>/elevation/v1</code>,
          <code>/tz/lookup/v1</code></t.Cell><t.Cell><code
          >api.stadiamaps.com</code></t.Cell></t.Row>
      <t.Row><t.Cell><code>/static/…</code></t.Cell><t.Cell><code
          >tiles.stadiamaps.com</code></t.Cell></t.Row>
    </t.Body>
  </Table>
</template>

<template>
  <PublicKey />

  <OwnProxy />

  <StaticMapKey />

  <h2>Providers with more than one host</h2>
  <p>
    Some providers use one host for each service. For these, your proxy selects the host from the
    path that comes after
    <code>baseUrl</code>.
  </p>

  <GoogleHosts />

  <HereHosts />

  <EsriHosts />

  <AwsHosts />

  <StadiaHosts />
</template>
