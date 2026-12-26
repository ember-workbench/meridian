# @meridian-ts/wayback

Historical satellite imagery on a [Meridian](https://ember-workbench.dev/meridian/) map. Step
through the dates of an imagery archive and play them, compare two dates with a swipe, and find
when a place changed.

```sh
pnpm add @meridian-ts/wayback
```

```gts
import { MeridianMap } from '@meridian-ts/ember'
import { esriWayback } from '@meridian-ts/esri'
import { Wayback } from '@meridian-ts/wayback'
import '@meridian-ts/ember/theme.css'
import '@meridian-ts/wayback/theme.css'

const timeline = esriWayback()

<template>
  <MeridianMap @mapStyle={{this.style}} as |map|>
    <Wayback
      @map={{map}}
      @timeline={{timeline}}
      @release={{this.release}}
      @onReleaseChange={{this.setRelease}}
      as |wb|
    >
      <wb.Timeline />
      <wb.Changes />
    </Wayback>
  </MeridianMap>
</template>
```

- `<Wayback>` shows the imagery of one release, below the labels of the style.
- `<WaybackTimeline @variant="bar">` (or `"compact"`) has step, play, speed and "Changes here only".
- `<WaybackSwipe @left @right>` shows a second map over the first, with a divider.
- `<WaybackChanges>` lists the releases in which the imagery at the map centre changed. A click on
  the map shows the capture details of the point.

The components take an `ImageryTimeline` of `@meridian-ts/core`. The Esri adapter is
`esriWayback()` of `@meridian-ts/esri`. Read the Esri terms of use before you use it.
