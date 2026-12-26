import { module, test } from 'qunit'
import { render, settled } from '@ember/test-helpers'
import { tracked } from '@glimmer/tracking'
import { destroy } from '@ember/destroyable'
import { ember } from '@harnessed-ts/ember'
import { query } from '@meridian-ts/ember'
import { setupRenderingTest } from 'test-app/tests/helpers'
import { Probe } from 'test-app/tests/helpers/probe.harness'

module('Integration | query', function (hooks) {
  setupRenderingTest(hooks)

  test('it runs for the arguments, and runs again when they change', async function (assert) {
    class State {
      @tracked text = 'a'
      signals: AbortSignal[] = []
      result = query(this, {
        args: () => [this.text] as const,
        run: async ([text], signal) => {
          this.signals.push(signal)
          return text.toUpperCase()
        },
      })
    }
    const state = new State()
    await render(
      <template>
        <p data-testid="value">{{state.result.value}}</p>
        <p data-testid="loading">{{if state.result.isLoading "loading" "idle"}}</p>
      </template>,
    )
    await Probe.at(ember(), 'value').text().should.equal('A')
    await Probe.at(ember(), 'loading').text().should.equal('idle')
    state.text = 'b'
    await settled()
    await Probe.at(ember(), 'value').text().should.equal('B')
    assert.strictEqual(state.signals.length, 2)
    destroy(state)
  })

  test('it aborts the request in flight, and drops its answer', async function (assert) {
    const release: Record<string, (value: string) => void> = {}
    class State {
      @tracked text = 'slow'
      signals: AbortSignal[] = []
      result = query(this, {
        args: () => [this.text] as const,
        run: ([text], signal) => {
          this.signals.push(signal)
          return new Promise<string>(resolve => (release[text] = resolve))
        },
      })
    }
    const state = new State()
    void render(
      <template>
        <p data-testid="value">{{state.result.value}}</p>
      </template>,
    )
    await new Promise(resolve => setTimeout(resolve, 20))
    state.text = 'fast'
    await new Promise(resolve => setTimeout(resolve, 20))
    assert.true(state.signals[0]!.aborted, 'the first request got an abort')
    release.fast!('FAST')
    release.slow!('SLOW')
    await settled()
    await Probe.at(ember(), 'value').text().should.equal('FAST')
    destroy(state)
  })

  test('debounce makes one request for quick changes', async function (assert) {
    class State {
      @tracked text = 'a'
      runs: string[] = []
      result = query(this, {
        args: () => [this.text] as const,
        debounce: 30,
        run: async ([text]) => {
          this.runs.push(text)
          return text
        },
      })
    }
    const state = new State()
    void render(
      <template>
        <p data-testid="value">{{state.result.value}}</p>
      </template>,
    )
    await new Promise(resolve => setTimeout(resolve, 5))
    state.text = 'ab'
    await new Promise(resolve => setTimeout(resolve, 5))
    state.text = 'abc'
    await settled()
    assert.deepEqual(state.runs, ['abc'])
    await Probe.at(ember(), 'value').text().should.equal('abc')
    destroy(state)
  })

  test('it gives the error, and no arguments means no request', async function (assert) {
    class State {
      @tracked text: string | undefined = 'bad'
      runs = 0
      result = query(this, {
        args: () => (this.text ? ([this.text] as const) : undefined),
        run: async ([text]) => {
          this.runs++
          if (text === 'bad') throw new Error('no')
          return text
        },
      })
      get message() {
        return (this.result.error as Error | undefined)?.message
      }
    }
    const state = new State()
    await render(
      <template>
        <p data-testid="error">{{state.message}}</p>
        <p data-testid="value">{{state.result.value}}</p>
      </template>,
    )
    await Probe.at(ember(), 'error').text().should.equal('no')
    state.text = 'good'
    await settled()
    await Probe.at(ember(), 'error').text().should.equal('')
    await Probe.at(ember(), 'value').text().should.equal('good')
    state.text = undefined
    await settled()
    await Probe.at(ember(), 'value').text().should.equal('')
    assert.strictEqual(state.runs, 2)
    destroy(state)
  })
})
