# @meridian-ts/core

## 1.5.0

No changes in this release.

## 1.4.0

No changes in this release.

## 1.3.0

### Minor Changes

- 854ce00: `esriWayback()` in `@meridian-ts/esri` is an `ImageryTimeline` for Esri World Imagery Wayback. It gives the releases, the releases that changed the imagery at a point (`changesAt`), and the capture details of a release at a point (`captureAt`). It needs no key. `@meridian-ts/core` has the new `ImageryTimeline`, `ImageryRelease` and `ImageryCapture` types.

### Patch Changes

- d619cc3: The homepage and the docs links are now on https://ember-workbench.dev/.

## 1.2.0

### Patch Changes

- 03cc90c: Publish through OIDC trusted publishing only, with the Ember Workbench release kit. Each version from this release on has npm provenance.

## 1.1.0

No changes in this release.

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
