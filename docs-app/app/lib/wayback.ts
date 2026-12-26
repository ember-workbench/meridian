import type { ImageryRelease, ImageryTimeline } from '@meridian-ts/core'
import { esriWayback } from '@meridian-ts/esri'
import { OFFLINE } from 'docs-app/lib/demo'

// A PNG of 1 x 1 pixel, for the tiles of the offline releases.
const PNG = Uint8Array.from(
  atob(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  ),
  c => c.charCodeAt(0),
).buffer

/** The protocol of the offline tiles: `@protocols={{WAYBACK_PROTOCOLS}}`. */
export const WAYBACK_PROTOCOLS = {
  wbguide: () => Promise.resolve({ data: PNG.slice(0) }),
}

const release = (id: string, date: string): ImageryRelease => ({
  id,
  date,
  title: `World Imagery (Wayback ${date})`,
  tiles: `wbguide://${id}/{z}/{y}/{x}`,
  tileSize: 256,
  maxzoom: 19,
  attribution: 'Offline sample imagery',
})

const RELEASES = [
  release('30', '2024-05-01'),
  release('20', '2021-03-10'),
  release('10', '2019-11-20'),
]

/** Three releases with no request, for the test suite. */
const offline: ImageryTimeline = {
  name: 'offline',
  releases: () => Promise.resolve(RELEASES),
  changesAt: () => Promise.resolve([RELEASES[0]!, RELEASES[2]!]),
  captureAt: () =>
    Promise.resolve({ date: '2023-08-02', provider: 'Sample Imaging Co.', resolution: 0.3 }),
}

/** The live Esri Wayback archive in the browser, and three offline releases in the test suite. */
export const WAYBACK: ImageryTimeline = OFFLINE ? offline : esriWayback()
