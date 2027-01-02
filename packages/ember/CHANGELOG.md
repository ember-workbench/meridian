# @meridian-ts/ember

## 1.5.0

### Minor Changes

- 4de54b6: The built-in strings of `@meridian-ts/ember` go through msgid. The names "Route steps", "Search places", "Places" and "Map popup" are messages in `@meridian-ts/ember/messages` (`{ id, message }`). Register a `translator:main` in the app to translate them: `owner.register('translator:main', translator, { instantiate: false })`. Without a translator, the strings stay in English. An argument (`@label`, `@listLabel`, `aria-label`) still wins over the translator.

  `PlaceAutocompleteHarness.listLabel()` reads the name of the list of places.

### Patch Changes

- 0d7087c: `formatDistance` rounds before it selects the unit: 999.6 m is `1.0 km` (before: `1000 m`), and 9960 m is `10 km` (before: `10.0 km`).
- 0d7087c: A controlled `<MeridianMap>` accepts an angle that MapLibre gives back in a different form: a bearing of 270 (-90) or a longitude of 190 (-170). Before, such a `@viewState` stopped each camera animation at its first frame.
- 0d7087c: The cursor of the map comes back when a `<map.Layer>` with `@cursor` goes away under the pointer, or when the pointer leaves a layer that lost its `@cursor`. Before, the cursor of the layer stayed. When the pointer is also on a different layer with `@cursor`, the cursor of that layer comes back.
- @meridian-ts/core@1.5.0

## 1.4.0

### Patch Changes

- @meridian-ts/core@1.4.0

## 1.3.0

### Patch Changes

- d619cc3: The homepage and the docs links are now on https://ember-workbench.dev/.
- Updated dependencies [d619cc3]
- Updated dependencies [854ce00]
  - @meridian-ts/core@1.3.0

## 1.2.0

### Patch Changes

- 03cc90c: Publish through OIDC trusted publishing only, with the Ember Workbench release kit. Each version from this release on has npm provenance.
- Updated dependencies [03cc90c]
  - @meridian-ts/core@1.2.0

## 1.1.0

### Minor Changes

- fa9b0fd: Test harnesses for Meridian maps.

  - New package `@meridian-ts/test-support`: harnesses on harnessed for the map, markers, popups,
    the controls, the place search, the geocoder control and the route steps. Each harness finds
    its component by role and accessible name, and runs with each harnessed driver.
  - `<map.Popup>` is a non-modal dialog named "Map popup". The new `@label` argument changes the
    name.
  - `<DirectionsSteps>` names its list "Route steps". `aria-label` changes the name.

### Patch Changes

- @meridian-ts/core@1.1.0

## 1.0.0

### Major Changes

- 21c5e38: Meridian 1.0: maps and locations for Ember.

  - `@meridian-ts/ember`: a declarative MapLibre map, a port of `@vis.gl/react-maplibre`. Sources,
    layers, markers, popups, all the controls, clusters, place autocomplete, a geocoder control
    and directions.
  - `@meridian-ts/core`: the provider interfaces for geocoding, places, routing, elevation, time
    zone, static maps and IP location, and `defineMeridian`.
  - Eleven provider adapters: Nominatim, Photon, Pelias, Valhalla, Stadia Maps, MapTiler, Mapbox,
    Google, HERE, Esri and AWS.
  - `@meridian-ts/draw`: draw and edit tools on terra-draw.
  - `@meridian-ts/deck`: deck.gl layers and H3 hexagon clusters.

### Patch Changes

- Updated dependencies [21c5e38]
  - @meridian-ts/core@1.0.0
