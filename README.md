# AI Product System — Source-of-Truth (SoT) repo

This repo is the **single source of truth** for one app. It is the thing humans read
*and* the thing Claude Code / agents load before writing code. Team chat flows in
automatically; nothing changes the SoT until **the PM approves a Pull Request**.

It doubles as a **reusable template**: the framework (`WORKFLOW.md`, `CONTRIBUTING.md`,
`templates/`, `tooling/`) is generic — copy the repo for any app. The filled-in
`contracts/`, `features/`, `decisions/`, `glossary.md` are the **English Tutor worked
example** so the team sees what "done" looks like. Every app detail (API, backend,
schema, design) is swappable; none of it is load-bearing for the system.

## The one rule
> **Store decisions and contracts, not discussions.** Raw chat lives in `raw/` for
> provenance only. Agents never read `raw/` to act.

## How it flows
```
 Discord chat ─bot→ raw/*.jsonl ─digest(claude -p)→ edits SoT on a branch
        → opens a PR → pings PM in #sot-review → PM merges → SoT updated
        → feature agents pull the new SoT and build
```

## Two repos, two jobs (don't confuse them)
| | **this repo** (SoT / "the brain") | **the app repo** (the product) |
|---|---|---|
| Holds | specs, contracts, decisions, glossary | real Swift/backend code, tests, the build |
| Answers | *what* to build, under *which* contract | *how* it's actually built |
| Gatekeeper | **you (PM)** | you / a tech lead |
| Agent | the **digest** agent (updates the brain) | the **feature** agent (writes code) |

The link between them: a feature dev opens the app repo and tells Claude Code to load
`features/<name>/CLAUDE.md` from this repo — that's the scoped context (spec + contracts)
it builds against.

## Map
```
contracts/        shared interfaces — PM-gated (CODEOWNERS). Features depend on THIS, never on each other.
features/<name>/  spec.md (PM-owned, = the CI gate) + CLAUDE.md (agent context)
decisions/        numbered, resolved decisions with "why" + source msg ids
glossary.md       shared vocabulary
raw/              captured chat (provenance only)
templates/        copy to start a new feature / decision
tooling/          the Python machinery (bot + digest + PR automation) — see tooling/README.md
.github/          CODEOWNERS (the gate) + CI + PR template
```

## Start here
1. `CHAT-GUIDE.md` — **(cả team)** cách chat để hệ thống tự ghi nhớ quyết định.
2. `DEV-GUIDE.md` — **(dev)** cách dùng SoT này để build 1 feature với Claude Code.
3. `PO-GUIDE.md` — **(PO/PM)** duyệt PR, viết spec, làm feature v2, gác cổng contract.
4. `WORKFLOW.md` — the day-to-day loop and how features ship in parallel into one build.
4. `CONTRIBUTING.md` — PR rules + the contract-change process.
5. `tooling/README.md` — run the bot + digest, and deploy.
6. `features/lesson/` — a fully worked example feature.

## Roles
- **PM** — merges every SoT PR; sole gate on `contracts/`; owns `features/*/spec.md`.
- **Feature dev + Claude Code** — one pair per feature; builds in a branch, self-tests
  against the spec's acceptance criteria, merges into the one build.
- **Digest agent** — scheduled; turns chat into proposed SoT PRs. Never edits contracts.
