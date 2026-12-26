import { describe, expect, it } from 'vitest'
import { createHttp, MeridianError, pathSegment, ProviderError } from '../src/index'

function fakeFetch(status: number, body: unknown) {
  const calls: { url: string; init?: RequestInit }[] = []
  const fetch = (async (url: string | URL | Request, init?: RequestInit) => {
    calls.push({ url: String(url), init })
    init?.signal?.throwIfAborted()
    return new Response(typeof body === 'string' ? body : JSON.stringify(body), { status })
  }) as typeof globalThis.fetch
  return { fetch, calls }
}

describe('createHttp', () => {
  it('adds the key as a query parameter and drops empty values', async () => {
    const { fetch, calls } = fakeFetch(200, { ok: true })
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://api.example.com/v1',
      key: { param: 'api_key', value: 'K' },
      options: { fetch },
    })
    expect(await http.get('/search', { q: 'a b', limit: 5, lang: undefined })).toEqual({ ok: true })
    expect(calls[0]!.url).toBe('https://api.example.com/v1/search?q=a+b&limit=5&api_key=K')
  })

  it('sends no key when the consumer gives a baseUrl', async () => {
    const { fetch, calls } = fakeFetch(200, {})
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://api.example.com/v1',
      key: { param: 'api_key', value: 'K' },
      options: { fetch, baseUrl: '/api/geo/' },
    })
    await http.get('/search', { q: 'a' })
    expect(calls[0]!.url).toBe('/api/geo/search?q=a')
  })

  it('sends the key as a header when the provider needs that', async () => {
    const { fetch, calls } = fakeFetch(200, {})
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://api.example.com',
      key: { header: 'X-Api-Key', value: 'K' },
      options: { fetch },
    })
    await http.post('/route', { a: 1 })
    const headers = new Headers(calls[0]!.init!.headers)
    expect(headers.get('X-Api-Key')).toBe('K')
    expect(headers.get('Content-Type')).toBe('application/json')
    expect(calls[0]!.init!.body).toBe('{"a":1}')
  })

  it('throws ProviderError with the status and the body', async () => {
    const { fetch } = fakeFetch(429, { message: 'slow down' })
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://x.test',
      options: { fetch },
    })
    const error = (await http.get('/a').catch((e: unknown) => e)) as ProviderError
    expect(error).toBeInstanceOf(ProviderError)
    expect(error.status).toBe(429)
    expect(error.provider).toBe('demo')
    expect(error.body).toEqual({ message: 'slow down' })
  })

  it('passes the abort signal to fetch', async () => {
    const { fetch } = fakeFetch(200, {})
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://x.test',
      options: { fetch },
    })
    const controller = new AbortController()
    controller.abort()
    await expect(http.get('/a', {}, { signal: controller.signal })).rejects.toThrow(/abort/i)
  })
})

describe('pathSegment', () => {
  it('encodes an id for one path segment', () => {
    expect(pathSegment('a b?c')).toBe('a%20b%3Fc')
  })

  it('rejects an id that can change the path', () => {
    for (const id of ['', '.', '..', 'a/b', 'a\\b', '../x']) {
      expect(() => pathSegment(id), id).toThrow(MeridianError)
    }
  })
})

describe('createHttp errors', () => {
  it('does not put the key in the message when fetch fails', async () => {
    const fetch = (async (url: string) => {
      throw new TypeError(`Failed to parse URL from ${url}`)
    }) as unknown as typeof globalThis.fetch
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://x.test',
      key: { param: 'key', value: 'SECRET' },
      options: { fetch },
    })
    const error = (await http.get('/a', { q: 'private text' }).catch((e: unknown) => e)) as Error
    expect(error).toBeInstanceOf(MeridianError)
    expect(error.message).toContain('https://x.test/a')
    expect(error.message).not.toContain('SECRET')
    expect(error.message).not.toContain('private')
    expect(String(error.cause ?? '')).not.toContain('SECRET')
  })
})

describe('createHttp with a body that is not JSON', () => {
  it('throws ProviderError for a 2xx response, for example the HTML page of a wrong proxy', async () => {
    const { fetch } = fakeFetch(200, '<!doctype html><title>App</title>')
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://x.test',
      options: { fetch },
    })
    const error = (await http.get('/a').catch((e: unknown) => e)) as ProviderError
    expect(error).toBeInstanceOf(ProviderError)
    expect(error.status).toBe(200)
    expect(error.message).toMatch(/not JSON/)
  })
})

describe('createHttp edge cases', () => {
  it('adds the prefix to a key in a header', async () => {
    const { fetch, calls } = fakeFetch(200, {})
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://x.test',
      key: { header: 'Authorization', value: 'K', prefix: 'Bearer ' },
      options: { fetch },
    })
    await http.get('/a')
    expect(new Headers(calls[0]!.init!.headers).get('Authorization')).toBe('Bearer K')
  })

  it('gives null for an empty body', async () => {
    const { fetch } = fakeFetch(200, '')
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://x.test',
      options: { fetch },
    })
    expect(await http.get('/a')).toBeNull()
  })

  it('keeps the text of a body that is not JSON in an HTTP error', async () => {
    const { fetch } = fakeFetch(502, 'bad gateway')
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://x.test',
      options: { fetch },
    })
    const error = (await http.get('/a').catch((e: unknown) => e)) as ProviderError
    expect(error.status).toBe(502)
    expect(error.body).toBe('bad gateway')
    expect(error.message).toBe('demo responded with HTTP 502')
  })

  it('throws an AbortError again, as it is', async () => {
    const abort = new DOMException('stop', 'AbortError')
    const fetch = (async () => {
      throw abort
    }) as unknown as typeof globalThis.fetch
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://x.test',
      options: { fetch },
    })
    expect(await http.get('/a').catch((e: unknown) => e)).toBe(abort)
  })

  it('names a thing that is not an Error in the message', async () => {
    const fetch = (async () => {
      throw 'boom'
    }) as unknown as typeof globalThis.fetch
    const http = createHttp({
      provider: 'demo',
      defaultBaseUrl: 'https://x.test',
      options: { fetch },
    })
    const error = (await http.get('/a', { q: 1 }).catch((e: unknown) => e)) as Error
    expect(error.message).toBe('demo: the request to https://x.test/a failed (Error)')
  })
})
