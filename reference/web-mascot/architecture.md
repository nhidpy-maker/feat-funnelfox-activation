# Architecture — flow, state machine, backends

Reference notes on how the web prototype is wired. (src paths relative to `~/english-app-web`.)

## Client state machine

`app/page.tsx` runs a 4-state machine: `idle → recording → thinking → speaking → idle`
(src: `app/page.tsx:51`). One `<main>` with three tabs: **Chat** (the real flow), **AR
Mirror**, **AR Body** (both dev experiments, dynamically imported — Three.js + MediaPipe
WASM need the browser, so `ssr: false`).

Key design pattern worth keeping: **mirror React state into refs** so the Three.js
`useFrame` loop and the rAF viseme driver can read live values *without re-mounting the
`<Canvas>`* on every state change. `appState`, `demoMode`, `emotion`, hand/arm pose all
have a `useEffect(() => { ref.current = state })` shadow (src: `app/page.tsx:78-105`). The
mascot reads refs, never props-that-change-often.

## The turn pipeline (Inhouse / chat tab)

1. `HoldToTalk` (`components/HoldToTalk.tsx`) — press-and-hold mic, Web Speech API STT,
   `continuous + interimResults`. On release it keeps recording for a **500 ms tail** so the
   last word isn't clipped, then fires the final transcript (src: `HoldToTalk.tsx:131-145`).
   Auto-restarts recognition `onend` while still held (Chrome stops after silence).
2. `sendTurn(text)` (src: `app/page.tsx:269`) — appends `{role:'user'}` to a stateless
   `messages[]`, POSTs the full array to `/api/chat`, starts a ms stopwatch ("thinking…").
3. Server replies `{ reply, audioUrl, schedule }`. Client loads the MP3 (`<Audio>`,
   `crossOrigin=anonymous`), with a **CORS-proxy fallback**: if direct load fails, retry via
   `/api/audio?url=…` (src: `app/page.tsx:338-342`).
4. On `loadedmetadata` → `setAppState('speaking')`, start the word-reveal (320 ms/word) and
   the **viseme driver** (`startVisemeDriver`, see `mascot-lipsync.md`), then `audio.play()`.
5. `audio.onended` → snap reveal to full text, cancel rAF, ease mouth to silence.

## Two parallel LLM backends (important — they don't agree)

The repo carries **two unrelated tutor backends**; only the first is wired into the UI:

| | `/api/chat` (live) | `/api/tutor/threads/*` (orphan) |
|---|---|---|
| Shape | OpenAI **chat-completions** (`messages[]`, stateless, full history each turn) | OpenAI **Assistants** (threads / messages / runs, server-stateful) |
| Host | `http://45.78.203.38:8003/v1/chat/completions` (Apero-LLM) | `TUTOR_API_BASE` env (`AI Core English Tutor`) |
| Auth | static bearer `APERO_API_KEY` (default `token-abc123`) | bearer `TUTOR_API_TOKEN` + `app-name` + `x-api-bundleid` headers |
| Streaming | no (single JSON reply) | yes — SSE passthrough on `runs` when `stream:true` (src: `runs/route.ts:23`) |
| Used by UI? | **yes** | **no** — no client calls found; looks abandoned/experimental |

Both differ sharply from the production SoT backend — see `CONFLICTS.md`.

## Server routes (`app/api/*`)

- `chat/route.ts` — Apero-LLM → Inhouse TTS → synthetic schedule (the live path).
- `tts/route.ts` — TTS-only (no LLM); used by the `backdrop-test` dev panel to drive
  lip-sync for a fixed sentence while testing gestures/emotions.
- `audio/route.ts` — CORS proxy for the MP3 (fallback when direct cross-origin load fails).
- `tutor/threads/*` — Assistants-style proxy (orphan, see above).
- `sheet`, `upload-cms`, `generate-image` — content-ops tooling (see `backend-and-content-ops.md`).

**Cross-cutting gotcha worth keeping:** the content-ops routes deliberately return **HTTP 200
with a JSON `{error}` body** instead of 4xx/5xx, because **Cloudflare replaces upstream 5xx
with its own branded HTML page**, which would break the JSON client. (src:
`generate-image/route.ts:78`, `sheet/route.ts:103`, `upload-cms/route.ts:156`.)

## Lessons

`lib/lessons.ts` — a lesson picks its own mascot model, backdrop, gradient, rim-light color,
model yaw, and **voice backend** (`inhouse` = STT→LLM→TTS pipeline; `browser` = static MP3 or
`speechSynthesis`). Only 2 lessons defined (Inhouse, Food). Port of iOS `Lesson.swift`.
