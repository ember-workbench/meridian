# @meridian-ts/cli

## 1.5.0

### Minor Changes

- bda67be: New package `@meridian-ts/cli`: the `meridian` command copies the source of Meridian into your Ember app, as the `add` command of shadcn/ui does: `npx @meridian-ts/cli add marker`. It copies the map components, the extras (draw, deck.gl, Wayback), the two themes and the provider adapters. `list` shows the parts. `add` again updates a copy that you did not change, and `--dry-run`, `--diff` and `--view` show the changes first.
