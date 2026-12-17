import { MeridianError } from './errors'

/** A coordinate in the form that each Meridian result uses. */
export interface LatLng {
  lat: number
  lng: number
}

/** `[lng, lat]`, the order of GeoJSON and MapLibre. */
export type LngLatTuple = [lng: number, lat: number]

/**
 * Each coordinate form that a Meridian argument accepts. The types are structural, so a value
 * object from another library (for example a Millwork value) is a valid argument.
 */
export type LngLatLike =
  | readonly [lng: number, lat: number]
  | { readonly lat: number; readonly lng: number }
  | { readonly lat: number; readonly lon: number }
  | { readonly latitude: number; readonly longitude: number }

/** `[west, south, east, north]`, the order of GeoJSON. */
export type BBox = [west: number, south: number, east: number, north: number]

const isNumber = (value: unknown): value is number =>
  typeof value === 'number' && Number.isFinite(value)

/** The raw longitude and latitude of a value, of any type. */
function rawCoords(value: unknown): [lng: unknown, lat: unknown] {
  if (Array.isArray(value)) return [value[0], value[1]]
  if (value && typeof value === 'object') {
    const v = value as Record<string, unknown>
    return [v.lng ?? v.lon ?? v.longitude, v.lat ?? v.latitude]
  }
  return [undefined, undefined]
}

/** Changes each coordinate form into `[lng, lat]`. Throws `MeridianError` for all other values. */
export function toLngLat(value: LngLatLike): LngLatTuple {
  const [lng, lat] = rawCoords(value)
  if (!isNumber(lng) || !isNumber(lat)) {
    throw new MeridianError(`not a coordinate: ${JSON.stringify(value)}`)
  }
  if (lat < -90 || lat > 90) throw new MeridianError(`latitude out of range: ${lat}`)
  return [lng, lat]
}

/** Changes each coordinate form into `{ lat, lng }`. */
export function toLatLng(value: LngLatLike): LatLng {
  const [lng, lat] = toLngLat(value)
  return { lat, lng }
}

/** The bounds that contain all the given coordinates. */
export function toBBox(...points: LngLatLike[]): BBox {
  const tuples = points.map(toLngLat)
  const lngs = tuples.map(t => t[0])
  const lats = tuples.map(t => t[1])
  return [Math.min(...lngs), Math.min(...lats), Math.max(...lngs), Math.max(...lats)]
}
