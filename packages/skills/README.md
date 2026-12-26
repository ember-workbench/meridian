# @meridian-ts/skills

Installs the Meridian skill for coding agents.

```bash
npm i -D @meridian-ts/skills && npx meridian-skills
```

It writes this file into `.claude/`:

| File                       | What it is                                                                                                                           |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| `skills/meridian/SKILL.md` | How to use Meridian: `<MeridianMap>`, `defineMeridian` and the providers, the UI components, harness tests, and the Workbench rules. |

Run the command again after an upgrade to get the new text. `--dry-run` lists what it writes.

Guide: **https://ember-workbench.dev/meridian/guide/** · MIT
