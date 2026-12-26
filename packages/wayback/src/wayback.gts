import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import type { WithBoundArgs } from '@glint/template'
import type { ImageryRelease, ImageryTimeline } from '@meridian-ts/core'
import type { MapApi } from '@meridian-ts/ember'
import ReleaseLayer from './release-layer.gts'
import WaybackTimeline from './timeline.gts'
import WaybackChanges from './changes.gts'
import { pick, releasesOf } from './releases.ts'

type Bound = 'map' | 'timeline' | 'release' | 'onReleaseChange'

export interface WaybackSignature {
  Args: {
    /** The value that `<MeridianMap>` yields. */
    map: MapApi
    /** The imagery archive, for example `esriWayback()` of `@meridian-ts/esri`. */
    timeline: ImageryTimeline
    /** The id of the release to show. Default: the newest release. */
    release?: string
    /** The user or a control chose a release. Set `@release` to its id. */
    onReleaseChange?: (id: string) => void
    /** The id of the layer that the imagery goes below. Default: the first symbol layer. */
    beforeId?: string
    /** From 0 to 1. Default 1. */
    opacity?: number
  }
  Blocks: {
    default: [
      wayback: {
        /** All releases, the newest first. Empty until they load. */
        releases: ImageryRelease[]
        /** The release on the map. */
        release: ImageryRelease | undefined
        loading: boolean
        error: unknown
        /** Calls `@onReleaseChange`. */
        select: (id: string) => void
        /** `<WaybackTimeline>` with `@map`, `@timeline`, `@release` and `@onReleaseChange` set. */
        Timeline: WithBoundArgs<typeof WaybackTimeline, Bound>
        /** `<WaybackChanges>` with `@map`, `@timeline`, `@release` and `@onReleaseChange` set. */
        Changes: WithBoundArgs<typeof WaybackChanges, Bound>
      },
    ]
  }
}

/**
 * The imagery of one release of `@timeline`, below the labels of the style. The component is
 * controlled: the controls call `@onReleaseChange`, and the app sets `@release`. Without
 * `@release`, the component keeps the choice itself.
 */
export default class Wayback extends Component<WaybackSignature> {
  private list = releasesOf(this, () => this.args.timeline)
  @tracked private chosen?: string

  private get releases(): ImageryRelease[] {
    return this.list.value ?? []
  }

  private get release(): ImageryRelease | undefined {
    return pick(this.releases, this.args.release ?? this.chosen)
  }

  private select = (id: string) => {
    this.chosen = id
    this.args.onReleaseChange?.(id)
  }

  <template>
    {{#if this.release}}
      <ReleaseLayer
        @map={{@map}}
        @release={{this.release}}
        @beforeId={{@beforeId}}
        @opacity={{@opacity}}
      />
    {{/if}}
    {{yield
      (hash
        releases=this.releases
        release=this.release
        loading=this.list.isLoading
        error=this.list.error
        select=this.select
        Timeline=(component
          WaybackTimeline
          map=@map
          timeline=@timeline
          release=this.release.id
          onReleaseChange=this.select
        )
        Changes=(component
          WaybackChanges
          map=@map
          timeline=@timeline
          release=this.release.id
          onReleaseChange=this.select
        )
      )
    }}
  </template>
}
