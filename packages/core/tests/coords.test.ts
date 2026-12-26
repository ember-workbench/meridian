import { describe, expect, it } from 'vitest'
import { MeridianError, toBBox, toLatLng, toLngLat } from '../src/index'

describe('toLngLat', () => {
  it('accepts each coordinate form', () => {
    expect(toLngLat([-123.1, 49.28])).toEqual([-123.1, 49.28])
    expect(toLngLat({ lat: 49.28, lng: -123.1 })).toEqual([-123.1, 49.28])
    expect(toLngLat({ lat: 49.28, lon: -123.1 })).toEqual([-123.1, 49.28])
    expect(toLngLat({ latitude: 49.28, longitude: -123.1 })).toEqual([-123.1, 49.28])
  })

  it('accepts a frozen value object that has more fields', () => {
    const value = Object.freeze({ lat: 1, lng: 2, precision: 5, error: { lat: 0, lng: 0 } })
    expect(toLngLat(value)).toEqual([2, 1])
  })

  it('rejects a value that is not a coordinate', () => {
    expect(() => toLngLat({ lat: 'a', lng: 2 } as never)).toThrow(MeridianError)
    expect(() => toLngLat([1] as never)).toThrow(MeridianError)
    expect(() => toLngLat(null as never)).toThrow(MeridianError)
    expect(() => toLngLat(5 as never)).toThrow('not a coordinate: 5')
    expect(() => toLngLat({ lat: 1, lng: Infinity })).toThrow(MeridianError)
  })

  it('rejects a latitude that is out of range', () => {
    expect(() => toLngLat({ lat: 91, lng: 0 })).toThrow(/latitude/)
  })
})

describe('toLatLng', () => {
  it('gives { lat, lng }', () => {
    expect(toLatLng([-123.1, 49.28])).toEqual({ lat: 49.28, lng: -123.1 })
  })
})

describe('toBBox', () => {
  it('gives [west, south, east, north] from two corners', () => {
    expect(toBBox({ lat: 50, lng: -120 }, [-123, 49])).toEqual([-123, 49, -120, 50])
  })
})
