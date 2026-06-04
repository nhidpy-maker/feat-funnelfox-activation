# <NAME> feature — agent context

You are working ONLY on the **<NAME>** feature. Load this before writing code.

## Read first (contracts — obey, never invent)
- API: `../../contracts/api/openapi.yaml` → <endpoints>
- DB: `../../contracts/db/schema.sql` → <tables>
- Design: `../../contracts/design/tokens.json`
- Vocabulary: `../../glossary.md`
- What to build + grading: `./spec.md`

## Rules
1. Stay in your lane — touch only <NAME> code + flag `feature.<name>`.
2. Depend on contracts, not other features. Missing contract → flag a contract PR, don't work around.
3. Self-test against the acceptance criteria 1:1.
4. No hardcoded design values — use `tokens.json`.
5. Build behind `feature.<name>` so it can ship dark.

## Workflow
- Branch `feat/<name>-<desc>` → implement → AC tests → PR → CI gate → merge to build.
