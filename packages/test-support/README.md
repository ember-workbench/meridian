# @meridian-ts/test-support

Test harnesses for [Meridian](https://ember-workbench.dev/meridian/) maps, on
[harnessed](https://ember-workbench.dev/harnessed/). A harness drives a component as a person does,
through methods named for what the component does. The test does not know the markup.

```sh
pnpm add -D @meridian-ts/test-support @harnessed-ts/ember @harnessed-ts/should
```

Import `@harnessed-ts/should/register` once in the test setup file (`tests/test-helper.ts`). Then
each harness method has `.should` matchers.

```gts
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

| Harness                    | Component                 | Found by                                                |
| -------------------------- | ------------------------- | ------------------------------------------------------- |
| `MapHarness`               | `<MeridianMap>`           | the map canvas, `region` "Map"                          |
| `MarkerHarness`            | `<map.Marker>`            | `button` "Map marker"                                   |
| `PopupHarness`             | `<map.Popup>`             | `dialog` "Map popup", or `@label`                       |
| `NavigationControlHarness` | `<map.NavigationControl>` | `button` "Zoom in"                                      |
| `GeolocateControlHarness`  | `<map.GeolocateControl>`  | `button` "Find my location" or "Location not available" |
| `FullscreenControlHarness` | `<map.FullscreenControl>` | its fullscreen `button`                                 |
| `GlobeControlHarness`      | `<map.GlobeControl>`      | its globe `button`                                      |
| `TerrainControlHarness`    | `<map.TerrainControl>`    | its terrain `button`                                    |
| `LogoControlHarness`       | `<map.LogoControl>`       | `link` "MapLibre logo"                                  |
| `PlaceAutocompleteHarness` | `<PlaceAutocomplete>`     | `combobox`, or its name                                 |
| `GeocoderControlHarness`   | `<map.GeocoderControl>`   | `combobox` "Search places"                              |
| `DirectionsStepsHarness`   | `<DirectionsSteps>`       | `list` "Route steps", or its `aria-label`               |

- Each harness finds its host by role and accessible name only. It runs with each harnessed
  driver: `@harnessed-ts/ember` in QUnit, `@harnessed-ts/playwright` in a browser test, and
  `@jig-ts/harnessed` in a Jig story.
- The package ships compiled JavaScript, so your app needs no Babel plugin for it.
- A map with another `locale` has other names. Each harness has `named(env, name)`.
- Sources, layers, clusters, the route line, draw shapes and deck.gl layers are pixels in the
  WebGL canvas. No DOM query reads them. Give the map instance (`@onLoad`) to `MapHarness`:
  `await map.layerType(instance, 'stores').should.equal('circle')` and
  `await map.zoom(instance).should.be.above(12)`. These two methods work only when the test and
  the map are in the same process: in an Ember test or a Jig story, not in a Playwright test.
