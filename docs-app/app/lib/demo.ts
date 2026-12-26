import type { Map as MapLibreMap, StyleSpecification } from 'maplibre-gl'
import config from 'docs-app/config/environment'

/** `true` in the test suite. No test calls the network. */
export const OFFLINE = config.environment === 'test'

const EMPTY: StyleSpecification = { version: 8, sources: {}, layers: [] }

/** OpenFreeMap styles: free, and no key. */
export const STYLES = {
  liberty: 'https://tiles.openfreemap.org/styles/liberty',
  bright: 'https://tiles.openfreemap.org/styles/bright',
  positron: 'https://tiles.openfreemap.org/styles/positron',
  dark: 'https://tiles.openfreemap.org/styles/dark',
}

/**
 * The style of an example. In the test suite it is an empty style, so the example renders
 * with no request.
 */
export function demoStyle(style: string | StyleSpecification = STYLES.dark) {
  return OFFLINE ? EMPTY : style
}

/** Gives `offline` in the test suite, and `live` in the browser. */
export function unlessOffline<T>(live: T, offline: T): T {
  return OFFLINE ? offline : live
}

/**
 * A `fetch` that answers from recorded responses, for the examples of providers that need a
 * key. The first route whose `match` is in the URL gives the response.
 */
export function recordedFetch(routes: { match: string; body: unknown }[]): typeof fetch {
  return (async (input: string | URL | Request, init?: RequestInit) => {
    init?.signal?.throwIfAborted()
    const url = String(input)
    const route = routes.find(candidate => url.includes(candidate.match))
    return new Response(JSON.stringify(route?.body ?? {}), { status: route ? 200 : 404 })
  }) as typeof fetch
}

/** The default style of the examples: OpenFreeMap Dark, as the guide is dark, or the empty style in the test suite. */
export const MAP_STYLE = demoStyle()

/** The map that loaded last. The test suite fires map events on it, for example a click. */
export const loaded: { map?: MapLibreMap } = {}

/** An `@onLoad` handler that records the map in `loaded`. */
export const recordMap = (map: MapLibreMap) => (loaded.map = map)
