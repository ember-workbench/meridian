import { module, test } from 'qunit'

/**
 * The page of a provider adapter or of an extra gives two ways in: `pnpm add`, and
 * `npx @meridian-ts/cli add`, the CLI that copies the source in (start/copy.gts). These tests
 * hold the pages to the manifest of the CLI (packages/cli/registry, written by `pnpm build`):
 * each of these pages has a copy command for a part of a package that it installs, and each copy
 * command of the guide names parts that the CLI has.
 */
const pages = import.meta.glob<string>('../../app/pages/*/*.gts', {
  query: '?raw',
  import: 'default',
  eager: true,
})

interface Manifest {
  items: Record<string, { package: string }>
}
const manifests = Object.values(
  import.meta.glob<Manifest>('../../../packages/cli/registry/manifest.json', {
    import: 'default',
    eager: true,
  }),
)

/** The sections with a page for each adapter and each extra. */
const ITEM_PAGES = /\/pages\/(?:providers|extras)\//

/** The packages of Meridian that the `pnpm add` commands of a page install. */
const installs = (source: string): string[] =>
  (source.match(/pnpm add [^\n`]*/g) ?? []).flatMap(command =>
    command.split(/\s+/).filter(arg => arg.startsWith('@meridian-ts/')),
  )

/** The part names of each copy command. Flags, file names and comments are not names. */
const copyCommands = (source: string): string[][] =>
  [...source.matchAll(/npx @meridian-ts\/cli(?:@\S+)? add ([^\n`]*)/g)].map(match =>
    match[1]!
      .replace(/#.*/, '')
      .split(/\s+/)
      .filter(arg => /^[a-z][a-z-]*$/.test(arg)),
  )

module('Unit | copy commands', function () {
  test('the manifest of the CLI is built', function (assert) {
    assert.strictEqual(manifests.length, 1, 'run `pnpm build` to write packages/cli/registry')
  })

  test('each adapter page and extra page has the copy command of its package', function (assert) {
    const items = manifests[0]?.items ?? {}
    const packages = new Set(Object.values(items).map(item => item.package))
    let checked = 0
    for (const [path, source] of Object.entries(pages)) {
      if (!ITEM_PAGES.test(path)) continue
      const installed = installs(source).filter(name => packages.has(name))
      if (installed.length === 0) continue
      checked++
      const copied = copyCommands(source)
        .flat()
        .map(name => items[name]?.package)
      assert.true(
        copied.some(name => name !== undefined && installed.includes(name)),
        `${path} installs ${installed.join(', ')} and has no copy command for it`,
      )
    }
    // The eleven adapters, and Draw, deck.gl, the hexagons and Wayback.
    assert.true(checked >= 15, `checked ${checked} pages`)
  })

  test('each copy command names parts that the CLI has', function (assert) {
    const items = manifests[0]?.items ?? {}
    let commands = 0
    for (const [path, source] of Object.entries(pages)) {
      for (const names of copyCommands(source)) {
        commands++
        for (const name of names) assert.true(name in items, `${path}: ${name}`)
      }
    }
    assert.true(commands > 0, `found ${commands} copy commands`)
  })
})
