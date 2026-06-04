# contracts/ — the PM-gated shared interfaces 🔒

**This folder is the single thing every feature depends on — and the single thing
no feature may change unilaterally.** Features depend on `contracts/`, never on each
other. That's what lets multiple feature teams + their AI build in parallel without
colliding.

## What lives here
- `api/openapi.yaml` — the HTTP contract. Models **every** backend host in one spec
  (English Tutor example has two: the new chatbot API and the legacy learning-path host).
- `db/schema.sql` + `db/migrations/` — the data contract.
- `design/tokens.json` — the design contract (the Figma source of truth, exported).

## The gate
`.github/CODEOWNERS` makes any PR touching `contracts/**` **require the PM's review**
before it can merge — automatically, for everyone, including agents. The digest agent
is explicitly forbidden from editing this folder; it only *flags* needed changes.

## How a contract changes
1. A feature dev (or PM) opens a PR that edits a file here, with a clear "why" and the
   downstream features affected.
2. PM reviews. Because it's a shared interface, PM checks no in-flight feature breaks.
3. Merge → every feature's `CLAUDE.md` now imports the new contract on next pull.

Treat these files as versioned APIs: additive changes are cheap; breaking changes need
a migration note and a heads-up to the affected feature teams.
