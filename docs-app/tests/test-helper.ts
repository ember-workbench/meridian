import Application from 'docs-app/app'
import config from 'docs-app/config/environment'
import * as QUnit from 'qunit'
import '@harnessed-ts/should/register'
import { setApplication } from '@ember/test-helpers'
import { setup } from 'qunit-dom'
import { configure } from '@harnessed-ts/core'
import { install } from '@harnessed-ts/qunit'
import { start as qunitStart, setupEmberOnerrorValidation } from 'ember-qunit'

// The harnessed matchers and the `should` assertions, once for all test files.
// `testId('x')` finds `data-test-x`, as the Scribe harnesses expect.
install(QUnit)
configure({ testIdAttribute: 'data-test-*' })

// shortcut: @harnessed-ts/should does not report to QUnit yet; remove when harnessed ships the QUnit reporter
QUnit.hooks.afterEach(function (assert) {
  if (QUnit.config.current.assertions.length === 0) assert.ok(true, 'its should assertions passed')
})

export function start() {
  setApplication(Application.create(config.APP))
  setup(QUnit.assert)
  setupEmberOnerrorValidation()
  qunitStart()
}
