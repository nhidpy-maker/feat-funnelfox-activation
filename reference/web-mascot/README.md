# web-mascot — English Tutor Inhouse (Web)

> **Reference only.** Harvested 2026-06-04 from `~/english-app-web` (git: `Apero-Vibecode`,
> branch `main`). This is R&D / prototype knowhow, **not** a production contract. See
> `CONFLICTS.md` before pulling anything into `contracts/` or `features/`.

## What it is

A **Next.js 16 web prototype** that ports the iOS app's "Inhouse" speech-to-speech English
tutor to the browser, fronted by a **3D mascot that lip-syncs while speaking**. It is a
playground for the mascot tech (lip-sync, gestures, AR face/body tracking) and for content
ops tooling (scenario sheet → CMS image pipeline), not the shipping app.

The flow it implements end-to-end:

```
hold mic → Web Speech API STT → POST /api/chat
  → Apero-LLM reply → Inhouse TTS → MP3 URL + synthetic word/viseme schedule
  → play audio + drive mascot blendshapes per-frame (CMU dict → ARPABET visemes
    → coarticulation → critically-damped springs)
  → reveal reply word-by-word
```

## Status

**Prototype / experimental.** Single dev (`Languoso SoT`), last commit late May 2026. It is
a *port* of an earlier iOS prototype (`~/english-app-prototype/EnglishMascot/*.swift`) — the
lip-sync, lesson, and viseme files are explicitly labeled "Port of X.swift". Several tabs
(AR Mirror, AR Body) and routes (tutor threads, image-gen, sheet sync) are dev tools /
experiments, not a coherent product. No tests. README targets Vercel deploy.

## Tech stack

- **Next.js 16.2.5** (App Router, RSC + `'use client'`), **React 19**, **TypeScript 5**, **Tailwind 4**.
- **Three.js 0.184** + **@react-three/fiber 9** + **@react-three/drei 10** — 3D mascot, glTF/Draco.
- **@mediapipe/tasks-vision 0.10** — Face Landmarker (AR Mirror) + Pose Landmarker (AR Body), WASM/GPU.
- **@google/genai 2** — Gemini "Nano Banana" image generation (`gemini-2.5-flash-image-preview`).
- **googleapis 171** — authenticated Google Sheets read/write for the scenario knowledge tree.
- Server-side **CMU Pronouncing Dictionary** (`server/cmudict.txt`, 134k words, ~3.5 MB) for phonemes.

> ⚠️ `AGENTS.md` warns this is a *modified* Next.js with breaking changes — "read
> `node_modules/next/dist/docs/` before writing code." Treat Next-specific patterns as
> non-standard.

## Map of the interesting parts

| Area | Files | Note |
|---|---|---|
| **Lip-sync pipeline** (the gold) | `lib/viseme.ts`, `lib/coart.ts`, `lib/visemeSpring.ts`, `lib/cmudict.ts` | TS port of iOS `Viseme.swift` / `VisemeSpring.swift`. See `mascot-lipsync.md`. |
| **Viseme driver loop** | `app/page.tsx` (`startVisemeDriver`) | rAF loop, audio.currentTime + lookahead, mobile-Safari fallback. |
| **Chat orchestration** | `app/api/chat/route.ts` | Apero-LLM + Inhouse TTS + synthetic schedule. See `backend-and-content-ops.md`. |
| **3D mascot** | `components/Mascot.tsx` (~2800 lines) | Blendshapes, 3-point rig, gestures, beat-sync, breathing. See `mascot-rendering-and-animation.md`. |
| **AR tracking** | `components/ARMirror.tsx`, `components/ARBody.tsx` | MediaPipe face → blendshapes; pose → bones. Experimental. |
| **Asset prep** | `scripts/bake_mixamo_anims*.py`, `rebind_and_export*.py`, `export_mascot_usdz.py` | Blender + Rokoko → GLB(ARKit blendshapes, Draco) + USDZ for iOS. |
| **Content ops** | `app/api/sheet/route.ts`, `app/api/upload-cms/route.ts`, `app/api/generate-image/route.ts`, `lib/knowledgeTree.ts` | Google Sheet → scenario tree → Strapi CMS + Gemini backdrops. |
| **Specs (designer-facing)** | `backdrop-spec.md`, `hand-gesture.md` | How to author backdrops + the V12 finger rig. |
| **Alt backend (unused-ish)** | `app/api/tutor/threads/*` | OpenAI-Assistants-shaped tutor API proxy. See conflicts. |

## Notes in this folder

- `architecture.md` — flow, state machine, the two parallel LLM backends.
- `mascot-lipsync.md` — **the crown jewel**: CMU→ARPABET→viseme→coarticulation→spring pipeline.
- `mascot-rendering-and-animation.md` — 3D rig, gestures, beat-sync, AR tracking, Blender asset pipeline.
- `backend-and-content-ops.md` — API endpoints/shapes, TTS, Google-Sheet/CMS/image-gen tooling.
- `CONFLICTS.md` — **read this** — where this prototype disagrees with the production SoT.
