import { tracked } from '@glimmer/tracking'
import { hash } from '@ember/helper'
import { MeridianMap } from '@meridian-ts/ember'
import { esriWayback } from '@meridian-ts/esri'
import { Wayback, WaybackSwipe } from '@meridian-ts/wayback'
import { WaybackTimelineHarness } from '@meridian-ts/test-support'
import type { PlayContext } from '@jig-ts/harnessed'
import { createStoryActions, createStoryProps } from '@jig-ts/ember'
import { MAP_STYLE, OFFLINE, recordedFetch } from 'test-app/tests/stories/support/demo'
import { eventually } from 'test-app/tests/stories/support/play'
import { TILES } from 'test-app/tests/helpers/imagery'
import config from '../../../../packages/esri/tests/fixtures/wayback/config.json'
import metadata from '../../../../packages/esri/tests/fixtures/wayback/metadata.json'
import tilemap3692 from '../../../../packages/esri/tests/fixtures/wayback/tilemap-3692.json'
import tilemap32246 from '../../../../packages/esri/tests/fixtures/wayback/tilemap-32246.json'
import tilemap64001 from '../../../../packages/esri/tests/fixtures/wayback/tilemap-64001.json'
import tilemapOcean from '../../../../packages/esri/tests/fixtures/wayback/tilemap-ocean.json'
import '@meridian-ts/ember/theme.css'
import '@meridian-ts/wayback/theme.css'

// In the browser this is the live Esri Wayback archive. In the test run the requests get the
// recorded responses of the adapter tests, and the tiles come from the `wbtest` protocol.
const timeline = esriWayback(
  OFFLINE
    ? {
        tileUrl: 'wbtest://tiles',
        fetch: recordedFetch([
          { match: '/tilemap/3692/', body: tilemap3692 },
          { match: '/tilemap/32246/', body: tilemap32246 },
          { match: '/tilemap/64001/', body: tilemap64001 },
          { match: '/tilemap/', body: tilemapOcean },
          { match: '/query', body: metadata },
          { match: 'config.json', body: config },
        ]),
      }
    : {},
)

const PROTOCOLS = { wbtest: TILES }

class State {
  @tracked release?: string
  @tracked left?: string
  @tracked right?: string
  setRelease = (id: string) => {
    this.release = id
    story.actions.onReleaseChange(id)
  }
  setLeft = (id: string) => (this.left = id)
  setRight = (id: string) => (this.right = id)
}

const state = new State()

export const story = {
  name: 'Meridian/Draw and deck/Wayback',
  parameters: { order: 3 },
  props: createStoryProps({
    mode: {
      type: 'select',
      label: 'Mode',
      defaultValue: 'timeline',
      options: ['timeline', 'swipe'],
      description: 'timeline: step and play the dates. swipe: compare two dates.',
    },
    variant: {
      type: 'select',
      label: 'Timeline',
      defaultValue: 'bar',
      options: ['bar', 'compact'],
    },
    changes: {
      type: 'boolean',
      label: 'Change list',
      defaultValue: false,
      description: 'The releases in which the imagery at the map centre changed.',
    },
  }),
  actions: createStoryActions({
    onReleaseChange: (id: string) => `release: ${id}`,
  }),
  harness: WaybackTimelineHarness,
  play: OFFLINE
    ? async ({ harness }: PlayContext<WaybackTimelineHarness>) => {
        await eventually(async () => (await harness.count()) > 0, 'No timeline comes.')
        const newest = await harness.date()
        await harness.previous()
        await eventually(
          async () => (await harness.date()) !== newest,
          'The timeline does not go back.',
        )
      }
    : undefined,
}

export const template = <template>
  <MeridianMap
    style="height: 480px"
    @mapStyle={{MAP_STYLE}}
    @protocols={{PROTOCOLS}}
    @initialViewState={{hash lng=-117.196 lat=34.056 zoom=15.6}}
    as |map|
  >
    <map.NavigationControl @position="top-right" />
    {{#if (isSwipe story.props.mode)}}
      <WaybackSwipe
        @map={{map}}
        @timeline={{timeline}}
        @left={{state.left}}
        @right={{state.right}}
        @onLeftChange={{state.setLeft}}
        @onRightChange={{state.setRight}}
      />
    {{else}}
      <Wayback
        @map={{map}}
        @timeline={{timeline}}
        @release={{state.release}}
        @onReleaseChange={{state.setRelease}}
        as |wb|
      >
        <wb.Timeline @variant={{variantOf story.props.variant}} />
        {{#if story.props.changes}}
          <wb.Changes />
        {{/if}}
      </Wayback>
    {{/if}}
  </MeridianMap>
</template>

function isSwipe(mode: unknown) {
  return mode === 'swipe'
}

function variantOf(variant: unknown): 'bar' | 'compact' {
  return variant === 'compact' ? 'compact' : 'bar'
}
