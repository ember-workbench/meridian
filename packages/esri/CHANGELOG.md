# @meridian-ts/esri

## 1.5.0

### Patch Changes

- a165724: `esriWayback`: a caller that aborts does not stop the config request for the other callers. Before, each caller that waited for the first request got the `AbortError` of the first caller. A call with a signal that is already aborted always rejects.
- a165724: The street of an address keeps its digits when the house number is last. Before, `Straße des 17. Juni 1` became `Straße des 7. Juni 1`.
- @meridian-ts/core@1.5.0

## 1.4.0

### Patch Changes

- @meridian-ts/core@1.4.0

## 1.3.0

### Minor Changes

- 854ce00: `esriWayback()` in `@meridian-ts/esri` is an `ImageryTimeline` for Esri World Imagery Wayback. It gives the releases, the releases that changed the imagery at a point (`changesAt`), and the capture details of a release at a point (`captureAt`). It needs no key. `@meridian-ts/core` has the new `ImageryTimeline`, `ImageryRelease` and `ImageryCapture` types.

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
