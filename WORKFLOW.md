# WORKFLOW — how the team works together

Two loops run side by side: the **knowledge loop** (chat → SoT) and the **build loop**
(SoT → shipped feature). The PM sits at the gate of both.

---

## Loop A — Knowledge (keeps the SoT true, automatically)

```
team talks in Discord
   → bot saves every message to raw/                       (CAPTURE, automatic)
   → hourly digest runs `claude -p`, edits decisions/specs/glossary on a branch
   → opens a PR, pings PM in #sot-review                    (PROPOSE, automatic)
   → PM opens the PR on phone/desktop, reads the diff
       • correct → Merge   → SoT updated for everyone + every agent
       • wrong   → Close / comment → nothing changes        (APPROVE, human)
```

What the PM is actually approving: small, plain-language diffs ("deadline moved to X",
"AC4 added to Lesson"), each citing the chat messages that caused it. Keep digests
frequent and small so reviewing stays a 2-minute habit, not a chore.

**Contracts are never in a digest PR.** If chat implies an API/DB/design change, the
digest only *flags* it; a human opens a separate `contracts/` PR (see CONTRIBUTING.md).

---

## Loop B — Build (ships features in parallel into ONE build)

One feature = one team = one folder here (`features/<name>/`) = one branch in the app repo.

```
1. PM writes/approves  features/<name>/spec.md   ← what + acceptance criteria (AC)
2. Dev opens the APP repo, branch  feat/<name>-...
3. Dev tells Claude Code: "load features/<name>/CLAUDE.md from the SoT and implement"
      → Claude reads spec + contracts (API/DB/design) + glossary
      → writes code behind feature flag `feature.<name>`
      → writes tests mapped 1:1 to AC1..N, runs them   (SELF-TEST)
4. Open a PR in the app repo
5. CI re-runs the AC tests + global regression suite    (THE GATE)
      → green → merge → it's in the one build, shipping dark behind its flag
6. Flip the flag on in a release when the feature is ready
```

### Why teams don't collide
- Every feature depends on `contracts/`, **never on another feature**.
- Need something another feature owns? You don't reach into their code — you request a
  **contract change** (a `contracts/` PR the PM approves). The contract is the only
  shared surface.
- Half-done work ships dark behind its flag, so `main` is always buildable.

### The migration reality (English Tutor)
Code is split today (`english-tutor-app` + `-onboarding` + `-home` + 2 backends).
Target = one monorepo, features as flag-gated modules (see `decisions/0001`). Path:
build the SoT first → consolidate Xcode projects under one workspace → add flags →
modularize feature-by-feature as you touch each one. Don't let the split block starting.

---

## Starting a new feature (checklist)
1. `cp -r features/_TEMPLATE features/<name>` and fill `spec.md` (PM) — open a PR, merge.
2. Edit `<name>/CLAUDE.md` to point at the exact contracts/endpoints it uses.
3. If it needs a new API field / table / token → open a `contracts/` PR first.
4. In the app repo, branch `feat/<name>-...` and build against `CLAUDE.md`.

## Starting the system for a NEW app
1. Copy this whole repo, empty out `contracts/ features/ decisions/ glossary.md raw/`.
2. Keep `tooling/ templates/ .github/ WORKFLOW.md CONTRIBUTING.md`.
3. Set `.env`, deploy the bot (`tooling/deploy/`), edit `CODEOWNERS` to your PM handle.

## Who does what
| Role | Owns | Daily action |
|------|------|--------------|
| PM | SoT merge gate, `contracts/`, specs | review digest PRs, approve contract PRs, write specs |
| Feature dev (+Claude) | one feature's code | build against `CLAUDE.md`, self-test, PR to app repo |
| Digest agent | chat→SoT proposals | runs on a timer; you only see its PRs |
