import js from '@eslint/js'
import tseslint from 'typescript-eslint'
import ember from 'eslint-plugin-ember/recommended'
import emberTemplates from 'eslint-plugin-ember/configs/template-lint-migration'
import prettier from 'eslint-config-prettier'
import globals from 'globals'

const emberFiles = [
  'packages/draw/**',
  'packages/deck/**',
  'packages/wayback/**',
  'packages/ember/**',
  'test-app/**',
  'docs-app/**',
]

export default tseslint.config(
  {
    ignores: [
      '**/dist/**',
      '**/dist-jig/**',
      '**/declarations/**',
      '**/*.d.ts',
      'docs/**',
      'examples/**',
      'test-app/config/**',
      'docs-app/config/**',
      'docs-app/tmp/**',
      'test-app/tmp/**',
      '**/*.cjs',
      // The copy of the Workbench footer kit and its written component. Do not change them.
      'scripts/workbench-footer/**',
      'scripts/release-kit/**',
      'docs-app/app/components/workbench-footer.gts',
      'docs-app/app/components/workbench-header.gts',
      // The registry of the CLI: copies of the package sources, written by its build.
      'packages/cli/registry/**',
    ],
  },
  js.configs.recommended,
  ...tseslint.configs.recommended,
  {
    languageOptions: {
      parserOptions: { projectService: true, tsconfigRootDir: import.meta.dirname },
    },
    rules: {
      '@typescript-eslint/consistent-type-imports': 'error',
      '@typescript-eslint/no-unused-vars': [
        'error',
        { argsIgnorePattern: '^_', varsIgnorePattern: '^_' },
      ],
    },
  },
  {
    // Tests and build tooling are not in the publishable projects, so they use the tools project.
    files: [
      '*.config.ts',
      'eslint.config.js',
      'packages/*/tsup.config.ts',
      'packages/*/tests/**/*.ts',
      'packages/conformance/src/**/*.ts',
    ],
    languageOptions: {
      parserOptions: {
        projectService: false,
        project: './tsconfig.tools.json',
        tsconfigRootDir: import.meta.dirname,
      },
    },
  },
  // The Ember packages: `.gts` needs the Ember parser. These rules do not use type information.
  ...[ember.configs.base, ember.configs.gts].map(config => ({ ...config, files: emberFiles })),
  // The rules of ember-template-lint, as rules of eslint-plugin-ember.
  ...emberTemplates.map(config => ({
    ...config,
    files: emberFiles.map(glob => `${glob}/*.gts`),
  })),
  {
    // An example of the guide has its styles in the same file, so the reader sees one file. A test
    // and a story give the map a box of a fixed size.
    files: ['docs-app/**/*.gts', 'test-app/**/*.gts'],
    rules: { 'ember/template-no-inline-styles': 'off' },
  },
  {
    // The guide writes about templates: an example has the name of an argument as its title
    // (`@viewState`), and the text has a helper as code (`\{{#each}}`).
    files: ['docs-app/app/pages/**/*.gts'],
    rules: {
      'ember/template-no-potential-path-strings': 'off',
      'ember/template-no-unbalanced-curlies': 'off',
    },
  },
  {
    // The mouse shows the numbers of a pie. The drawing is hidden from a screen reader.
    files: ['docs-app/app/pages/examples/examples/custom-overlay.gts'],
    rules: { 'ember/template-no-invalid-interactive': ['error', { ignoredTags: ['g'] }] },
  },
  {
    // `@id` is the name of a source and of a layer of the map, not the id of an element. MapLibre
    // keeps the two apart.
    files: ['packages/wayback/src/release-layer.gts'],
    rules: { 'ember/template-no-duplicate-id': 'off' },
  },
  {
    // A drag starts when the pointer goes down. In the place list, the press keeps the focus in the
    // input.
    files: [
      'packages/ember/src/components/place-autocomplete.gts',
      'packages/wayback/src/{swipe,timeline-views}.gts',
    ],
    rules: { 'ember/template-no-pointer-down-event-binding': 'off' },
  },
  {
    files: emberFiles.map(glob => `${glob}/*.{ts,gts}`),
    languageOptions: {
      parser: ember.parser,
      parserOptions: { projectService: false, project: null },
      globals: globals.browser,
    },
  },
  {
    // The scripts and the CLI are plain Node modules. No TypeScript project has them.
    files: ['scripts/**/*.mjs', 'packages/cli/**/*.mjs'],
    languageOptions: {
      parserOptions: { projectService: false, project: null },
      globals: globals.node,
    },
  },
  {
    files: emberFiles.map(glob => `${glob}/*.mjs`),
    languageOptions: {
      parserOptions: { projectService: false, project: null },
      globals: globals.node,
    },
  },
  prettier,
)
