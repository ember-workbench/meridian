import { createRequire } from 'node:module'
import { dirname } from 'node:path'
import { fileURLToPath } from 'node:url'
import { babelCompatSupport, templateCompatSupport } from '@embroider/compat/babel'

const require = createRequire(import.meta.url)

export default {
  plugins: [
    // Harness files (`*.harness.ts`) use standard decorators; the app uses legacy ones. This
    // plugin compiles the harness files first, and leaves every other file to the plugins below.
    // Only the file name counts: the tests in `tests/harnesses/` use legacy decorators.
    [require.resolve('@harnessed-ts/core/babel'), { include: [/\.harness\.ts$/] }],
    [
      '@babel/plugin-transform-typescript',
      {
        allExtensions: true,
        onlyRemoveTypeImports: true,
        allowDeclareFields: true,
      },
    ],
    [
      'babel-plugin-ember-template-compilation',
      {
        enableLegacyModules: [
          'ember-cli-htmlbars',
          'ember-cli-htmlbars-inline-precompile',
          'htmlbars-inline-precompile',
        ],
        transforms: [...templateCompatSupport()],
      },
    ],
    [
      'module:decorator-transforms',
      {
        runtime: {
          import: fileURLToPath(import.meta.resolve('decorator-transforms/runtime-esm')),
        },
      },
    ],
    [
      '@babel/plugin-transform-runtime',
      {
        absoluteRuntime: dirname(fileURLToPath(import.meta.url)),
        useESModules: true,
        regenerator: false,
      },
    ],
    ...babelCompatSupport(),
  ],

  generatorOpts: {
    compact: false,
  },
}
