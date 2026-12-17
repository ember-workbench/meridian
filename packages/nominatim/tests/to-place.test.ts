import { describe, expect, it } from 'vitest'
import { nominatim } from '../src/index'

async function place(result: unknown) {
  const provider = nominatim({
    fetch: async () => new Response(JSON.stringify([result]), { status: 200 }),
  })
  const places = await provider.geocoding!.forward!('x')
  return places[0]!
}

const base = { place_id: 7, lat: '1.5', lon: '2.5', display_name: 'First, Second' }

describe('toPlace through forward', () => {
  it('uses the place id and the first label part when the result has no OSM type or name', async () => {
    const p = await place(base)
    expect(p.id).toBe('7')
    expect(p.name).toBe('First')
    expect(p.location).toEqual({ lat: 1.5, lng: 2.5 })
    expect(p.bbox).toBeUndefined()
    expect(p.categories).toBeUndefined()
    expect(p.address).toEqual({
      houseNumber: undefined,
      street: undefined,
      district: undefined,
      city: undefined,
      county: undefined,
      region: undefined,
      regionCode: undefined,
      postcode: undefined,
      country: undefined,
      countryCode: undefined,
    })
  })

  it('uses the OSM type and id, the name, the bounding box and the category', async () => {
    const p = await place({
      ...base,
      osm_type: 'node',
      osm_id: 42,
      name: 'Named',
      boundingbox: ['10', '20', '30', '40'],
      category: 'shop',
      type: 'bakery',
    })
    expect(p.id).toBe('N42')
    expect(p.name).toBe('Named')
    expect(p.bbox).toEqual([30, 10, 40, 20])
    expect(p.categories).toEqual(['shop:bakery'])
  })

  it('takes the district and the city from the first address key that is present', async () => {
    const p = await place({
      ...base,
      address: {
        house_number: '1',
        road: 'Main',
        neighbourhood: 'Hood',
        village: 'Vil',
        county: 'Cty',
        state: 'St',
        'ISO3166-2-lvl4': 'XX-ST',
        postcode: 'P1',
        country: 'Land',
        country_code: 'xx',
      },
    })
    expect(p.address).toEqual({
      houseNumber: '1',
      street: 'Main',
      district: 'Hood',
      city: 'Vil',
      county: 'Cty',
      region: 'St',
      regionCode: 'XX-ST',
      postcode: 'P1',
      country: 'Land',
      countryCode: 'XX',
    })
    const q = await place({
      ...base,
      address: { suburb: 'Sub', neighbourhood: 'Hood', city: 'C', town: 'T', municipality: 'M' },
    })
    expect(q.address).toMatchObject({ district: 'Sub', city: 'C' })
    const r = await place({ ...base, address: { town: 'T', municipality: 'M' } })
    expect(r.address).toMatchObject({ city: 'T' })
    const s = await place({ ...base, address: { municipality: 'M' } })
    expect(s.address).toMatchObject({ city: 'M' })
  })
})
