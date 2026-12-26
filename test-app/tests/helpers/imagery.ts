import type { ImageryCapture, ImageryRelease, ImageryTimeline, LngLatLike } from '@meridian-ts/core'
import type { Map as MapLibreMap, StyleSpecification } from 'maplibre-gl'

/** The protocol of the fake tiles. Give it to the map: `@protocols={{hash wbtest=TILES}}`. */
export const PROTOCOL = 'wbtest'

// A PNG of 1 x 1 pixel.
const PNG = Uint8Array.from(
  atob(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  ),
  c => c.charCodeAt(0),
).buffer

// The tiles of a release id in this set wait until the test releases them.
const held = new Map<string, Promise<void>>()

/** Makes the tiles of the release wait. Call the function that it returns to send them. */
export function holdTiles(id: string): () => void {
  let release!: () => void
  held.set(
    id,
    new Promise(resolve => {
      release = () => {
        held.delete(id)
        resolve()
      }
    }),
  )
  return release
}

/** Answers each tile request of a fake release with the PNG, and makes no network request. */
export async function TILES(request: { url: string }) {
  const id = request.url.slice(`${PROTOCOL}://`.length).split('/')[0] ?? ''
  await held.get(id)
  return { data: PNG.slice(0) }
}

export const release = (id: string, date: string): ImageryRelease => ({
  id,
  date,
  title: `World Imagery (Wayback ${date})`,
  tiles: `${PROTOCOL}://${id}/{z}/{y}/{x}`,
  tileSize: 256,
  maxzoom: 19,
  attribution: 'Fake imagery',
})

/** Three releases, the newest first, as the contract says. */
export const RELEASES = [
  release('30', '2024-05-01'),
  release('20', '2021-03-10'),
  release('10', '2019-11-20'),
]

export const CAPTURE: ImageryCapture = {
  date: '2023-08-02',
  provider: 'Sample Imaging Co.',
  resolution: 0.3,
}

/**
 * An in-memory `ImageryTimeline` that records its calls. `changes` are the ids that
 * `changesAt` gives. `hang` makes the first `changesAt` wait until its signal aborts.
 */
export function fakeTimeline(
  options: { fail?: boolean; changes?: string[] | false; capture?: boolean; hang?: boolean } = {},
) {
  const calls = {
    releases: 0,
    changesAt: [] as { at: LngLatLike; zoom: number; signal?: AbortSignal }[],
    captureAt: [] as { release: ImageryRelease; at: LngLatLike }[],
  }
  const timeline: ImageryTimeline = {
    name: 'fake',
    releases: async () => {
      calls.releases++
      if (options.fail) throw new Error('no releases')
      return RELEASES
    },
  }
  const changes = options.changes ?? ['30', '10']
  if (changes) {
    timeline.changesAt = (at, zoom, call) => {
      calls.changesAt.push({ at, zoom, signal: call?.signal })
      const result = RELEASES.filter(r => changes.includes(r.id))
      if (!options.hang || calls.changesAt.length > 1) return Promise.resolve(result)
      return new Promise((_, reject) =>
        call?.signal?.addEventListener('abort', () => reject(call.signal?.reason)),
      )
    }
  }
  if (options.capture !== false) {
    timeline.captureAt = async (release, at) => {
      calls.captureAt.push({ release, at })
      return CAPTURE
    }
  }
  return { timeline, calls }
}

/** A style with a label layer, so a test can see where the imagery goes. */
export const LABEL_STYLE: StyleSpecification = {
  version: 8,
  sources: { points: { type: 'geojson', data: { type: 'FeatureCollection', features: [] } } },
  layers: [
    { id: 'land', type: 'background', paint: { 'background-color': '#eee' } },
    { id: 'labels', type: 'symbol', source: 'points' },
  ],
}

/** The release id of each raster layer of the map, in drawing order (bottom first). */
export function imageryLayers(map: MapLibreMap): string[] {
  // While a new style loads, `getStyle()` gives `undefined`.
  const style = map.getStyle() as ReturnType<MapLibreMap['getStyle']> | undefined
  if (!style) return []
  return style.layers.flatMap(layer => {
    if (layer.type !== 'raster') return []
    const source = style.sources[layer.source]
    const tiles = source && 'tiles' in source ? source.tiles?.[0] : undefined
    return tiles ? [tiles.slice(`${PROTOCOL}://`.length).split('/')[0] ?? ''] : []
  })
}

/** The ids of all layers of the map, in drawing order. */
export const layerIds = (map: MapLibreMap) =>
  (map.getStyle() as ReturnType<MapLibreMap['getStyle']> | undefined)?.layers.map(
    layer => layer.id,
  ) ?? []
