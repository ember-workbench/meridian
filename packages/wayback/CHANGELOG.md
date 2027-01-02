# @meridian-ts/wayback

## 1.5.0

### Patch Changes

- b8c5d3e: In `<WaybackSwipe>`, the label of each release list has the full name of the list, "Left release" and
  "Right release". Before, the label and `aria-label` gave two different names.
- Updated dependencies [0d7087c]
- Updated dependencies [0d7087c]
- Updated dependencies [0d7087c]
- Updated dependencies [4de54b6]
  - @meridian-ts/ember@1.5.0
  - @meridian-ts/core@1.5.0

## 1.4.0

### Patch Changes

- @meridian-ts/core@1.4.0
  - @meridian-ts/ember@1.4.0

## 1.3.0

### Minor Changes

- 854ce00: New package `@meridian-ts/wayback`: historical satellite imagery on a Meridian map. `<Wayback>` shows one release of an `ImageryTimeline` below the labels of the style. `<WaybackTimeline>` (a bar or a compact list) steps through the releases and plays them. `<WaybackSwipe>` compares two releases on two synced maps. `<WaybackChanges>` lists the releases in which the imagery at the map centre changed, and shows the capture details of a clicked point. The optional look is in `@meridian-ts/wayback/theme.css`.

  `@meridian-ts/test-support` has `WaybackTimelineHarness`, `WaybackSwipeHarness` and `WaybackChangesHarness`.

### Patch Changes

- Updated dependencies [d619cc3]
- Updated dependencies [854ce00]
  - @meridian-ts/core@1.3.0
  - @meridian-ts/ember@1.3.0
