import type { Map as MapLibreMap } from 'maplibre-gl'
import { describe, expect, it } from 'vitest'
import { cameraMatches, readViewState, toCamera } from '../src/view-state.ts'

function fakeMap(
  camera: {
    lng?: number
    lat?: number
    zoom?: number
    bearing?: number
    pitch?: number
    padding?: Partial<Record<'top' | 'bottom' | 'left' | 'right', number>>
  } = {},
) {
  const { lng = 1, lat = 2, zoom = 3, bearing = 4, pitch = 5, padding = {} } = camera
  return {
    getCenter: () => ({ lng, lat }),
    getZoom: () => zoom,
    getBearing: () => bearing,
    getPitch: () => pitch,
    getPadding: () => padding,
  } as unknown as MapLibreMap
}

describe('toCamera', () => {
  it('gives an empty camera for no view', () => {
    expect(toCamera(undefined)).toEqual({})
    expect(toCamera({})).toEqual({})
  })

  it('reads the centre from each name', () => {
    expect(toCamera({ lng: 1, lat: 2 })).toEqual({ center: [1, 2] })
    expect(toCamera({ longitude: 1, latitude: 2 })).toEqual({ center: [1, 2] })
    expect(toCamera({ lon: 1, lat: 2 })).toEqual({ center: [1, 2] })
    expect(toCamera({ center: { lat: 2, lng: 1 } })).toEqual({ center: [1, 2] })
  })

  it('prefers center over lng and lat', () => {
    expect(toCamera({ center: [5, 6], lng: 1, lat: 2 })).toEqual({ center: [5, 6] })
  })

  it('gives no centre when one coordinate is absent', () => {
    expect(toCamera({ lng: 1 })).toEqual({})
    expect(toCamera({ lat: 2 })).toEqual({})
  })

  it('keeps a zero value', () => {
    expect(toCamera({ zoom: 0, bearing: 0, pitch: 0, lng: 0, lat: 0 })).toEqual({
      center: [0, 0],
      zoom: 0,
      bearing: 0,
      pitch: 0,
    })
  })

  it('copies the padding', () => {
    const padding = { top: 1, bottom: 2, left: 3, right: 4 }
    expect(toCamera({ padding })).toEqual({ padding })
  })
})

describe('readViewState', () => {
  it('reads the camera of the map', () => {
    expect(readViewState(fakeMap({ padding: { top: 1 } }))).toEqual({
      lng: 1,
      lat: 2,
      zoom: 3,
      bearing: 4,
      pitch: 5,
      padding: { top: 1 },
    })
  })
})

describe('cameraMatches', () => {
  const map = fakeMap({ padding: { top: 1 } })

  it('matches when the view has no value', () => {
    expect(cameraMatches(map, undefined)).toBe(true)
    expect(cameraMatches(map, {})).toBe(true)
  })

  it('matches when each value is the same', () => {
    const view = { lng: 1, lat: 2, zoom: 3, bearing: 4, pitch: 5, padding: { top: 1 } }
    expect(cameraMatches(map, view)).toBe(true)
  })

  it('matches a value that differs by less than 1e-9', () => {
    expect(cameraMatches(map, { zoom: 3 + 1e-10 })).toBe(true)
  })

  it('matches an angle that is one full turn away', () => {
    // MapLibre gives a bearing of 270 back as -90, and a longitude of 190 as -170.
    const turned = fakeMap({ lng: -170, bearing: -90 })
    expect(cameraMatches(turned, { lng: 190, lat: 2, bearing: 270 })).toBe(true)
    expect(cameraMatches(turned, { lng: -530, lat: 2, bearing: -450 })).toBe(true)
    expect(cameraMatches(turned, { bearing: 90 })).toBe(false)
    expect(cameraMatches(turned, { lng: 10, lat: 2 })).toBe(false)
  })

  it.each([
    ['longitude', { lng: 1.5, lat: 2 }],
    ['latitude', { lng: 1, lat: 2.5 }],
    ['zoom', { zoom: 4 }],
    ['bearing', { bearing: 9 }],
    ['pitch', { pitch: 9 }],
    ['padding', { padding: { top: 2 } }],
  ])('does not match a different %s', (_name, view) => {
    expect(cameraMatches(map, view)).toBe(false)
  })

  it('reads a padding side that is absent as 0', () => {
    expect(cameraMatches(map, { padding: { top: 1, left: 0 } })).toBe(true)
    expect(cameraMatches(map, { padding: { top: 1, left: 1 } })).toBe(false)
  })
})
