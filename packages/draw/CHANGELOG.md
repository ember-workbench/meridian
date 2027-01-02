# @meridian-ts/draw

## 1.5.0

### Patch Changes

- 9a9270d: The yielded `clear` and `remove` work while the map loads a new style. Before, they threw `Terra Draw is not enabled`, and the features came back after the load. `remove` uses the newest `@features`, also when they came during the load or when `<Draw>` rendered during the load. The removed features do not come back, with or without `@onChange`.
- 9a9270d: `<Draw>` starts when the map loads a new style at the same time. Before, terra-draw loaded, tried to use the style too early and never started. `@onReady` runs after the start, as before.
- Updated dependencies [0d7087c]
- Updated dependencies [0d7087c]
- Updated dependencies [0d7087c]
- Updated dependencies [4de54b6]
  - @meridian-ts/ember@1.5.0

## 1.4.0

### Minor Changes

- 72f5153: `<Draw>` now updates its features by `id`. When a new `@features` array comes, the component adds new ids, updates changed ids and removes missing ids. It does not touch the feature that the user draws, so a remote change does not stop a drawing in progress. A feature that did not change keeps its selection. A feature without an `id` is added each time, as before. `@onChange` no longer sends the closing, snapping and coordinate guidance points of terra-draw.

### Patch Changes

- @meridian-ts/ember@1.4.0

## 1.3.0

### Patch Changes

- d619cc3: The homepage and the docs links are now on https://ember-workbench.dev/.
- Updated dependencies [d619cc3]
  - @meridian-ts/ember@1.3.0

## 1.2.0

### Patch Changes

- 03cc90c: Publish through OIDC trusted publishing only, with the Ember Workbench release kit. Each version from this release on has npm provenance.
- Updated dependencies [03cc90c]
  - @meridian-ts/ember@1.2.0

## 1.1.0

### Patch Changes

- Updated dependencies [fa9b0fd]
  - @meridian-ts/ember@1.1.0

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
  - @meridian-ts/ember@1.0.0
