import { MeridianError, ProviderError } from './errors'
import type { AdapterOptions, CallOptions } from './types'

export type QueryValue = string | number | boolean | undefined | null
export type Query = Record<string, QueryValue>

export interface HttpConfig {
  /** The provider name, for errors. */
  provider: string
  /** The provider's API root, with no slash at the end. */
  defaultBaseUrl: string
  /** How the provider gets the key: a query parameter or a header. */
  key?: { value: string | undefined } & (
    { param: string; header?: never } | { header: string; param?: never; prefix?: string }
  )
  options?: AdapterOptions
}

export interface Http {
  get<T = unknown>(path: string, query?: Query, call?: CallOptions): Promise<T>
  post<T = unknown>(path: string, body: unknown, query?: Query, call?: CallOptions): Promise<T>
  /** The URL that `get` requests. For functions that give a URL and make no request. */
  url(path: string, query?: Query): string
}

/** The query parameters that have a value. */
function queryParams(query: Query): URLSearchParams {
  const params = new URLSearchParams()
  for (const [name, value] of Object.entries(query)) {
    if (value !== undefined && value !== null && value !== '') params.set(name, String(value))
  }
  return params
}

/** Reads a response text as JSON. An empty text is `null`; another text is kept as it is. */
function parseBody(text: string): { body: unknown; json: boolean } {
  try {
    return { body: text === '' ? null : JSON.parse(text), json: true }
  } catch {
    // Not JSON: keep the text.
    return { body: text, json: false }
  }
}

/** The error to throw when `fetch` fails: the abort error as it is, else a safe message. */
function fetchFailure(
  provider: string,
  target: string,
  init: RequestInit,
  error: unknown,
): unknown {
  if (init.signal?.aborted || (error instanceof Error && error.name === 'AbortError')) {
    return error
  }
  // The message of a fetch error can contain the full URL, and thus the key and the text
  // of the user. Give the URL without its query, and do not keep the cause.
  const kind = error instanceof Error ? error.name : 'Error'
  return new MeridianError(`${provider}: the request to ${target.split('?')[0]} failed (${kind})`)
}

/**
 * The HTTP client that each adapter uses. It adds the key, and it changes an HTTP error into a
 * `ProviderError`. When the consumer gives `baseUrl`, the request goes there with no key: the
 * proxy adds the key on the server.
 */
export function createHttp(config: HttpConfig): Http {
  const { provider, key, options = {} } = config
  const proxied = options.baseUrl !== undefined
  const base = (options.baseUrl ?? config.defaultBaseUrl).replace(/\/+$/, '')
  const useKey = !proxied && key?.value !== undefined && key.value !== ''

  const url = (path: string, query: Query = {}) => {
    const params = queryParams(query)
    if (useKey && key?.param) params.set(key.param, key.value!)
    const search = params.toString()
    return `${base}${path}${search ? `?${search}` : ''}`
  }

  const send = async <T>(target: string, init: RequestInit): Promise<T> => {
    const headers = new Headers(init.headers)
    if (useKey && key?.header) headers.set(key.header, `${key.prefix ?? ''}${key.value}`)
    const fetch = options.fetch ?? globalThis.fetch
    let response: Response
    try {
      response = await fetch(target, { ...init, headers })
    } catch (error) {
      throw fetchFailure(provider, target, init, error)
    }
    const { body, json } = parseBody(await response.text())
    if (!response.ok) throw new ProviderError(provider, response.status, body)
    // Each provider API gives JSON. Another body is usually the HTML page of a wrong proxy URL.
    if (!json) {
      throw new ProviderError(
        provider,
        response.status,
        body,
        `${provider} responded with a body that is not JSON`,
      )
    }
    return body as T
  }

  return {
    url,
    get: (path, query, call) => send(url(path, query), { method: 'GET', signal: call?.signal }),
    post: (path, body, query, call) =>
      send(url(path, query), {
        method: 'POST',
        signal: call?.signal,
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body),
      }),
  }
}

/**
 * Encodes a provider id for one segment of a URL path. It rejects an id that can change the
 * path of the request: an empty id, `.`, `..`, and an id with `/` or `\\`.
 */
export function pathSegment(id: string): string {
  if (id === '' || id === '.' || id === '..' || /[/\\]/.test(id)) {
    throw new MeridianError(`not a valid id: ${JSON.stringify(id)}`)
  }
  return encodeURIComponent(id)
}

/**
 * Checks a style id that goes into a URL path, for example `streets-v4` or `owner/style`. It
 * rejects a value that can change the path of the request.
 */
export function stylePath(style: string): string {
  if (!/^[\w.-]+(\/[\w.-]+)?$/.test(style) || style.split('/').some(part => /^\.+$/.test(part))) {
    throw new MeridianError(`not a valid style: ${JSON.stringify(style)}`)
  }
  return style
}
