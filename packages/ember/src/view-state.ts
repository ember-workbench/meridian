import { toLngLat, type LngLatLike } from '@meridian-ts/core'
import type { Map as MapLibreMap, PaddingOptions } from 'maplibre-gl'

/** The camera of the map. `@onMove` and the other camera events give it. */
export interface ViewState {
  lng: number
  lat: number
  zoom: number
  bearing: number
  pitch: number
  padding?: PaddingOptions
}

/**
 * The camera that `@viewState` and `@initialViewState` accept. The centre is `lng` and `lat`,
 * `longitude` and `latitude`, or `center` in a `LngLatLike` form.
 */
export type ViewStateInput = Partial<ViewState> & {
  longitude?: number
  latitude?: number
  lon?: number
  center?: LngLatLike
}

export function readViewState(map: MapLibreMap): ViewState {
  const center = map.getCenter()
  return {
    lng: center.lng,
    lat: center.lat,
    zoom: map.getZoom(),
    bearing: map.getBearing(),
    pitch: map.getPitch(),
    padding: map.getPadding(),
  }
}

interface Camera {
  center?: [number, number]
  zoom?: number
  bearing?: number
  pitch?: number
  padding?: PaddingOptions
}

const CAMERA_KEYS = ['zoom', 'bearing', 'pitch', 'padding'] as const

function centerOf(view: ViewStateInput): [number, number] | undefined {
  if (view.center) return toLngLat(view.center)
  const lng = view.lng ?? view.longitude ?? view.lon
  const lat = view.lat ?? view.latitude
  return lng !== undefined && lat !== undefined ? [lng, lat] : undefined
}

/** Changes a view state argument into MapLibre camera options. Parts that are absent stay absent. */
export function toCamera(view: ViewStateInput | undefined): Camera {
  if (!view) return {}
  const camera: Camera = {}
  const center = centerOf(view)
  if (center) camera.center = center
  for (const key of CAMERA_KEYS) {
    if (view[key] !== undefined) Object.assign(camera, { [key]: view[key] })
  }
  return camera
}

const close = (a: number, b: number) => Math.abs(a - b) < 1e-9

/** `true` when `wanted` is absent or is close to `actual`. */
const agrees = (wanted: number | undefined, actual: number) =>
  wanted === undefined || close(wanted, actual)

/** As `agrees`, for degrees. MapLibre gives a bearing of 270 back as -90. */
function agreesAngle(wanted: number | undefined, actual: number): boolean {
  if (wanted === undefined) return true
  const difference = Math.abs(wanted - actual) % 360
  return close(difference, 0) || close(difference, 360)
}

/** `true` when the map camera has each value that `view` gives. */
export function cameraMatches(map: MapLibreMap, view: ViewStateInput | undefined): boolean {
  const camera = toCamera(view)
  const center = map.getCenter()
  return (
    agreesAngle(camera.center?.[0], center.lng) &&
    agrees(camera.center?.[1], center.lat) &&
    agrees(camera.zoom, map.getZoom()) &&
    agreesAngle(camera.bearing, map.getBearing()) &&
    agrees(camera.pitch, map.getPitch()) &&
    (camera.padding === undefined || samePadding(camera.padding, map.getPadding()))
  )
}

const SIDES = ['top', 'bottom', 'left', 'right'] as const

// MapLibre reads a side that is absent as 0.
function samePadding(a: Partial<PaddingOptions>, b: Partial<PaddingOptions>): boolean {
  return SIDES.every(side => (a[side] ?? 0) === (b[side] ?? 0))
}
