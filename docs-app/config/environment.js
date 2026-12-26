'use strict'

module.exports = function (environment) {
  const ENV = {
    modulePrefix: 'docs-app',
    environment,
    // `pnpm guide:build` builds the guide for ember-workbench.dev/meridian/guide/.
    rootURL: process.env.MERIDIAN_GUIDE ? '/meridian/guide/' : '/',
    // GitHub Pages has no fallback for deep links, so the guide uses hash URLs.
    locationType: 'hash',
    EmberENV: {
      EXTEND_PROTOTYPES: false,
      FEATURES: {},
    },

    APP: {},
  }

  if (environment === 'test') {
    ENV.locationType = 'none'
    ENV.APP.LOG_ACTIVE_GENERATION = false
    ENV.APP.LOG_VIEW_LOOKUPS = false
    ENV.APP.rootElement = '#ember-testing'
    ENV.APP.autoboot = false
  }

  return ENV
}
