// World Imagery Wayback. Esri has no REST reference page for these endpoints. The source of each
// request and response is the Esri wayback-core library (Apache-2.0):
//   https://github.com/Esri/wayback-core/blob/main/src/config/index.ts (the config file, tiles)
//   https://github.com/Esri/wayback-core/blob/main/src/wayback-items/waybackItems.ts (releases)
//   https://github.com/Esri/wayback-core/blob/main/src/change-detector/changeDetector.ts (tilemap)
//   https://github.com/Esri/wayback-core/blob/main/src/metadata/index.ts (metadata query)
// The app: https://livingatlas.arcgis.com/wayback/
// Query a map service layer: https://developers.arcgis.com/rest/services-reference/enterprise/query-map-service-layer/
import {
  createHttp,
  MeridianError,
  ProviderError,
  toLngLat,
  type AdapterOptions,
  type CallOptions,
  type ImageryCapture,
  type ImageryRelease,
  type ImageryTimeline,
  type LngLatLike,
} from '@meridian-ts/core'

export interface EsriWaybackOptions {
  /** A replacement for the global `fetch`. Tests use it. */
  fetch?: AdapterOptions['fetch']
  /** The URL of the Wayback config file. */
  configUrl?: string
  /**
   * The URL that replaces `https://wayback.maptiles.arcgis.com/arcgis/rest/services/World_Imagery`
   * in the tile templates and the tilemap requests. For example, the URL of a proxy.
   */
  tileUrl?: string
  /**
   * The URL that replaces `https://metadata.maptiles.arcgis.com/arcgis/rest/services` in the
   * metadata queries.
   */
  metadataUrl?: string
  attribution?: string
}

interface WaybackItem {
  itemID: string
  itemTitle: string
  itemURL: string
  metadataLayerUrl: string
  metadataLayerItemID: string
  layerIdentifier: string
}

/** A release, and its item in the config file. */
interface Entry {
  release: ImageryRelease
  item: WaybackItem
}

interface Tilemap {
  /** `1` when a release changed the tile, at or before the requested release. */
  data: number[]
  /** The release that last changed the tile. When it is absent, the requested release. */
  select?: number[]
  /** The bytes of the tile image. */
  size?: number[]
}

interface MetadataResponse {
  features?: { attributes: Record<string, unknown> }[]
  error?: { code?: unknown }
}

const CONFIG = 'https://s3-us-west-2.amazonaws.com/config.maptiles.arcgis.com/waybackconfig.json'
const TILES = 'https://wayback.maptiles.arcgis.com/arcgis/rest/services/World_Imagery'
const METADATA = 'https://metadata.maptiles.arcgis.com/arcgis/rest/services'
const ATTRIBUTION = 'Esri, Vantor, Earthstar Geographics, and the GIS User Community'
/** The most tilemap requests of one `changesAt`. A walk can go back through all 199 releases. */
const MAX_TILEMAP_REQUESTS = 60

/** Work that more than one caller waits for. It stops only when each caller aborts. */
interface Shared<T> {
  controller: AbortController
  /** The callers that wait and can abort. A caller with no signal never aborts. */
  callers: number
  result: Promise<T>
}

function start<T>(work: (signal: AbortSignal) => Promise<T>): Shared<T> {
  const controller = new AbortController()
  return { controller, callers: 0, result: work(controller.signal) }
}

function join<T>(shared: Shared<T>, signal?: AbortSignal): Promise<T> {
  if (!signal) {
    shared.callers++
    return shared.result
  }
  signal.throwIfAborted()
  shared.callers++
  return new Promise((resolve, reject) => {
    const stop = () => {
      if (--shared.callers === 0) shared.controller.abort(signal.reason)
      reject(signal.reason as Error)
    }
    signal.addEventListener('abort', stop, { once: true })
    shared.result.then(resolve, reject).finally(() => signal.removeEventListener('abort', stop))
  })
}

const text = (value: unknown) => (typeof value === 'string' && value ? value : undefined)
const number = (value: unknown) =>
  typeof value === 'number' && Number.isFinite(value) ? value : undefined

/** The Web Mercator tile `[x, y]` that contains the point. */
function tileOf(at: LngLatLike, z: number) {
  const [rawLng, rawLat] = toLngLat(at)
  // A map that shows world copies gives longitudes out of -180 to 180.
  const lng = ((((rawLng + 180) % 360) + 360) % 360) - 180
  const lat = Math.max(-85.0511, Math.min(85.0511, rawLat))
  const n = 2 ** z
  const rad = (lat * Math.PI) / 180
  const x = Math.floor(((lng + 180) / 360) * n)
  const y = Math.floor(((1 - Math.log(Math.tan(rad) + 1 / Math.cos(rad)) / Math.PI) / 2) * n)
  return [x, y] as const
}

/** The Esri World Imagery Wayback archive. It needs no key. */
export function esriWayback(options: EsriWaybackOptions = {}): ImageryTimeline & {
  changesAt: NonNullable<ImageryTimeline['changesAt']>
  captureAt: NonNullable<ImageryTimeline['captureAt']>
} {
  const name = 'esri-wayback'
  const { configUrl = CONFIG, tileUrl = TILES, metadataUrl = METADATA } = options
  const attribution = options.attribution ?? ATTRIBUTION
  // Each request has a full URL, because the requests go to three hosts.
  const http = createHttp({ provider: name, defaultBaseUrl: '', options: { fetch: options.fetch } })

  const request = async (signal: AbortSignal): Promise<Entry[]> => {
    const config = await http.get<Record<string, WaybackItem>>(configUrl, {}, { signal })
    return (
      Object.entries(config)
        .map(([id, item]) => {
          const date = /\d{4}-\d{2}-\d{2}/.exec(item.itemTitle)?.[0]
          const tiles = item.itemURL
            .replace(TILES, tileUrl)
            .replace('{level}', '{z}')
            .replace('{row}', '{y}')
            .replace('{col}', '{x}')
          const release = {
            id,
            date: date!,
            title: item.itemTitle,
            tiles,
            tileSize: 256,
            maxzoom: 23,
            attribution,
          }
          return { release, item }
        })
        // The release numbers are not in date order.
        .filter(entry => entry.release.date)
        .sort((a, b) => b.release.date.localeCompare(a.release.date))
    )
  }

  let cache: Shared<Entry[]> | undefined
  const load = (call?: CallOptions): Promise<Entry[]> => {
    call?.signal?.throwIfAborted()
    // A stopped request can still be in the cache until it rejects.
    if (!cache || cache.controller.signal.aborted) {
      const fresh = start(request)
      cache = fresh
      // A failed or stopped request is not kept, so the next call tries again.
      fresh.result.catch(() => {
        if (cache === fresh) cache = undefined
      })
    }
    return join(cache, call?.signal)
  }

  // The walk of wayback-core: each tilemap response names the release that last changed the
  // tile; the walk then asks the release before that one.
  const walk = async (z: number, x: number, y: number, signal: AbortSignal) => {
    const list = (await load({ signal })).map(entry => entry.release)
    const found: { release: ImageryRelease; size: number }[] = []
    let index = 0
    for (let requests = 0; index < list.length && requests < MAX_TILEMAP_REQUESTS; requests++) {
      const id = list[index]!.id
      const tilemap = await http.get<Tilemap>(
        `${tileUrl}/MapServer/tilemap/${id}/${z}/${y}/${x}`,
        {},
        { signal },
      )
      if (!tilemap?.data?.[0]) break
      const changed = tilemap.select?.[0] ? String(tilemap.select[0]) : id
      index = list.findIndex(release => release.id === changed)
      if (index < 0) break
      found.push({ release: list[index]!, size: tilemap.size?.[0] ?? 0 })
      index++
    }
    // Neighbours with the same tile size are one change: keep the oldest. wayback-core does
    // not do this at zoom 11 and less. shortcut: it does not compare the tile bytes, so two
    // different tiles with the same size are one change.
    return found
      .filter((change, i) => z <= 11 || found[i + 1]?.size !== change.size)
      .map(change => change.release)
  }

  // One search for each tile, kept for the life of the adapter. The timeline and the change
  // list of a map ask for the same tile after each move, so they share one search.
  const searches = new Map<string, Shared<ImageryRelease[]>>()

  return {
    name,

    async releases(call) {
      return (await load(call)).map(entry => entry.release)
    },

    async changesAt(at, zoom, call) {
      const z = Math.round(zoom)
      const [x, y] = tileOf(at, z)
      const key = `${z}/${y}/${x}`
      call?.signal?.throwIfAborted()
      let search = searches.get(key)
      // A stopped search can still be in the map until its walk rejects.
      if (!search || search.controller.signal.aborted) {
        const fresh = start(signal => walk(z, x, y, signal))
        searches.set(key, fresh)
        // A failed or stopped search is not kept, so the next call tries again.
        fresh.result.catch(() => {
          if (searches.get(key) === fresh) searches.delete(key)
        })
        search = fresh
      }
      return join(search, call?.signal)
    },

    async captureAt(release, at, zoom, call) {
      const entry = (await load(call)).find(e => e.release.id === release.id)
      if (!entry) throw new MeridianError(`${name}: no release ${JSON.stringify(release.id)}`)
      // Layer 0 has the metadata of zoom 23, and layer 13 of zoom 10 and less.
      const layer = Math.min(Math.max(23 - Math.round(zoom), 0), 13)
      const [x, y] = toLngLat(at)
      const body = await http.get<MetadataResponse>(
        `${entry.item.metadataLayerUrl.replace(METADATA, metadataUrl)}/${layer}/query`,
        {
          f: 'json',
          where: '1=1',
          outFields: 'SRC_DATE2,NICE_DESC,SRC_DESC,SAMP_RES,SRC_ACC',
          geometry: JSON.stringify({ spatialReference: { wkid: 4326 }, x, y }),
          geometryType: 'esriGeometryPoint',
          spatialRel: 'esriSpatialRelIntersects',
          returnGeometry: false,
        },
        call,
      )
      // ArcGIS can give HTTP 200 with `{ error: { code } }`.
      if (body?.error) throw new ProviderError(name, Number(body.error.code) || 0, body)
      const a = body?.features?.[0]?.attributes
      if (!a) return undefined
      const date = number(a.SRC_DATE2)
      const capture: ImageryCapture = {
        date: date === undefined ? undefined : new Date(date).toISOString().slice(0, 10),
        provider: text(a.NICE_DESC),
        source: text(a.SRC_DESC),
        resolution: number(a.SAMP_RES),
        accuracy: number(a.SRC_ACC),
      }
      return capture
    },
  }
}
