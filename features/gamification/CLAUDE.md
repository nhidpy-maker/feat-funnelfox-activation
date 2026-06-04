# Gamification feature — agent context

You are working ONLY on the **Gamification** feature. Load this before writing code.
Discord channel for this feature: **#feat-gamification**. This file is generated from the
SoT — treat it as authoritative.

## Read first (contracts — obey, never invent)
- API: `../../contracts/api/openapi.yaml`
- DB: `../../contracts/db/schema.sql`
- Design: `../../contracts/design/tokens.json`
- Vocabulary: `../../glossary.md`
- What to build + grading: `./spec.md` (the acceptance criteria ARE the gate)

## Rules
1. **Stay in your lane.** Touch only Gamification code + flag `feature.gamification`.
2. **Depend on contracts, not other features.** Missing contract → flag a `contracts/` PR, don't work around.
3. **Self-test against the acceptance criteria 1:1.**
4. **No hardcoded design values** — pull from `tokens.json`.
5. Build behind `feature.gamification` so a half-done feature ships dark.

## Workflow
- Branch `feat/gamification-<desc>` → implement → AC tests → PR → CI gate → merge to the build.
