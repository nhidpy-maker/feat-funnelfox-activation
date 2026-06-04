# 0001 — One iOS monorepo, features as flag-gated modules

- **Date:** 2026-06-04
- **Status:** accepted
- **Deciders:** trungpt (PM)
- **Source:** initial system design discussion

## Decision
English Tutor ships as **one monorepo**. Onboarding, Home, Lesson, Report are
modules inside one app, each behind a feature flag (`feature.<name>`), each with its
own `features/<name>/CLAUDE.md` context. One build = one release train.

## Why
The code was split across 3 separate iOS projects (`english-tutor-app`,
`english-tutor-onboarding`, `english-tutor-home`) — that makes "every feature commits
to one build" a manual stitching job. Flag-gated modules let teams build in parallel
and merge into one build; half-done features ship dark.

## Consequences
- Migration is incremental: build the SoT first, consolidate Xcode projects under one
  workspace, add flags, then modularize feature-by-feature.
- Shared interfaces move to `contracts/` (PM-gated) so parallel teams don't collide.

## Provenance
This is a worked example decision. Real decisions written by the digest agent will
cite the Discord message ids that produced them, e.g. `(source: discord msg 1182…)`.
