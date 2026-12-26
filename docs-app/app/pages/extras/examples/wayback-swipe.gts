import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { MeridianMap } from '@meridian-ts/ember'
import { WaybackSwipe } from '@meridian-ts/wayback'
import { MAP_STYLE } from 'docs-app/lib/demo'
import { WAYBACK, WAYBACK_PROTOCOLS } from 'docs-app/lib/wayback'

export default class WaybackSwipeExample extends Component {
  // `undefined`: the oldest release on the left, the newest on the right.
  @tracked left?: string
  @tracked right?: string

  setLeft = (id: string) => (this.left = id)
  setRight = (id: string) => (this.right = id)

  <template>
    <MeridianMap
      @mapStyle={{MAP_STYLE}}
      @protocols={{WAYBACK_PROTOCOLS}}
      @initialViewState={{hash lng=-117.196 lat=34.056 zoom=15.6}}
      as |map|
    >
      <WaybackSwipe
        @map={{map}}
        @timeline={{WAYBACK}}
        @left={{this.left}}
        @right={{this.right}}
        @onLeftChange={{this.setLeft}}
        @onRightChange={{this.setRight}}
      />
    </MeridianMap>
  </template>
}
