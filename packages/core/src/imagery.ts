import type { LngLatLike } from './coords'
import type { CallOptions } from './types'

/** One dated release of a raster imagery archive, for example one Esri Wayback release. */
export interface ImageryRelease {
  /** The id of the release at the provider. */
  id: string
  /** The release date, `YYYY-MM-DD`. */
  date: string
  /** The name that the provider gives the release. */
  title: string
  /** The raster tile URL template, with `{z}`, `{x}` and `{y}`. */
  tiles: string
  tileSize: number
  maxzoom: number
  attribution: string
}

/** The capture details of the imagery at one point of one release. A provider fills what it has. */
export interface ImageryCapture {
  /** The date of the capture, `YYYY-MM-DD`. It is usually before the release date. */
  date?: string
  /** The company or the sensor that made the imagery. */
  provider?: string
  /** The name of the source data set. */
  source?: string
  /** Metres for each pixel. */
  resolution?: number
  /** The horizontal accuracy, in metres. */
  accuracy?: number
}

/**
 * A dated imagery archive. `@meridian-ts/wayback` shows its releases on the map. An adapter has
 * `changesAt` and `captureAt` only when its provider can give them.
 */
export interface ImageryTimeline {
  readonly name: string
  /** All releases, the newest first. */
  releases(options?: CallOptions): Promise<ImageryRelease[]>
  /**
   * The releases in which the imagery at the point changed, at this zoom, the newest first. The
   * oldest release with imagery there is the last item.
   */
  changesAt?(at: LngLatLike, zoom: number, options?: CallOptions): Promise<ImageryRelease[]>
  /** The capture details of the imagery of a release at the point, or `undefined`. */
  captureAt?(
    release: ImageryRelease,
    at: LngLatLike,
    zoom: number,
    options?: CallOptions,
  ): Promise<ImageryCapture | undefined>
}
