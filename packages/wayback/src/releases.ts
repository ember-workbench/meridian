import { tracked } from '@glimmer/tracking'
import { registerDestructor } from '@ember/destroyable'
import type { ImageryRelease, ImageryTimeline } from '@meridian-ts/core'
import { query, type QueryState } from '@meridian-ts/ember'
import type { Map as MapLibreMap } from 'maplibre-gl'

const cache = new WeakMap<ImageryTimeline, Promise<ImageryRelease[]>>()

/** The releases of a timeline. All components share one request for each timeline. */
export function loadReleases(timeline: ImageryTimeline): Promise<ImageryRelease[]> {
  let releases = cache.get(timeline)
  if (!releases) {
    releases = timeline.releases()
    cache.set(timeline, releases)
    // A failed request can start again later.
    releases.catch(() => cache.delete(timeline))
  }
  return releases
}

/** The releases of `@timeline`, newest first, for a template. */
export function releasesOf(
  owner: object,
  timeline: () => ImageryTimeline,
): QueryState<ImageryRelease[]> {
  return query(owner, {
    args: () => [timeline()] as const,
    run: ([value]) => loadReleases(value),
  })
}

/** The release with the id, or the newest release. */
export function pick(
  releases: ImageryRelease[],
  id: string | undefined,
): ImageryRelease | undefined {
  return releases.find(release => release.id === id) ?? releases[0]
}

/** `2024-05-01` as `May 1, 2024`. */
export function formatDate(date: string): string {
  return new Date(`${date}T00:00:00Z`).toLocaleDateString('en', {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    timeZone: 'UTC',
  })
}

/** The centre and the zoom of the map after each move. */
export class MapView {
  @tracked center: { lat: number; lng: number }
  @tracked zoom: number

  constructor(owner: object, map: MapLibreMap) {
    const read = () => {
      const { lat, lng } = map.getCenter()
      this.center = { lat, lng }
      this.zoom = map.getZoom()
    }
    const { lat, lng } = map.getCenter()
    this.center = { lat, lng }
    this.zoom = map.getZoom()
    map.on('moveend', read)
    registerDestructor(owner, () => map.off('moveend', read))
  }
}
