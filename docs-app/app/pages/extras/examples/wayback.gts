import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { MeridianMap } from '@meridian-ts/ember'
import { Wayback } from '@meridian-ts/wayback'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { WAYBACK, WAYBACK_PROTOCOLS } from 'docs-app/lib/wayback'

export default class WaybackExample extends Component {
  // `undefined` shows the newest release.
  @tracked release?: string

  setRelease = (id: string) => (this.release = id)

  <template>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @protocols={{WAYBACK_PROTOCOLS}}
      @initialViewState={{hash lng=-117.196 lat=34.056 zoom=15.6}}
      as |map|
    >
      <map.NavigationControl @position="top-right" />
      <Wayback
        @map={{map}}
        @timeline={{WAYBACK}}
        @release={{this.release}}
        @onReleaseChange={{this.setRelease}}
        as |wb|
      >
        <wb.Changes />
        <wb.Timeline />
      </Wayback>
    </MeridianMap>
  </template>
}
