import { ComponentHarness, Harness, testId } from '@harnessed-ts/core'
import type { EnvConfig, Selector } from '@harnessed-ts/core'

/**
 * An element that a test template adds next to the component under test: a line that shows a
 * yielded value, or a button that calls a yielded action. Find it by its `data-testid`, or by
 * another selector.
 */
@Harness({ host: testId('probe') })
export class Probe extends ComponentHarness {
  static at(env: EnvConfig, selector: string | Selector, parentScope: readonly Selector[] = []) {
    const probe = new Probe(env, parentScope)
    probe._scope = [...parentScope, typeof selector === 'string' ? testId(selector) : selector]
    return probe
  }

  async text(): Promise<string> {
    return (await this.self.text()).trim()
  }

  async click(): Promise<void> {
    await this.self.click()
  }
}
