import { describe, expect, it } from 'vitest'
import { imageryConformance, routingFetch } from '@meridian-ts/conformance'
import { MeridianError, ProviderError } from '@meridian-ts/core'
import { esriWayback } from '../src/index'
import config from './fixtures/wayback/config.json'
import tilemap3692 from './fixtures/wayback/tilemap-3692.json'
import tilemap32246 from './fixtures/wayback/tilemap-32246.json'
import tilemap64001 from './fixtures/wayback/tilemap-64001.json'
import tilemapOcean from './fixtures/wayback/tilemap-ocean.json'
import metadata from './fixtures/wayback/metadata.json'
import metadataEmpty from './fixtures/wayback/metadata-empty.json'

const CONFIG = 'https://s3-us-west-2.amazonaws.com/config.maptiles.arcgis.com/waybackconfig.json'
const TILEMAP =
  'https://wayback.maptiles.arcgis.com/arcgis/rest/services/World_Imagery/MapServer/tilemap'
const METADATA =
  'https://metadata.maptiles.arcgis.com/arcgis/rest/services/World_Imagery_Metadata_2026_r11/MapServer'
// The recorded tile: z16, row 26167, column 11433 (Redlands, CA).
const REDLANDS = { lat: 34.056, lng: -117.196 }
const OCEAN = { lat: 0, lng: -140 }

const tilemaps: Record<string, unknown> = {
  '3692': tilemap3692,
  '32246': tilemap32246,
  '64001': tilemap64001,
}

/** Gives the recorded response of each Wayback request. */
const route = (url: string): unknown => {
  if (url.endsWith('config.json')) return config
  const tile = /\/tilemap\/(\d+)\/(\d+)\/(\d+)\/(\d+)$/.exec(url)
  if (tile) {
    const [, release, , row, col] = tile
    if (row === '26167' && col === '11433') return tilemaps[release!] ?? { data: [0] }
    return tilemapOcean
  }
  if (url.includes('/query?')) {
    const point = JSON.parse(new URL(url).searchParams.get('geometry')!) as { x: number }
    return point.x === REDLANDS.lng ? metadata : metadataEmpty
  }
  throw new Error(`no fixture for ${url}`)
}

imageryConformance({
  name: 'esri-wayback',
  create: options => esriWayback(options),
  route,
  at: REDLANDS,
  zoom: 16,
})

describe('esriWayback', () => {
  it('gives the releases sorted by the date in the title, the newest first', async () => {
    const { fetch, urls } = routingFetch(route)
    const releases = await esriWayback({ fetch }).releases()
    expect(urls).toEqual([CONFIG])
    expect(releases.map(r => [r.id, r.date])).toEqual([
      ['3692', '2026-11-18'],
      ['43291', '2026-10-29'],
      ['63116', '2026-09-24'],
      ['26334', '2026-08-05'],
      ['32246', '2026-06-30'],
      ['10842', '2026-05-28'],
      ['22869', '2026-03-26'],
      ['64001', '2026-02-26'],
    ])
    expect(releases[0]).toEqual({
      id: '3692',
      date: '2026-11-18',
      title: 'World Imagery (Wayback 2026-11-18)',
      tiles:
        'https://wayback.maptiles.arcgis.com/arcgis/rest/services/World_Imagery/WMTS/1.0.0/default028mm/MapServer/tile/3692/{z}/{y}/{x}',
      tileSize: 256,
      maxzoom: 23,
      attribution: 'Esri, Vantor, Earthstar Geographics, and the GIS User Community',
    })
  })

  it('requests the config file once for each instance', async () => {
    const { fetch, urls } = routingFetch(route)
    const timeline = esriWayback({ fetch })
    await timeline.releases()
    await timeline.releases()
    await timeline.changesAt(REDLANDS, 16)
    expect(urls.filter(url => url === CONFIG)).toHaveLength(1)
  })

  it('stops a shared config request only when each caller aborts', async () => {
    const { fetch, urls, signals } = routingFetch(route)
    const timeline = esriWayback({ fetch })
    const first = new AbortController()
    const one = timeline.releases({ signal: first.signal })
    const search = new AbortController()
    const changes = timeline.changesAt(REDLANDS, 16, { signal: search.signal })
    const two = timeline.releases()
    first.abort()
    search.abort()
    await expect(one).rejects.toMatchObject({ name: 'AbortError' })
    await expect(changes).rejects.toMatchObject({ name: 'AbortError' })
    expect(await two).toHaveLength(8)
    expect(urls).toEqual([CONFIG])
    expect(signals[0]!.aborted).toBe(false)
  })

  it('stops the config request when its only caller aborts, and then tries again', async () => {
    const { fetch, signals } = routingFetch(route)
    const timeline = esriWayback({ fetch })
    const caller = new AbortController()
    const stopped = timeline.releases({ signal: caller.signal })
    caller.abort()
    const next = timeline.releases()
    await expect(stopped).rejects.toMatchObject({ name: 'AbortError' })
    expect(signals[0]!.aborted).toBe(true)
    expect(await next).toHaveLength(8)
  })

  it('does not keep a failed config request', async () => {
    let fail = true
    const timeline = esriWayback({
      fetch: (async (input: string | URL | Request) =>
        fail
          ? new Response('{}', { status: 503 })
          : new Response(JSON.stringify(route(String(input))))) as typeof globalThis.fetch,
    })
    await expect(timeline.releases()).rejects.toBeInstanceOf(ProviderError)
    fail = false
    expect(await timeline.releases()).toHaveLength(8)
  })

  it('uses the configUrl, tileUrl, metadataUrl and attribution options', async () => {
    const { fetch, urls } = routingFetch(route)
    const timeline = esriWayback({
      fetch,
      configUrl: 'https://proxy.test/wayback/config.json',
      tileUrl: 'https://proxy.test/wayback/tiles',
      metadataUrl: 'https://proxy.test/wayback/metadata',
      attribution: 'Esri',
    })
    const [release] = await timeline.releases()
    expect(release!.tiles).toBe(
      'https://proxy.test/wayback/tiles/WMTS/1.0.0/default028mm/MapServer/tile/3692/{z}/{y}/{x}',
    )
    expect(release!.attribution).toBe('Esri')
    await timeline.changesAt(OCEAN, 16)
    await timeline.captureAt(release!, REDLANDS, 16)
    expect(urls.map(url => url.split('?')[0])).toEqual([
      'https://proxy.test/wayback/config.json',
      'https://proxy.test/wayback/tiles/MapServer/tilemap/3692/16/32768/7281',
      'https://proxy.test/wayback/metadata/World_Imagery_Metadata_2026_r11/MapServer/7/query',
    ])
  })

  describe('changesAt', () => {
    it('walks the tilemap back, and keeps the oldest release of each size', async () => {
      const { fetch, urls } = routingFetch(route)
      const changes = await esriWayback({ fetch }).changesAt([-117.196, 34.056], 15.6)
      // 3692 selects 26334 (24719 bytes). 32246 selects 22869 (32057). 64001 has no `select`
      // (32057), and it is the oldest release: the walk stops. 22869 and 64001 have one size.
      expect(urls.slice(1)).toEqual([
        `${TILEMAP}/3692/16/26167/11433`,
        `${TILEMAP}/32246/16/26167/11433`,
        `${TILEMAP}/64001/16/26167/11433`,
      ])
      expect(changes.map(r => r.id)).toEqual(['26334', '64001'])
    })

    it('keeps each release at zoom 11 and less, as wayback-core does', async () => {
      // A route that gives the z16 responses for each tile.
      const { fetch } = routingFetch(url =>
        route(url.replace(/\/\d+\/\d+\/\d+$/, '/16/26167/11433')),
      )
      const changes = await esriWayback({ fetch }).changesAt(REDLANDS, 11)
      expect(changes.map(r => r.id)).toEqual(['26334', '22869', '64001'])
    })

    it('searches each tile one time, for calls at the same time and after', async () => {
      const { fetch, urls } = routingFetch(route)
      const wayback = esriWayback({ fetch })
      const [a, b] = await Promise.all([
        wayback.changesAt(REDLANDS, 16),
        wayback.changesAt(REDLANDS, 16),
      ])
      const c = await wayback.changesAt(REDLANDS, 16.2)
      expect(b).toEqual(a)
      expect(c).toEqual(a)
      expect(urls.filter(url => url.includes('/tilemap/'))).toHaveLength(3)
    })

    it('stops a shared search only when each caller aborts', async () => {
      const { fetch } = routingFetch(route)
      const wayback = esriWayback({ fetch })
      const first = new AbortController()
      const one = wayback.changesAt(REDLANDS, 16, { signal: first.signal })
      const two = wayback.changesAt(REDLANDS, 16)
      first.abort()
      await expect(one).rejects.toMatchObject({ name: 'AbortError' })
      expect((await two).length).toBeGreaterThan(0)
    })

    it('starts a new search after an abort, while the release list still loads', async () => {
      let send!: () => void
      const gate = new Promise<void>(resolve => (send = resolve))
      const { fetch } = routingFetch(route)
      const slow = (async (input: string | URL | Request, init?: RequestInit) => {
        if (String(input).endsWith('config.json')) await gate
        return fetch(input, init)
      }) as typeof globalThis.fetch
      const wayback = esriWayback({ fetch: slow })
      void wayback.releases()
      const old = new AbortController()
      const first = wayback.changesAt(REDLANDS, 16, { signal: old.signal })
      old.abort()
      await expect(first).rejects.toMatchObject({ name: 'AbortError' })
      const second = wayback.changesAt(REDLANDS, 16, { signal: new AbortController().signal })
      send()
      expect((await second).length).toBeGreaterThan(0)
    })

    it('rejects a signal that is already aborted, and makes no request', async () => {
      const { fetch, urls } = routingFetch(route)
      const controller = new AbortController()
      controller.abort()
      await expect(
        esriWayback({ fetch }).changesAt(REDLANDS, 16, { signal: controller.signal }),
      ).rejects.toMatchObject({ name: 'AbortError' })
      expect(urls).toEqual([])
    })

    it('finds the same tile for a longitude of a world copy', async () => {
      const { fetch, urls } = routingFetch(route)
      const wayback = esriWayback({ fetch })
      const here = await wayback.changesAt(REDLANDS, 16)
      const copy = await wayback.changesAt({ lat: REDLANDS.lat, lng: REDLANDS.lng + 360 }, 16)
      expect(copy).toEqual(here)
      expect(urls.filter(url => url.includes('/tilemap/'))).toHaveLength(3)
    })

    it('does not keep a failed search', async () => {
      let fail = true
      const { fetch } = routingFetch(url => {
        if (url.includes('/tilemap/') && fail) throw new TypeError('offline')
        return route(url)
      })
      const wayback = esriWayback({ fetch })
      await expect(wayback.changesAt(REDLANDS, 16)).rejects.toThrow()
      fail = false
      expect((await wayback.changesAt(REDLANDS, 16)).length).toBeGreaterThan(0)
    })

    it('stops when the tile has no change', async () => {
      const { fetch, urls } = routingFetch(route)
      expect(await esriWayback({ fetch }).changesAt(OCEAN, 16)).toEqual([])
      expect(urls).toHaveLength(2)
    })

    it('stops at a selected release that is not in the config file', async () => {
      const { fetch, urls } = routingFetch(url =>
        url.includes('/tilemap/') ? { data: [1], select: [1], size: [5] } : route(url),
      )
      expect(await esriWayback({ fetch }).changesAt(REDLANDS, 16)).toEqual([])
      expect(urls).toHaveLength(2)
    })

    it('makes 60 tilemap requests or fewer', async () => {
      const releases = Object.fromEntries(
        Array.from({ length: 100 }, (_, i) => [
          String(i + 1),
          {
            ...config['3692'],
            itemTitle: `World Imagery (Wayback ${2000 + i}-01-01)`,
          },
        ]),
      )
      // Each release changed the tile, and each tile has a new size.
      const { fetch, urls } = routingFetch(url => {
        if (url === CONFIG) return releases
        const release = /tilemap\/(\d+)\//.exec(url)![1]
        return { data: [1], size: [Number(release)] }
      })
      const changes = await esriWayback({ fetch }).changesAt(REDLANDS, 16)
      expect(urls).toHaveLength(61)
      expect(changes).toHaveLength(60)
      expect(changes[0]!.id).toBe('100')
    })

    it('gives each request a signal that aborts when the caller aborts', async () => {
      const { fetch, signals } = routingFetch(route)
      const controller = new AbortController()
      await esriWayback({ fetch }).changesAt(REDLANDS, 16, { signal: controller.signal })
      expect(signals).toHaveLength(4)
      for (const signal of signals) expect(signal).toBeInstanceOf(AbortSignal)

      const stopped = routingFetch(route)
      const caller = new AbortController()
      const search = esriWayback({ fetch: stopped.fetch }).changesAt(REDLANDS, 16, {
        signal: caller.signal,
      })
      caller.abort()
      await expect(search).rejects.toMatchObject({ name: 'AbortError' })
      await Promise.resolve()
      for (const signal of stopped.signals) expect(signal?.aborted).toBe(true)
    })

    it('rejects with ProviderError for an HTTP error of the tilemap', async () => {
      const failing = esriWayback({
        fetch: (async (input: string | URL | Request) =>
          String(input) === CONFIG
            ? new Response(JSON.stringify(config))
            : new Response('{}', { status: 500 })) as typeof globalThis.fetch,
      })
      const error = await failing.changesAt(REDLANDS, 16).catch((e: unknown) => e)
      expect(error).toBeInstanceOf(ProviderError)
      expect((error as ProviderError).status).toBe(500)
    })
  })

  describe('captureAt', () => {
    it('queries the metadata layer of the release, and maps the fields', async () => {
      const { fetch, urls } = routingFetch(route)
      const timeline = esriWayback({ fetch })
      const [release] = await timeline.releases()
      const capture = await timeline.captureAt(release!, REDLANDS, 16.4)
      expect(capture).toEqual({
        date: '2026-05-23',
        provider: 'San Bernardino County',
        source: '1ft ortho imagery',
        resolution: 1,
        accuracy: 99999,
      })
      const url = new URL(urls[1]!)
      expect(url.origin + url.pathname).toBe(`${METADATA}/7/query`)
      expect(Object.fromEntries(url.searchParams)).toEqual({
        f: 'json',
        where: '1=1',
        outFields: 'SRC_DATE2,NICE_DESC,SRC_DESC,SAMP_RES,SRC_ACC',
        geometry: JSON.stringify({ spatialReference: { wkid: 4326 }, x: -117.196, y: 34.056 }),
        geometryType: 'esriGeometryPoint',
        spatialRel: 'esriSpatialRelIntersects',
        returnGeometry: 'false',
      })
    })

    it('uses layer 13 below zoom 10, and layer 0 above zoom 23', async () => {
      const { fetch, urls } = routingFetch(route)
      const timeline = esriWayback({ fetch })
      const [release] = await timeline.releases()
      await timeline.captureAt(release!, REDLANDS, 4)
      await timeline.captureAt(release!, REDLANDS, 25)
      expect(urls.slice(1).map(url => url.split('?')[0])).toEqual([
        `${METADATA}/13/query`,
        `${METADATA}/0/query`,
      ])
    })

    it('gives undefined when no feature is at the point', async () => {
      const { fetch } = routingFetch(route)
      const timeline = esriWayback({ fetch })
      const [release] = await timeline.releases()
      expect(await timeline.captureAt(release!, OCEAN, 16)).toBeUndefined()
    })

    it('gives a ProviderError for an error body with HTTP 200', async () => {
      const { fetch } = routingFetch(url =>
        url.includes('/query?') ? { error: { code: 400, message: 'Invalid query' } } : route(url),
      )
      const timeline = esriWayback({ fetch })
      const [release] = await timeline.releases()
      const error = await timeline.captureAt(release!, REDLANDS, 16).catch((e: unknown) => e)
      expect(error).toBeInstanceOf(ProviderError)
      expect((error as ProviderError).status).toBe(400)
    })

    it('gives a MeridianError for a release that is not in the config file', async () => {
      const { fetch } = routingFetch(route)
      const timeline = esriWayback({ fetch })
      const [release] = await timeline.releases()
      await expect(
        timeline.captureAt({ ...release!, id: '1' }, REDLANDS, 16),
      ).rejects.toBeInstanceOf(MeridianError)
    })
  })
})
