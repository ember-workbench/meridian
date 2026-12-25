import { LinkTo } from '@ember/routing'
import { array } from '@ember/helper'
import Code from 'docs-app/components/code'

const ADD = `npx @meridian-ts/cli add place-autocomplete`

// The output of the command in an app with a pnpm lockfile.
const OUTPUT = `Created app/meridian/components/place-autocomplete.gts
Created app/meridian/query.ts

Installing @ember/test-waiters@^4.1.2 @meridian-ts/core@^1.4.0 with pnpm…`

const LIST = `npx @meridian-ts/cli list
npx @meridian-ts/cli add marker popup google
npx @meridian-ts/cli add --all`

const USE = `import { MeridianMap } from '@meridian-ts/ember'
import { defineMeridian } from '@meridian-ts/core'
import { hash } from '@ember/helper'
import Marker from 'my-app/meridian/components/marker.gts'
import PlaceAutocomplete from 'my-app/meridian/components/place-autocomplete.gts'
import { google } from 'my-app/meridian/google/index.ts'

const meridian = defineMeridian({ geocoding: google({ apiKey: 'YOUR_KEY' }) })

<template>
  <PlaceAutocomplete aria-label="Find a store" @provider={{meridian.geocoding}} @onSelect={{this.select}} />

  <MeridianMap @mapStyle={{STYLE}} as |map|>
    {{! A copy of a yielded component gets the context of the map. }}
    <Marker @ctx={{map.context}} @lngLat={{hash lng=-123.12 lat=49.28}} />
  </MeridianMap>
</template>`

const THEME = `npx @meridian-ts/cli add theme

// app/app.ts
import './meridian/theme.css'`

const TEST = `import { render } from '@ember/test-helpers'
import { ember } from '@harnessed-ts/ember'
import { PlaceAutocompleteHarness } from '@meridian-ts/test-support'
import PlaceAutocomplete from 'my-app/meridian/components/place-autocomplete.gts'

test('it finds a store', async function () {
  await render(
    <template>
      <PlaceAutocomplete aria-label="Find a store" @provider={{geocoding}} @onSelect={{select}} />
    </template>,
  )
  const search = PlaceAutocompleteHarness.named(ember(), 'Find a store')
  await search.type('Main St')
  await search.options().should.deep.equal(['Main Street store'])
})`

const RECORD = `{
  "path": "app/meridian",
  "files": {
    "components/place-autocomplete.gts": "9730…",
    "query.ts": "6030…"
  }
}`

const UPDATE = `npx @meridian-ts/cli@latest add place-autocomplete --dry-run
npx @meridian-ts/cli@latest add place-autocomplete --diff place-autocomplete.gts
npx @meridian-ts/cli@latest add place-autocomplete --overwrite`

const PARTS = [
  {
    group: 'The map components',
    names: 'meridian-map, source, layer, marker, popup, cluster, control',
    from: '@meridian-ts/ember',
  },
  {
    group: 'The UI components',
    names: 'place-autocomplete, geocoder-control, directions, directions-steps',
    from: '@meridian-ts/ember',
  },
  { group: 'The themes', names: 'theme, wayback-theme', from: 'the two theme.css files' },
  { group: 'Draw', names: 'draw', from: '@meridian-ts/draw' },
  { group: 'deck.gl', names: 'deck, deck-layer, hex-cluster', from: '@meridian-ts/deck' },
  {
    group: 'Wayback',
    names: 'wayback, wayback-timeline, wayback-swipe, wayback-changes',
    from: '@meridian-ts/wayback',
  },
  {
    group: 'The provider adapters',
    names: 'aws, esri, google, here, mapbox, maptiler, nominatim, pelias, photon, stadia, valhalla',
    from: 'one package for each provider',
  },
]

const OPTIONS = [
  ['--path <path>', 'The folder of the copies. The default is app/meridian.'],
  ['--cwd <cwd>', 'The folder of your app. The default is the current folder.'],
  ['--all', 'Copy all the parts.'],
  ['--yes', 'Do not ask. Files that you changed stay as they are.'],
  ['--overwrite', 'Overwrite the files that exist.'],
  ['--dry-run', 'Show the changes, and write nothing.'],
  ['--diff [file]', 'Show the diffs: the first five changed files, or the named file.'],
  ['--view [file]', 'Show the files of this version: the first five, or the named file.'],
  ['--silent', 'Show no output.'],
].map(([option, use]) => ({ option, use }))

const AddPart = <template>
  <h2>Add a part</h2>
  <Code @code={{ADD}} @lang="bash" />
  <Code @code={{OUTPUT}} @lang="bash" />
  <p>
    The command copies the part and each file that it imports. It also copies each part that it
    uses:
    <code>add geocoder-control</code>
    also copies
    <code>control</code>,
    <code>marker</code>
    and
    <code>place-autocomplete</code>. The copies keep the folder layout of the package, thus their
    relative imports work with no change. Then the command installs the npm packages that the copies
    import and that your app does not have. It uses the package manager of your lockfile.
  </p>
  <Code @code={{LIST}} @lang="bash" />
  <p>
    The command of the package is
    <code>meridian</code>. Use
    <code>npx @meridian-ts/cli</code>, or install the package as a dev dependency and run
    <code>pnpm exec meridian</code>. Do not use
    <code>npx meridian</code>: that is a different npm package.
  </p>
</template>

const UseCopy = <template>
  <h2>Use a copy</h2>
  <p>
    Import a copy from your app by its path. The map gives each component that it yields the context
    of the map. Give a copy of one of these components
    <code>map.context</code>
    as
    <code>@ctx</code>. To own the full map, copy
    <code>meridian-map</code>: then the map yields your copies.
  </p>
  <Code @code={{USE}} @lang="glimmer-ts" />
</template>

const FromNpm = <template>
  <h2>What still comes from npm</h2>
  <ul>
    <li>
      <strong>The map engine and the types.</strong>
      <code>maplibre-gl</code>
      and
      <code>@meridian-ts/core</code>.
    </li>
    <li>
      <strong>The map, for the extras.</strong>
      A copy of
      <code>draw</code>,
      <code>deck</code>
      or a Wayback part imports
      <code>@meridian-ts/ember</code>
      from npm. A copy of
      <code>stadia</code>
      imports
      <code>@meridian-ts/pelias</code>
      and
      <code>@meridian-ts/valhalla</code>
      from npm. To use your copies, change these imports.
    </li>
    <li>
      <strong>No styles.</strong>
      The components have no styles. For the default look, copy
      <code>theme.css</code>
      and import the copy, or import
      <code>@meridian-ts/ember/theme.css</code>. See
      <LinkTo @route="page" @models={{array "ui" "theme"}}>Theme</LinkTo>.
    </li>
    <li>
      <strong>The tests.</strong>
      The harnesses of
      <code>@meridian-ts/test-support</code>
      find a component by its role and its name. A copy that keeps the markup works with the same
      harness. See
      <LinkTo @route="page" @models={{array "start" "testing"}}>Testing</LinkTo>.
    </li>
  </ul>
  <Code @code={{THEME}} @lang="typescript" />
  <Code @code={{TEST}} @lang="glimmer-ts" />
</template>

const Requirements = <template>
  <h2>TypeScript</h2>
  <p>
    The copies are TypeScript (<code>.gts</code>
    and
    <code>.ts</code>). Your app needs TypeScript and
    <code>@babel/plugin-transform-typescript</code>. The CLI tells you when your
    <code>package.json</code>
    does not have
    <code>typescript</code>. A copy of
    <code>source</code>,
    <code>cluster</code>
    or
    <code>directions</code>
    imports types from
    <code>geojson</code>. If TypeScript does not find them, install
    <code>@types/geojson</code>
    as a dev dependency.
  </p>
</template>

const RecordFile = <template>
  <h2>meridian.json</h2>
  <p>
    The first
    <code>add</code>
    writes
    <code>meridian.json</code>
    in your app: the folder of the copies, and a hash of each file that the command wrote. With the
    hashes, a later
    <code>add</code>
    finds the copies that you changed. Commit the file with the copies.
  </p>
  <Code @code={{RECORD}} @lang="json" />
</template>

const UpdateCopy = <template>
  <h2>Update a copy</h2>
  <p>
    Your copies do not change when Meridian changes. To update a copy, run
    <code>add</code>
    again with the new version. The command updates each copy that you did not change. It does not
    overwrite a copy that you changed: it asks, or it keeps your file and tells you.
  </p>
  <Code @code={{UPDATE}} @lang="bash" />
  <p>
    <code>--dry-run</code>
    shows the files that change.
    <code>--diff</code>
    shows the change to one file.
    <code>--overwrite</code>
    takes the new version.
  </p>
</template>

<template>
  <p>
    Most apps install Meridian from npm, and get each fix with an update. To change the markup or
    the behavior of a component, or the requests of an adapter, copy its source into your app, as
    the
    <code>add</code>
    command of shadcn/ui does. The CLI
    <code>@meridian-ts/cli</code>
    writes the source into your app. You own the copy, and you can change it.
  </p>

  <AddPart />

  <h2>The parts</h2>
  <ul>
    {{#each PARTS as |part|}}
      <li><strong>{{part.group}}</strong>
        ({{part.from}}):
        <code>{{part.names}}</code></li>
    {{/each}}
  </ul>
  <p>
    <code>@meridian-ts/core</code>
    is not a part. The copies import it from npm. Thus a copy of an adapter and the adapters from
    npm use the same types and the same errors.
  </p>

  <UseCopy />

  <FromNpm />

  <Requirements />

  <RecordFile />

  <UpdateCopy />

  <h2>Options</h2>
  <dl>
    {{#each OPTIONS as |row|}}
      <dt><code>{{row.option}}</code></dt>
      <dd>{{row.use}}</dd>
    {{/each}}
  </dl>
</template>
