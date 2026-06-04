# CONTRIBUTING — how to change the SoT

Everything enters the SoT through a **Pull Request**. Nothing is edited directly on
`main`. The PM merges. That's the whole rule; the details below just make it smooth.

## Branch naming
- `digest/<date-time>` — auto-opened by the digest agent (decisions/specs/glossary).
- `contract/<short-desc>` — a human-authored change to `contracts/`.
- `spec/<feature>-<desc>` — a human-authored feature spec change.

## The contract-change process (the important one)
`contracts/` is the shared surface every feature depends on, so it's PM-gated by
`CODEOWNERS` — a PR touching `contracts/**` **cannot merge without the PM's review**.

To change a contract:
1. Branch `contract/<desc>`.
2. Edit the file in `contracts/` (api / db / design).
3. In the PR, state: **why**, and **which features are affected**.
4. PM reviews against in-flight features so nothing breaks, then merges.
5. Affected feature agents pull the new contract on their next build.

Additive changes (new optional field) are cheap. Breaking changes need a migration note
and a heads-up to the affected feature teams.

## Reviewing a digest PR (PM, ~2 min)
- Does each bullet match a real decision (not speculation)?
- Is the source msg id present (provenance)?
- Did it stay out of `contracts/`? (CI fails the PR if a `digest`-labeled PR touches it.)
- Good → **Merge**. Off → comment or **Close**; the cursor already advanced, so it won't
  re-propose the same thing.

## Required GitHub settings (one time)
Settings → Branches → add a rule for `main`:
- ✅ Require a pull request before merging
- ✅ Require review from Code Owners  ← this is what enforces the PM gate
- ✅ Require status checks to pass → `sot-acceptance`

## Quick git glossary (if GitHub is new to you)
- **repo** = the project folder on GitHub.
- **commit** = one saved checkpoint with a note.
- **branch** = a parallel draft; `main` is the real, approved version.
- **Pull Request (PR)** = a request to merge a draft into `main` — your *Approve* button;
  GitHub shows a red/green diff. **Merge** = accept it into `main`.
- **CODEOWNERS** = the file that forces *your* sign-off on `contracts/`.
