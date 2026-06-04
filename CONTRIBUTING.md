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

## ⚠️ Current enforcement: SOFT gate (free plan)
This org is on GitHub's free plan, where **rulesets are NOT enforced on private repos**.
So the rules below are *configured but not technically blocking yet*:
- The digest **only ever opens PRs** — it never pushes SoT changes straight to `main`.
- The real "please review" signal is the **Discord ping in `#sot-review`**, plus the PR.
- The gate is therefore **team discipline**: everything goes through a PR the PM merges.
  Nobody should push SoT/contract changes directly to `main` even though GitHub allows it.

To make the gate **hard-enforced** (block direct pushes, force CODEOWNERS review), upgrade
the org to **GitHub Team** — the ruleset + CODEOWNERS already configured here activate
automatically, no rework needed.

## Required GitHub settings (one time, once on GitHub Team)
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
