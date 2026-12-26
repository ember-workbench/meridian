import { describe, expect, it } from 'vitest'
import { conformance, recordingFetch } from '@meridian-ts/conformance'
import type { Place } from '@meridian-ts/core'
import { pelias, toPlace, type PeliasFeature } from '../src/index'
import search from './fixtures/search.json'
import empty from './fixtures/empty.json'

const london = (place: Place) =>
  expect(place).toMatchObject({
    id: 'whosonfirst:locality:101750367',
    name: 'London',
    label: 'London, England, United Kingdom',
    location: { lat: 51.501581, lng: -0.125422 },
    bbox: [-0.4984345, 51.297207, 0.27894, 51.6843015],
    address: { city: 'London', region: 'City of Westminster', country: 'United Kingdom' },
  })

conformance({
  name: 'pelias',
  create: options => pelias({ apiKey: 'pelias-test-key', ...options }),
  key: 'pelias-test-key',
  supports: [
    'geocoding.forward',
    'geocoding.reverse',
    'geocoding.autocomplete',
    'places.search',
    'places.nearby',
    'places.details',
  ],
  cases: [
    {
      fn: 'geocoding.forward',
      args: [
        'london',
        {
          limit: 1,
          language: 'en',
          proximity: [-0.12, 51.5],
          bbox: [-1, 51, 1, 52],
          countries: ['GB', 'IE'],
        },
      ],
      response: search,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.origin + url.pathname).toBe('https://api.geocode.earth/v1/search')
        expect(Object.fromEntries(url.searchParams)).toEqual({
          text: 'london',
          size: '1',
          lang: 'en',
          'focus.point.lat': '51.5',
          'focus.point.lon': '-0.12',
          'boundary.rect.min_lon': '-1',
          'boundary.rect.min_lat': '51',
          'boundary.rect.max_lon': '1',
          'boundary.rect.max_lat': '52',
          'boundary.country': 'GB,IE',
          api_key: 'pelias-test-key',
        })
      },
      result: (places: Place[]) => london(places[0]!),
    },
    {
      fn: 'geocoding.autocomplete',
      args: ['lond', { limit: 2 }],
      response: search,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/v1/autocomplete')
        expect(url.searchParams.get('text')).toBe('lond')
        expect(url.searchParams.get('size')).toBe('2')
      },
      result: (places: Place[]) => london(places[0]!),
    },
    {
      fn: 'geocoding.reverse',
      args: [
        { lat: 51.5081124, lng: -0.0759493 },
        { limit: 1, language: 'de' },
      ],
      response: search,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/v1/reverse')
        expect(url.searchParams.get('point.lat')).toBe('51.5081124')
        expect(url.searchParams.get('point.lon')).toBe('-0.0759493')
        expect(url.searchParams.get('size')).toBe('1')
        expect(url.searchParams.get('lang')).toBe('de')
        expect(url.searchParams.has('layers')).toBe(false)
      },
      result: (places: Place[]) => london(places[0]!),
    },
    {
      fn: 'places.search',
      args: ['YMCA', { limit: 1, proximity: { lat: -33.85668, lng: 151.215281 } }],
      response: search,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/v1/search')
        expect(url.searchParams.get('text')).toBe('YMCA')
        expect(url.searchParams.get('layers')).toBe('venue')
        expect(url.searchParams.get('focus.point.lat')).toBe('-33.85668')
      },
      result: (places: Place[]) => london(places[0]!),
    },
    {
      fn: 'places.nearby',
      args: [[2.294471, 48.858268], { radius: 2500, limit: 3, language: 'fr' }],
      response: search,
      empty,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/v1/reverse')
        expect(Object.fromEntries(url.searchParams)).toEqual({
          'point.lat': '48.858268',
          'point.lon': '2.294471',
          'boundary.circle.radius': '2.5',
          layers: 'venue',
          size: '3',
          lang: 'fr',
          api_key: 'pelias-test-key',
        })
      },
      result: (places: Place[]) => london(places[0]!),
    },
    {
      fn: 'places.details',
      args: ['whosonfirst:locality:101750367', { language: 'en' }],
      response: search,
      request: request => {
        const url = new URL(request.url)
        expect(url.pathname).toBe('/v1/place')
        expect(url.searchParams.get('ids')).toBe('whosonfirst:locality:101750367')
        expect(url.searchParams.get('lang')).toBe('en')
      },
      result: (place: Place) => london(place),
    },
  ],
})

describe('pelias', () => {
  it('sends requests to the server of the `url` option', async () => {
    const { fetch, requests } = recordingFetch(search)
    await pelias({ url: 'https://pelias.example/', fetch }).geocoding!.forward!('london')
    expect(requests[0]!.url).toBe('https://pelias.example/v1/search?text=london')
  })

  it('rejects when the server has no place with the id', async () => {
    const { fetch } = recordingFetch(empty)
    await expect(pelias({ fetch }).places!.details!('whosonfirst:locality:0')).rejects.toThrow(
      /whosonfirst:locality:0/,
    )
  })

  describe('toPlace', () => {
    const feature = (properties: Partial<PeliasFeature['properties']>, bbox?: number[]) =>
      toPlace({
        geometry: { coordinates: [-0.1, 51.5] },
        properties: { gid: 'a:b:1', ...properties },
        ...(bbox && { bbox }),
      })

    it('uses the name for a missing label, and the label for a missing name', () => {
      expect(feature({ name: 'London' })).toMatchObject({ name: 'London', label: 'London' })
      expect(feature({ label: 'London, UK' })).toMatchObject({
        name: 'London, UK',
        label: 'London, UK',
      })
      expect(feature({ name: 'London', label: 'London, UK' })).toMatchObject({
        name: 'London',
        label: 'London, UK',
      })
      expect(feature({})).toMatchObject({ name: '', label: '' })
    })

    it('uses the borough only when there is no neighbourhood', () => {
      expect(feature({ borough: 'Camden' }).address?.district).toBe('Camden')
      expect(feature({ borough: 'Camden', neighbourhood: 'Soho' }).address?.district).toBe('Soho')
    })

    it('has a bbox and a distance only when the feature has them', () => {
      expect(feature({})).not.toHaveProperty('bbox')
      expect(feature({}, [1, 2])).not.toHaveProperty('bbox')
      expect(feature({})).not.toHaveProperty('distance')
      expect(feature({ distance: 0 }, [1, 2, 3, 4])).toMatchObject({
        bbox: [1, 2, 3, 4],
        distance: 0,
      })
    })
  })

  // The documentation has no example with `distance`. It says that `/v1/reverse` gives the
  // distance from the query point in kilometers, and that Stadia Maps gives `country_code`.
  it('changes the reverse distance from kilometers into metres', () => {
    const feature = search.features[0]!
    const place = toPlace({
      ...feature,
      properties: { ...feature.properties, distance: 0.522, country_code: 'gb' },
    })
    expect(place.distance).toBe(522)
    expect(place.address?.countryCode).toBe('GB')
  })
})
