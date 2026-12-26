# Meridian

The plan and the decisions: the PRD page `docs/prd/2026-12-02-meridian-plan/index.html` and the
ADR pages in `docs/adr/` (see "Plans and decisions"). Change a decision only with the
maintainer's agreement, and record the change in an ADR.

## Skillsaw

When working in this repository, use the Skillsaw skills that apply to your task.

## The gate

Run the gate; do not assume it. Use Node 24: prefix each command with
`volta run --node 24.11.1` (ESLint does not start on Node 22).

- `pnpm build`
- `pnpm typecheck`
- `pnpm lint`
- `pnpm format:check`
- `pnpm test` (Vitest: the plain TypeScript packages)
- `pnpm test:scripts`
- `pnpm test:ember` (the Ember packages, in `test-app`, in headless Chrome with WebGL)
- `pnpm test:stories` (each Jig story in `test-app/tests/stories/` as a test; needs Ember 6.12+)
- `pnpm test:guide` (each guide page and example, in `docs-app`)

## Rules

- Write the test first, and see it fail.
- No test calls the network. A map test uses the empty style from `test-app/tests/helpers`. An
  adapter test uses a fixture and the `fetch` option.
- A provider adapter calls the provider REST API with `fetch`. It does not use a provider SDK.
- An adapter passes the shared suite in `packages/conformance`.
- Coordinates in results are always `{ lat, lng }`. Arguments accept every `LngLatLike` form.
- A package ships whole: its tests, its guide page with a live example, a Jig story, and a
  changeset.
- A story uses `test-app/tests/stories/support/demo.ts` for its map style and provider data: live in
  the workshop, recorded in the test run.
- Write all prose in ASD-STE100 Simplified Technical English.

## Plans and decisions

The plan and the ADRs are skillsaw pages: one HTML file for each, and the HTML is the source.
`docs/index.html` is their knowledge base. The site has it at
https://ember-workbench.dev/meridian/docs/index.html. Do not write a new plan or ADR in Markdown.

- A new decision: `npx @skillsaw/cli adr new <slug> --title "<Decision>" --owner "<Deciders>" --prd docs/prd/2026-12-02-meridian-plan`.
- After you edit a page: `npx @skillsaw/cli adr build <file>` (or `prd build`), then
  `npx @skillsaw/cli tree build`. Do not edit `docs/adr/index.html`, `docs/prd/index.html`,
  `docs/index.html` or `docs/*/_assets/`: the CLI writes them.
- `docs/tree.json` places the pages in the knowledge base. Its `up` link goes to the Ember
  Workbench knowledge base.
- The pages that came from Markdown keep the text of the Markdown file. A section that the
  Markdown file did not have says "Not recorded in the original ADR" (or plan), so
  `adr check` and `prd check` report those sections.
- `pnpm site:docs` writes the knowledge base as one bundle into `docs/site/docs/`
  (`skillsaw publish tree`), and `pages.yml` publishes it with the site. An old page address
  opens the page in the viewer of the bundle.

## Provider APIs

Do not write a provider request or response from memory. Read the provider documentation, and
put its URL at the top of the adapter source file.
