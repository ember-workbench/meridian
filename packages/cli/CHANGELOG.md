# @meridian-ts/cli

## 1.5.0

### Minor Changes

- bda67be: New package `@meridian-ts/cli`: the `meridian` command copies the source of Meridian into your Ember app, as the `add` command of shadcn/ui does: `npx @meridian-ts/cli add marker`. It copies the map components, the extras (draw, deck.gl, Wayback), the two themes and the provider adapters. `list` shows the parts. `add` again updates a copy that you did not change, and `--dry-run`, `--diff` and `--view` show the changes first.

### Patch Changes

- 32af2d8: `add` finds the package manager of a monorepo: it looks for the lockfile, or for `packageManager`
  in `package.json`, from the folder of your app up to the root of your Git repo. Before, it ran
  `npm install` in an app of a pnpm, yarn or bun monorepo.

  It also stops when the folder of `--cwd` does not exist, and when `--path` is empty and the record
  has another path. It names the JSON file that is not valid, and it accepts a folder such as `..foo`.
