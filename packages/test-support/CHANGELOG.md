# @meridian-ts/test-support

## 1.5.0

No changes in this release.

## 1.4.0

No changes in this release.

## 1.3.0

### Minor Changes

- 854ce00: New package `@meridian-ts/wayback`: historical satellite imagery on a Meridian map. `<Wayback>` shows one release of an `ImageryTimeline` below the labels of the style. `<WaybackTimeline>` (a bar or a compact list) steps through the releases and plays them. `<WaybackSwipe>` compares two releases on two synced maps. `<WaybackChanges>` lists the releases in which the imagery at the map centre changed, and shows the capture details of a clicked point. The optional look is in `@meridian-ts/wayback/theme.css`.

  `@meridian-ts/test-support` has `WaybackTimelineHarness`, `WaybackSwipeHarness` and `WaybackChangesHarness`.

### Patch Changes

- d619cc3: The homepage and the docs links are now on https://ember-workbench.dev/.

## 1.2.0

### Minor Changes

- 665a4fc: `MapHarness` has `layerType(map, id)` and `zoom(map)`. They read the map instance that the test gives, so a test can assert on a layer and on the camera with `@harnessed-ts/should`: `await map.zoom(instance).should.be.above(12)`. The README sample uses `.should` matchers.

### Patch Changes

- 03cc90c: Publish through OIDC trusted publishing only, with the Ember Workbench release kit. Each version from this release on has npm provenance.

## 1.1.0

### Minor Changes

- fa9b0fd: Test harnesses for Meridian maps.

  - New package `@meridian-ts/test-support`: harnesses on harnessed for the map, markers, popups,
    the controls, the place search, the geocoder control and the route steps. Each harness finds
    its component by role and accessible name, and runs with each harnessed driver.
  - `<map.Popup>` is a non-modal dialog named "Map popup". The new `@label` argument changes the
    name.
  - `<DirectionsSteps>` names its list "Route steps". `aria-label` changes the name.
