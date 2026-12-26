import { ComponentHarness, Harness, role } from '@harnessed-ts/core'
import type { EnvConfig, Selector } from '@harnessed-ts/core'
import { withName } from './named'

/**
 * A `<map.Marker>`: a `button` named "Map marker" (the MapLibre default). With more than one
 * marker, use `nth(i)`, `all()` or `map()`.
 */
@Harness({ host: role('button', { name: 'Map marker' }) })
export class MarkerHarness extends ComponentHarness {
  /** The markers with another name, for a map with a `locale`. */
  static named(env: EnvConfig, name: string | RegExp, parentScope: readonly Selector[] = []) {
    return withName(MarkerHarness, 'button', env, name, parentScope)
  }

  /** Clicks the marker. `@onClick` of the marker runs; the map gets no click. */
  async click(): Promise<void> {
    await this.self.click()
  }

  /** The text of the block content of the marker. */
  async text(): Promise<string> {
    return (await this.self.text()).trim()
  }

  /** The center of the marker on the screen, in pixels. It changes when the marker moves. */
  async position(): Promise<{ x: number; y: number }> {
    const box = await this.self.boundingBox()
    return { x: box.x + box.width / 2, y: box.y + box.height / 2 }
  }
}
