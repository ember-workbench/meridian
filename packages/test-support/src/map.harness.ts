import { ComponentHarness, Harness, role } from '@harnessed-ts/core'
import type { EnvConfig, Query, Selector } from '@harnessed-ts/core'
import { withName } from './named'
import { MarkerHarness } from './marker.harness'
import { PopupHarness } from './popup.harness'
import {
  FullscreenControlHarness,
  GeolocateControlHarness,
  GlobeControlHarness,
  LogoControlHarness,
  NavigationControlHarness,
  TerrainControlHarness,
} from './controls.harness'
import { GeocoderControlHarness } from './place-autocomplete.harness'

/**
 * A `<MeridianMap>`: its canvas is a `region` named "Map". The markers, popups and controls are
 * next to the canvas, so this harness gives them in its own parent scope: to tell two maps
 * apart, give a `parentScope` that holds one map (for example a `testId` on `<MeridianMap>`).
 *
 * Sources, layers and the camera are pixels in the canvas. `layerType` and `zoom` read them
 * through the map instance (`@onLoad`). They work only when the test and the map are in the
 * same process: in an Ember test or a Jig story, not in a Playwright test.
 */
/** The part of a MapLibre map instance that `MapHarness` reads. */
export interface MapInstance {
  getLayer(id: string): { type: string } | undefined
  getZoom(): number
}

/** A corner of the map: the `@position` of a control. */
export type Corner = 'top-left' | 'top-right' | 'bottom-left' | 'bottom-right'

@Harness({ host: role('region', { name: 'Map' }) })
export class MapHarness extends ComponentHarness {
  /** The map with another canvas name, for a map with a `locale`. */
  static named(env: EnvConfig, name: string | RegExp, parentScope: readonly Selector[] = []) {
    return withName(MapHarness, 'region', env, name, parentScope)
  }

  /** `true` when the map canvas is on the screen. */
  async isShown(): Promise<boolean> {
    return (await this.self.count()) > 0
  }

  /** The type of the layer `id`, for example `'circle'`, or `null` when the map has no such layer. */
  async layerType(map: MapInstance, id: string): Promise<string | null> {
    return map.getLayer(id)?.type ?? null
  }

  /** The zoom of the map camera. */
  async zoom(map: MapInstance): Promise<number> {
    return map.getZoom()
  }

  /**
   * The corner of the map that a control is in, from its place on the screen. It takes a
   * control harness, or any harness of an element in a control.
   */
  async corner(control: { readonly self: Query }): Promise<Corner> {
    const map = await this.self.boundingBox()
    const box = await control.self.boundingBox()
    const top = box.y + box.height / 2 < map.y + map.height / 2
    const left = box.x + box.width / 2 < map.x + map.width / 2
    return `${top ? 'top' : 'bottom'}-${left ? 'left' : 'right'}`
  }

  #beside<T>(Harness: new (env: EnvConfig, parentScope?: readonly Selector[]) => T): T {
    return new Harness(this._env, this._parentScope)
  }

  markers(): MarkerHarness {
    return this.#beside(MarkerHarness)
  }

  popups(): PopupHarness {
    return this.#beside(PopupHarness)
  }

  navigation(): NavigationControlHarness {
    return this.#beside(NavigationControlHarness)
  }

  geolocate(): GeolocateControlHarness {
    return this.#beside(GeolocateControlHarness)
  }

  fullscreen(): FullscreenControlHarness {
    return this.#beside(FullscreenControlHarness)
  }

  globe(): GlobeControlHarness {
    return this.#beside(GlobeControlHarness)
  }

  terrain(): TerrainControlHarness {
    return this.#beside(TerrainControlHarness)
  }

  logo(): LogoControlHarness {
    return this.#beside(LogoControlHarness)
  }

  geocoder(): GeocoderControlHarness {
    return this.#beside(GeocoderControlHarness)
  }
}
