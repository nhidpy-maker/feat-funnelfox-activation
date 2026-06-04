# Lesson feature — agent context

You are working ONLY on the **Lesson** feature. This file is the context you load
before writing code. It is generated from the SoT — treat it as authoritative.

## Read first (the contracts you must obey — never invent these)
- API: `../../contracts/api/openapi.yaml` (use `/session`, `/quiz/{lessonId}/score`)
- DB: `../../contracts/db/schema.sql` (`sessions`, `scores`, `unlocks`)
- Design: `../../contracts/design/tokens.json`
- Vocabulary: `../../glossary.md`
- What to build + how you're graded: `./spec.md` (the acceptance criteria ARE the gate)

## Rules
1. **Stay in your lane.** Touch only Lesson code + this feature's flag `feature.lesson`.
   Anything in `path/` or `auth/` is another team's — if you need a change there,
   it goes through a `contracts/` PR, not a direct edit.
2. **Depend on contracts, not other features.** If a contract is missing something
   you need, STOP and flag it for a contract PR; do not work around it.
3. **Self-test against the acceptance criteria.** Write tests that map 1:1 to AC1–AC5
   in spec.md. The build won't take your branch until they pass + the global suite stays green.
4. **No hardcoded design values.** Pull from `tokens.json`.
5. Build behind the `feature.lesson` flag so a half-done Lesson ships dark.

## Workflow for this feature
- Branch: `feat/lesson-<short-desc>` off the app repo's main.
- Implement → write/run the AC tests → open a PR → CI runs the gate → merge to the build.
