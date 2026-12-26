import { describe, expect, it } from 'vitest'
import { photon } from '../src/index'

function adapter(features: unknown[]) {
  return photon({
    fetch: async () =>
      new Response(JSON.stringify({ features }), {
        status: 200,
        headers: { 'content-type': 'application/json' },
      }),
  })
}

const feature = (properties: Record<string, unknown>) => ({
  geometry: { coordinates: [-123.1, 49.2] },
  properties,
})

describe('photon place mapping', () => {
  it('names a place with no name from its street, then its city, then its country', async () => {
    const places = await adapter([
      feature({ housenumber: '12', street: 'Main St', city: 'Vancouver', country: 'Canada' }),
      feature({ city: 'Vancouver', country: 'Canada' }),
      feature({ country: 'Canada' }),
      feature({}),
    ]).geocoding!.forward!('x')
    expect(places.map(p => p.name)).toEqual(['12 Main St', 'Vancouver', 'Canada', ''])
    expect(places[0]!.label).toBe('12 Main St, Vancouver, Canada')
    expect(places[0]!.address).toMatchObject({ houseNumber: '12', street: 'Main St' })
    expect(places[3]!.label).toBe('')
  })

  it('builds the id from the OSM type and id, or from the coordinates', async () => {
    const places = await adapter([
      feature({ osm_type: 'N', osm_id: 7 }),
      feature({ osm_id: 8 }),
      feature({ osm_type: 'R' }),
      feature({}),
    ]).geocoding!.forward!('x')
    expect(places.map(p => p.id)).toEqual(['N7', '8', 'R-123.1,49.2', '-123.1,49.2'])
  })

  it('sets the bbox and the categories only when the data has them', async () => {
    const [plain, full] = await adapter([
      feature({}),
      feature({ extent: [1, 4, 3, 2], osm_key: 'shop', osm_value: 'bakery' }),
    ]).geocoding!.forward!('x')
    expect(plain).not.toHaveProperty('bbox')
    expect(plain).not.toHaveProperty('categories')
    expect(full!.bbox).toEqual([1, 2, 3, 4])
    expect(full!.categories).toEqual(['shop:bakery'])
  })

  it('upper-cases the country code and filters by country', async () => {
    const provider = adapter([
      feature({ name: 'A', countrycode: 'ca' }),
      feature({ name: 'B', countrycode: 'us' }),
      feature({ name: 'C' }),
    ])
    const all = await provider.geocoding!.forward!('x')
    expect(all.map(p => p.address?.countryCode)).toEqual(['CA', 'US', undefined])
    const some = await provider.geocoding!.forward!('x', { countries: ['ca'] })
    expect(some.map(p => p.name)).toEqual(['A'])
  })
})
