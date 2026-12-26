---
name: meridian
description: Build maps and location features in an Ember app with Meridian (MeridianMap on MapLibre, defineMeridian providers for geocoding, places and routing), and test them with the Meridian harnesses. Use when you add or change a map, a marker, a layer, a place search, directions, a provider configuration, or a test of these.
---

# Meridian

Meridian gives maps and locations to Ember. `<MeridianMap>` is a declarative MapLibre map: the
template is the state of the map. Providers for geocoding, places and routing are plain
TypeScript, behind small interfaces.

Guide: https://ember-workbench.dev/meridian/guide/

## Install

```bash
pnpm add @meridian-ts/ember maplibre-gl
pnpm add @meridian-ts/core @meridian-ts/photon @meridian-ts/valhalla
```

Meridian needs Ember 5.12 or later with Vite and Embroider, and `maplibre-gl` 5 or later.
`maplibre-gl` loads with a dynamic import when the first map renders. There is no other setup.
The UI components have no styles. For the default look, import `@meridian-ts/ember/theme.css`.

## A map

```gts
import { MeridianMap } from '@meridian-ts/ember'
import { hash } from '@ember/helper'

<template>
  <MeridianMap
    @mapStyle="https://tiles.openfreemap.org/styles/liberty"
    @initialViewState={{hash lng=-123.12 lat=49.28 zoom=11}}
    style="height: 400px"
    as |map|
  >
    <map.Source @type="geojson" @data={{this.stops}} as |source|>
      <source.Layer @type="circle" @paint={{this.paint}} @onClick={{this.select}} />
    </map.Source>
    <map.Marker @lngLat={{this.office}} @draggable={{true}} @onDragEnd={{this.move}} />
    <map.NavigationControl @position="top-right" />
  </MeridianMap>
</template>
```

- A source, layer, marker, popup or control is on the map while its component is in the
  template. To remove it, remove it from the template. Do not call the MapLibre API for this.
- Use the yielded components (`map.Marker`, `map.Popup`, `map.Cluster`, `map.GeocoderControl`,
  `map.Directions`). Use the map instance (`@onLoad`) only when no component does the job. See
  https://ember-workbench.dev/meridian/guide/#/map/escape-hatch.

Pages: https://ember-workbench.dev/meridian/guide/#/map/markers,
https://ember-workbench.dev/meridian/guide/#/map/sources-and-layers,
https://ember-workbench.dev/meridian/guide/#/map/view-state.

## Providers

```ts
// app/meridian.ts
import { defineMeridian } from '@meridian-ts/core'
import { photon } from '@meridian-ts/photon'
import { valhalla } from '@meridian-ts/valhalla'

const routing = valhalla({ url: 'https://valhalla.example.com' })

export const meridian = defineMeridian({
  geocoding: photon(),
  routing,
  elevation: routing,
})

const [place] = await meridian.geocoding.forward('Stanley Park, Vancouver')
```

- `defineMeridian` selects one provider for each capability: `geocoding`, `places`, `routing`,
  `elevation`, `timezone`, `staticMap` and `ipLocation`. The result is a plain, frozen object.
  Import it where you need it. It is not a service.
- Each argument accepts `{ lat, lng }`, `{ lat, lon }`, `{ latitude, longitude }` or
  `[lng, lat]`. Each result uses `{ lat, lng }`.
- Before you show a feature that a provider can not do, check `meridian.supports`:
  `{{#if (meridian.supports "geocoding.autocomplete")}}`.
- Catch `UnsupportedCapabilityError` and `ProviderError` (with `status` and `body`) from
  `@meridian-ts/core`. Each function accepts `{ signal }` to abort.
- Do not put a provider key in the browser. Give the adapter the URL of your proxy as `baseUrl`.
  See https://ember-workbench.dev/meridian/guide/#/providers/keys-and-proxy.

Pages: https://ember-workbench.dev/meridian/guide/#/providers/configuration,
https://ember-workbench.dev/meridian/guide/#/providers/support-table.

## UI components

`<PlaceAutocomplete>`, `<map.GeocoderControl>`, `<map.Directions>` and `<DirectionsSteps>` come
from `@meridian-ts/ember`:

```gts
<PlaceAutocomplete @provider={{meridian.geocoding}} @onSelect={{this.select}} />
```

## Tests

Use the harnesses of `@meridian-ts/test-support` and the `.should` matchers of
`@harnessed-ts/should`. Do not query the DOM in a component test.

```bash
pnpm add -D @meridian-ts/test-support @harnessed-ts/ember @harnessed-ts/should
```

Import `@harnessed-ts/should/register` one time in `tests/test-helper.ts`.

```gts
import { render } from '@ember/test-helpers'
import { ember } from '@harnessed-ts/ember'
import { MapHarness, PlaceAutocompleteHarness } from '@meridian-ts/test-support'

test('a selected place moves the map', async function () {
  await render(<template><StoreFinder /></template>)

  const search = PlaceAutocompleteHarness.named(ember(), 'Find a store')
  await search.type('Main St')
  await search.select(/Main Street/)

  const map = new MapHarness(ember())
  await map.markers().count().should.equal(1)
  await map.popups().text().should.equal('Main Street store')
})
```

- Await each `should`.
- No test calls the network. Give the test a fake provider: an object with the functions of the
  capability.
- Layers and clusters are pixels in the canvas. Give the map instance (from `@onLoad`) to
  `MapHarness`: `await map.layerType(instance, 'stores').should.equal('circle')`.

Page: https://ember-workbench.dev/meridian/guide/#/start/testing.

## Workbench rules

- **Tests:** a component, integration or acceptance test uses a Harnessed harness and the
  `@harnessed-ts/should` matchers. Plain logic with no UI can use the assertions of the test
  runner.
- **UI around the map:** a demo, a story or an app screen uses the components of Joinery
  (`@ember-joinery/ember`), not a raw `<button>`, `<input>`, `<select>` or `<table>`.
- **Closed sets:** a closed set of string values in Ember code (for example the travel modes
  that a screen shows) is a Real Enums class from `@real-enums/core`, not a string union.
