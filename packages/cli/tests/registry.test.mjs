// The registry of this repo: copy.config.json gives each component of Meridian, the two
// themes and each provider adapter, and a copy of each one has every file that it imports.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { existsSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { buildRegistry } from '../lib/build-registry.mjs'
import { run } from '../lib/copy.mjs'

const pkg = join(dirname(fileURLToPath(import.meta.url)), '..')
const outDir = mkdtempSync(join(tmpdir(), 'meridian-registry-'))
const manifest = buildRegistry({ configFile: join(pkg, 'copy.config.json'), outDir })

const COMPONENTS = [
  'cluster',
  'control',
  'directions',
  'directions-steps',
  'geocoder-control',
  'layer',
  'marker',
  'meridian-map',
  'place-autocomplete',
  'popup',
  'source',
]
const EXTRAS = [
  'draw',
  'deck',
  'deck-layer',
  'hex-cluster',
  'wayback',
  'wayback-timeline',
  'wayback-swipe',
  'wayback-changes',
]
const THEMES = ['theme', 'wayback-theme']
const ADAPTERS = [
  'aws',
  'esri',
  'google',
  'here',
  'mapbox',
  'maptiler',
  'nominatim',
  'pelias',
  'photon',
  'stadia',
  'valhalla',
]

/** Runs the CLI in `cwd` with no terminal, and keeps what it would install. */
async function add(cwd, argv) {
  const installs = []
  const out = []
  const code = await run(argv, {
    cwd,
    registryDir: outDir,
    isTTY: false,
    stdout: text => out.push(text),
    stderr: text => out.push(text),
    install: (pm, specs) => installs.push({ pm, specs }),
  })
  return { code, installs, out: out.join('') }
}

function app() {
  const cwd = mkdtempSync(join(tmpdir(), 'meridian-app-'))
  writeFileSync(join(cwd, 'package.json'), JSON.stringify({ name: 'my-app' }))
  return cwd
}

test('the registry has the components, the extras, the themes and the adapters', () => {
  assert.deepEqual(
    Object.keys(manifest.items).sort(),
    [...COMPONENTS, ...EXTRAS, ...THEMES, ...ADAPTERS].sort(),
  )
  assert.equal(manifest.command, 'meridian')
  assert.equal(manifest.config, 'meridian.json')
  assert.equal(manifest.path, 'app/meridian')
  assert.equal(
    manifest.version,
    JSON.parse(readFileSync(join(pkg, 'package.json'), 'utf8')).version,
  )
})

test('core, test-support and the conformance suite are not in the registry', () => {
  const packages = new Set(Object.values(manifest.items).map(item => item.package))
  for (const name of ['@meridian-ts/core', '@meridian-ts/test-support', '@meridian-ts/conformance'])
    assert.ok(!packages.has(name), name)
})

test('each file of each item is in the registry', () => {
  for (const [name, item] of Object.entries(manifest.items)) {
    for (const file of item.files)
      assert.ok(existsSync(join(outDir, 'files', file)), `${name}: ${file}`)
    for (const other of item.registryDependencies)
      assert.ok(manifest.items[other], `${name}: ${other}`)
    for (const dependency of item.dependencies) {
      assert.ok(manifest.dependencies[dependency], `${name}: ${dependency}`)
    }
  }
})

test('an adapter is its package: one folder, and @meridian-ts/core from npm', () => {
  for (const name of ADAPTERS) {
    const item = manifest.items[name]
    assert.equal(item.package, `@meridian-ts/${name}`)
    assert.ok(item.files.includes(`${name}/index.ts`), name)
    assert.ok(
      item.files.every(file => file.startsWith(`${name}/`)),
      name,
    )
    assert.ok(item.dependencies.includes('@meridian-ts/core'), name)
  }
  assert.deepEqual(manifest.items.here.files.sort(), [
    'here/countries.ts',
    'here/flexpolyline.ts',
    'here/index.ts',
  ])
  assert.deepEqual(manifest.items.stadia.dependencies, [
    '@meridian-ts/core',
    '@meridian-ts/pelias',
    '@meridian-ts/valhalla',
  ])
  assert.equal(manifest.dependencies['@meridian-ts/core'], `^${manifest.version}`)
})

test('the map uses the other components, and the extras use @meridian-ts/ember from npm', () => {
  for (const name of ['source', 'layer', 'marker', 'popup', 'cluster', 'control'])
    assert.ok(manifest.items['meridian-map'].registryDependencies.includes(name), name)
  for (const name of ['draw', 'deck', 'wayback'])
    assert.ok(manifest.items[name].dependencies.includes('@meridian-ts/ember'), name)
  assert.deepEqual(manifest.items.theme.files, ['theme.css'])
  assert.deepEqual(manifest.items['wayback-theme'].files, ['wayback/theme.css'])
  // A type import of `geojson` is in @types/geojson, which maplibre-gl installs.
  assert.equal(manifest.dependencies.geojson, undefined)
})

test('add marker copies the marker and the files that it imports into app/meridian', async () => {
  const cwd = app()
  const { code, installs, out } = await add(cwd, ['add', 'marker'])
  assert.equal(code, 0, out)
  for (const file of ['components/marker.gts', 'context.ts']) {
    assert.equal(
      readFileSync(join(cwd, 'app/meridian', file), 'utf8'),
      readFileSync(join(outDir, 'files', file), 'utf8'),
      file,
    )
  }
  const record = JSON.parse(readFileSync(join(cwd, 'meridian.json'), 'utf8'))
  assert.equal(record.path, 'app/meridian')
  assert.equal(installs[0].pm, 'npm')
  for (const name of ['@meridian-ts/core', 'maplibre-gl'])
    assert.ok(
      installs[0].specs.some(spec => spec.startsWith(`${name}@`)),
      name,
    )
})

test('add google copies the adapter into app/meridian/google', async () => {
  const cwd = app()
  const { code, installs, out } = await add(cwd, ['add', 'google'])
  assert.equal(code, 0, out)
  assert.ok(existsSync(join(cwd, 'app/meridian/google/index.ts')))
  assert.deepEqual(installs[0].specs, [`@meridian-ts/core@^${manifest.version}`])
})
