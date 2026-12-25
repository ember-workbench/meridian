import Code from 'docs-app/components/code'
import Example from 'docs-app/components/example'
import Proxy from './examples/proxy.gts'
import proxySource from './examples/proxy.gts?raw'

const PUBLIC = `import { maptiler } from '@meridian-ts/maptiler'

// The browser sends this key. Restrict it to your domains in the account of the provider.
const provider = maptiler({ apiKey: config.maptilerKey })`

const PROXIED = `// The adapter sends each request to your server, and sends no key.
const provider = maptiler({ baseUrl: '/api/geo/maptiler' })`

const HANDLER = `// A Node fetch handler for /api/geo/maptiler/*
export async function maptilerProxy(request: Request): Promise<Response> {
  const { pathname, search } = new URL(request.url)
  const path = pathname.replace('/api/geo/maptiler', '')
  const target = new URL(path + search, 'https://api.maptiler.com')
  // The key is on the server only.
  target.searchParams.set('key', process.env.MAPTILER_KEY ?? '')
  return fetch(target, {
    method: request.method,
    headers: { 'Content-Type': 'application/json' },
    body: request.method === 'GET' ? undefined : await request.text(),
  })
}`

const PublicKey = <template>
  <h2>A public key</h2>
  <p>
    With a key option, the adapter sends the key from the browser. Each user can read that key. Thus
    use a key that the provider restricts to your domains. The page of each adapter tells you where
    to do that.
  </p>
  <Code @code={{PUBLIC}} @lang="typescript" />
  <table>
    <thead>
      <tr>
        <th scope="col">Adapter</th>
        <th scope="col">Option</th>
        <th scope="col">How the adapter sends the key</th>
      </tr>
    </thead>
    <tbody>
      <tr><th scope="row">Nominatim, Photon, Valhalla</th><td>None</td><td>These need no key.</td></tr>
      <tr><th scope="row">Pelias</th><td><code>apiKey</code></td><td><code>api_key</code>
          query parameter</td></tr>
      <tr><th scope="row">Stadia Maps</th><td><code>apiKey</code></td><td><code>api_key</code>
          query parameter</td></tr>
      <tr><th scope="row">MapTiler</th><td><code>apiKey</code></td><td><code>key</code>
          query parameter</td></tr>
      <tr><th scope="row">Mapbox</th><td><code>accessToken</code></td><td><code>access_token</code>
          query parameter</td></tr>
      <tr><th scope="row">Google</th><td><code>apiKey</code></td><td><code>key</code>
          query parameter, or the
          <code>X-Goog-Api-Key</code>
          header for Places and Routes</td></tr>
      <tr><th scope="row">HERE</th><td><code>apiKey</code></td><td><code>apiKey</code>
          query parameter</td></tr>
      <tr><th scope="row">Esri</th><td><code>apiKey</code></td><td><code>token</code>
          query parameter, or the
          <code>X-Esri-Authorization</code>
          header for elevation</td></tr>
      <tr><th scope="row">AWS</th><td><code>apiKey</code></td><td><code>key</code>
          query parameter</td></tr>
    </tbody>
  </table>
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
  <table>
    <thead>
      <tr>
        <th scope="col">Path after <code>baseUrl</code></th>
        <th scope="col">Host</th>
        <th scope="col">How the proxy adds the key</th>
      </tr>
    </thead>
    <tbody>
      <tr><td><code>/maps/api/geocode/json</code></td><td><code>maps.googleapis.com</code></td><td
        ><code>key</code> query parameter</td></tr>
      <tr><td><code>/maps/api/elevation/json</code></td><td><code>maps.googleapis.com</code></td><td
        ><code>key</code> query parameter</td></tr>
      <tr><td><code>/maps/api/timezone/json</code></td><td><code>maps.googleapis.com</code></td><td
        ><code>key</code> query parameter</td></tr>
      <tr><td><code>/maps/api/staticmap</code></td><td><code>maps.googleapis.com</code></td><td
        ><code>key</code> query parameter</td></tr>
      <tr><td><code>/v1/places:searchText</code>,
          <code>/v1/places:searchNearby</code>,
          <code>/v1/places/{id}</code></td><td><code>places.googleapis.com</code></td><td><code
          >X-Goog-Api-Key</code>
          header</td></tr>
      <tr><td><code>/directions/v2:computeRoutes</code></td><td><code
          >routes.googleapis.com</code></td><td><code>X-Goog-Api-Key</code> header</td></tr>
      <tr><td><code>/distanceMatrix/v2:computeRouteMatrix</code></td><td><code
          >routes.googleapis.com</code></td><td><code>X-Goog-Api-Key</code> header</td></tr>
      <tr><td><code>/geolocation/v1/geolocate</code></td><td><code>www.googleapis.com</code></td><td
        ><code>key</code> query parameter</td></tr>
    </tbody>
  </table>
</template>

const HereHosts = <template>
  <h3>HERE</h3>
  <p>The proxy adds the <code>apiKey</code> query parameter.</p>
  <table>
    <thead>
      <tr><th scope="col">Path after <code>baseUrl</code></th><th scope="col">Host</th></tr>
    </thead>
    <tbody>
      <tr><td><code>/v1/geocode</code></td><td><code>geocode.search.hereapi.com</code></td></tr>
      <tr><td><code>/v1/revgeocode</code></td><td><code
          >revgeocode.search.hereapi.com</code></td></tr>
      <tr><td><code>/v1/autosuggest</code></td><td><code
          >autosuggest.search.hereapi.com</code></td></tr>
      <tr><td><code>/v1/discover</code></td><td><code>discover.search.hereapi.com</code></td></tr>
      <tr><td><code>/v1/browse</code></td><td><code>browse.search.hereapi.com</code></td></tr>
      <tr><td><code>/v1/lookup</code></td><td><code>lookup.search.hereapi.com</code></td></tr>
      <tr><td><code>/v8/routes</code></td><td><code>router.hereapi.com</code></td></tr>
      <tr><td><code>/v8/isolines</code></td><td><code>isoline.router.hereapi.com</code></td></tr>
      <tr><td><code>/v8/matrix</code></td><td><code>matrix.router.hereapi.com</code></td></tr>
      <tr><td><code>/mia/v3/…</code></td><td><code>image.maps.hereapi.com</code></td></tr>
    </tbody>
  </table>
</template>

const EsriHosts = <template>
  <h3>Esri</h3>
  <p>
    With
    <code>baseUrl</code>, each service keeps a path prefix. The proxy adds the key and sends the
    request to the host of the service.
  </p>
  <table>
    <thead>
      <tr><th scope="col">Proxy path</th><th scope="col">Provider URL</th></tr>
    </thead>
    <tbody>
      <tr><td><code>{baseUrl}/geocode/…</code></td><td><code
          >https://geocode-api.arcgis.com/arcgis/rest/services/World/GeocodeServer/…</code></td></tr>
      <tr><td><code>{baseUrl}/places/…</code></td><td><code
          >https://places-api.arcgis.com/arcgis/rest/services/places-service/v1/…</code></td></tr>
      <tr><td><code>{baseUrl}/route/…</code></td><td><code
          >https://route-api.arcgis.com/arcgis/rest/services/World/…</code></td></tr>
      <tr><td><code>{baseUrl}/elevation/…</code></td><td><code
          >https://elevation-api.arcgis.com/arcgis/rest/services/elevation-service/v1/…</code></td></tr>
    </tbody>
  </table>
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
  <table>
    <thead>
      <tr><th scope="col">Proxy path</th><th scope="col">Provider URL</th></tr>
    </thead>
    <tbody>
      <tr><td><code>{baseUrl}/places/v2/…</code></td><td><code
          >https://places.geo.{region}.amazonaws.com/v2/…</code></td></tr>
      <tr><td><code>{baseUrl}/routes/v2/…</code></td><td><code
          >https://routes.geo.{region}.amazonaws.com/v2/…</code></td></tr>
      <tr><td><code>{baseUrl}/maps/v2/static/…</code></td><td><code
          >https://maps.geo.{region}.amazonaws.com/v2/static/…</code></td></tr>
    </tbody>
  </table>
</template>

const StadiaHosts = <template>
  <h3>Stadia Maps</h3>
  <p>The proxy adds the <code>api_key</code> query parameter.</p>
  <table>
    <thead>
      <tr><th scope="col">Path after <code>baseUrl</code></th><th scope="col">Host</th></tr>
    </thead>
    <tbody>
      <tr><td><code>/geocoding/v1/…</code>,
          <code>/route/v1</code>,
          <code>/isochrone/v1</code>,
          <code>/matrix/v1</code>,
          <code>/elevation/v1</code>,
          <code>/tz/lookup/v1</code></td><td><code>api.stadiamaps.com</code></td></tr>
      <tr><td><code>/static/…</code></td><td><code>tiles.stadiamaps.com</code></td></tr>
    </tbody>
  </table>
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
