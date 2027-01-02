# @meridian-ts/here

## 1.5.0

### Patch Changes

- e471a47: `geocoding.forward` accepts a `bbox` that crosses the 180th meridian. Before, it gave no results for such a `bbox`.
- e471a47: An empty `countries` or `categories` list filters nothing. Before, `geocoding.autocomplete` and `places.search` gave no results for an empty list.
- e471a47: `routing.directions` accepts a route with a very long line. Before, more than about 120 000 points in one section gave a `RangeError`.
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
