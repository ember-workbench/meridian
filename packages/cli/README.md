# @meridian-ts/cli

Copy the source of [Meridian](https://ember-workbench.dev/meridian/) into your Ember app, and
update it: the `add` command of shadcn/ui, for Ember.

```bash
npx @meridian-ts/cli add marker
```

This command writes the source of `<Marker>` into `app/meridian/`, with the files that it
imports. Then it installs the npm packages that the copy imports, for example
`@meridian-ts/core` and `maplibre-gl`. You own the copy. Change it as necessary.

The command of the package is `meridian`. Use `npx @meridian-ts/cli`, or install the package as
a dev dependency and run `pnpm exec meridian`. Do not use `npx meridian`: that is a different npm
package.

## What you can copy

`npx @meridian-ts/cli list` shows the names.

- **The map components** of `@meridian-ts/ember`: `meridian-map`, `source`, `layer`, `marker`,
  `popup`, `cluster`, `control`, and the UI components `place-autocomplete`,
  `geocoder-control`, `directions` and `directions-steps`. `add meridian-map` also copies the
  components that the map yields.
- **The extras**: `draw`, `deck`, `deck-layer`, `hex-cluster`, `wayback`, `wayback-timeline`,
  `wayback-swipe` and `wayback-changes`.
- **The themes**: `theme` (`theme.css` of `@meridian-ts/ember`) and `wayback-theme`. The
  components have no styles. Import the copy of `theme.css` in your app for the default look.
- **The provider adapters**: `aws`, `esri`, `google`, `here`, `mapbox`, `maptiler`,
  `nominatim`, `pelias`, `photon`, `stadia` and `valhalla`. Each adapter is one folder, for
  example `app/meridian/google/`.

Import a copy by its path, for example
`import Marker from 'my-app/meridian/components/marker.gts'`. Give a copy of a component that the
map yields the context of the map: `<Marker @ctx={{map.context}} />`. To own the full map, copy
`meridian-map`: then the map yields your copies.

`@meridian-ts/core` is not in the list. The copies import it from npm, so a copy of an adapter
and the adapters from npm use the same types and errors. The copies of the extras import
`@meridian-ts/ember` from npm, and the copy of `stadia` imports `@meridian-ts/pelias` and
`@meridian-ts/valhalla` from npm. To use your copy, change that import to your copy.

The copies are TypeScript (`.gts` and `.ts`). Your app needs TypeScript and
`@babel/plugin-transform-typescript`. A copy of `source`, `cluster` or `directions` imports
types from `geojson`: if TypeScript does not find them, install `@types/geojson`.

## Commands

```bash
meridian add [parts...] [options]
meridian list
```

| Option          | Short | What it does                                                                       |
| --------------- | ----- | ---------------------------------------------------------------------------------- |
| `--yes`         | `-y`  | Do not ask. Files that you changed stay as they are.                               |
| `--overwrite`   | `-o`  | Overwrite the files that exist                                                     |
| `--cwd <cwd>`   | `-c`  | The folder of your app (default: the current folder)                               |
| `--all`         | `-a`  | Add all the parts                                                                  |
| `--path <path>` | `-p`  | The folder of the copies (default: the path in `meridian.json`, or `app/meridian`) |
| `--silent`      | `-s`  | Show no output                                                                     |
| `--dry-run`     |       | Show the changes, and write nothing                                                |
| `--diff [path]` |       | Show the diffs: the first five changed files, or the named file. Writes nothing    |
| `--view [path]` |       | Show the files of this version: the first five, or the named file. Writes nothing  |

The first `add` writes `meridian.json`: the path of the copies, and a hash of each file that it
wrote. Later commands read it. Commit it with the copies.

`meridian --version` shows the version. `--help` shows the usage.

## Update the copies

Run `add` again with the version that you want. A copy that you did not change gets the new
version. The CLI never overwrites a copy that you changed without a question:

```bash
npx @meridian-ts/cli@latest add marker --dry-run              # the files that change
npx @meridian-ts/cli@latest add marker --diff marker.gts      # the change to one file
npx @meridian-ts/cli@latest add marker --overwrite            # use the new version
```

The guide page [Copy the source](https://ember-workbench.dev/meridian/guide/#/start/copy) has
the details.
