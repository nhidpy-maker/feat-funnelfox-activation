# homepage — Languoso marketing website + AI-core API guide

> **Reference only.** Harvested 2026-06-04 from `~/Languoso homepage` (the
> `Languoso-Website-0306` export + a top-level `API_INTEGRATION.md`). This is R&D /
> prototype / supporting material, **not** a production contract. Read `CONFLICTS.md` before
> pulling anything into `contracts/` or `features/`.

## What it is

Two unrelated things bundled in one folder:

1. **A marketing landing page** for the iOS English-speaking app — a single self-contained
   `Homepage-juan.html` (~2,500 lines, all CSS/JS inline) plus an Open-Design export
   (`DESIGN-HANDOFF.md`, `DESIGN-MANIFEST.json`), a detailed **GSAP animation plan**
   (`uploads/website-gsap-plan.md`), Bricolage Grotesque font files, and ~80 exported PNG/SVG
   mockups. Two HTML variants exist (`Homepage-juan.html` = current, `uploads/homepage-v4.html`
   = older). Also `privacy.html` / `terms.html` and the matching PDF policy docs. See
   `marketing-site.md`.

2. **`API_INTEGRATION.md`** (~1,460 lines) — a developer integration guide for the
   **"AI Core English Tutor"** backend: the raw lesson-chatbot + scoring + learning-path API.
   This is the gold — it documents the *semantics* (scoring formula, the 6 dimensions, the
   adaptive lesson-swap engine, quiz-penalization, the nudge behaviour) that the production
   `contracts/api/openapi.yaml` only summarizes. See `ai-core-api.md`.

## Status

- **Marketing site:** design export / prototype. Static HTML with a *planned* (not yet wired)
  GSAP animation layer — `website-gsap-plan.md` is a build plan, and the HTML implements only a
  lighter set (typing headline, IntersectionObserver reveals, count-up stats, scroll-progress
  bar). Not a deployed production site (no framework, no build, no analytics). Copy and mockups
  are real and current as of early June 2026.
- **`API_INTEGRATION.md`:** a maintained integration doc — its header was "Updated 2026-06-02 —
  base URL + auth corrected to match the live backend," and it explicitly deprecates the old
  `http://45.78.203.38:8015` host + static `Bearer english-tutor` token. So it tracks a **live**
  backend, but describes a **different API layer** than the production iOS contract (see below).

## Tech stack

- **Marketing:** hand-authored HTML/CSS/JS, no framework. Font **Bricolage Grotesque** (7
  weights, self-hosted TTF). Planned animation stack: **GSAP** + ScrollTrigger, ScrollSmoother,
  SplitText, MotionPathPlugin, Flip, CustomEase, DrawSVGPlugin (all free since GSAP joined
  Webflow, May 2025). `ui_kits/*.jsx` are React snapshots of the **iOS app screens** (Home,
  Explore, Report, etc.), shipped as design reference, not the website's runtime.
- **API doc:** describes a host running an **OpenAI-Assistants-shaped** chatbot
  (`/threads` + `/runs`, SSE) plus **FastAPI-shaped** scoring/learning-path services
  (`/v1/scoring/*`, `/v1/learning-path/*`). Pronunciation scoring uses **Gemini 2.5 Flash**.

## Map of the interesting parts

| Area | Files | Note |
|---|---|---|
| **AI-core API semantics** (the gold) | `API_INTEGRATION.md` | LScore formula, D1–D6, adaptive swap, quiz penalization, nudge. See `ai-core-api.md`. |
| **GSAP animation plan** | `…/uploads/website-gsap-plan.md` | Per-section technique map (8 sections), perf + reduced-motion patterns, build priority. |
| **Marketing design tokens** | `…/Homepage-juan.html` `:root` (lines 18–30) | Blue brand ramp, gold/red accents, radii, the signature inset button shadow. |
| **Landing page structure + copy** | `…/Homepage-juan.html` | Hero → IELTS band → 6-dimension → "Practice with Jamie" → adaptive path → scenarios → report → FAQ → CTA. |
| **iOS screen snapshots** | `…/ui_kits/components.jsx`, `screens-home.jsx`, `screens-other.jsx` | React renders of app screens (StatusBar/BottomNav/buttons + Home/Explore/Report). |
| **Open-Design handoff contract** | `…/DESIGN-HANDOFF.md`, `DESIGN-MANIFEST.json` | Responsive viewport matrix, token-extraction rules, screen-file-first policy. |

## Notes in this folder

- `marketing-site.md` — design tokens, the GSAP plan, the section/copy map, responsive system.
- `ai-core-api.md` — **the crown jewel**: the scoring model, dimensions, adaptive engine,
  learning-path math, and the conversational behaviours behind the production contract.
- `CONFLICTS.md` — **read this** — where this material disagrees with the production SoT
  (chiefly: the API doc describes a *different API layer* than `contracts/api/openapi.yaml`,
  and the marketing brand colour is blue, not the app's indigo).
