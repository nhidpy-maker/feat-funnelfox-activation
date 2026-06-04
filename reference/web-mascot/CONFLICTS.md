# CONFLICTS — web-mascot vs. production SoT

Where this prototype **disagrees** with the production source of truth
(`contracts/api/openapi.yaml`, `contracts/design/tokens.json`, the harvested feature specs).
Format: **Reference says X / Production says Y → PM decides.** These are *not* bugs to fix in
the prototype — it's a research artifact. They're flagged so nobody copies a prototype value
into a contract by mistake, and so the PM can decide what (if anything) to promote.

---

## 1. Backend host & API shape — the big one

- **Reference says:** the live tutor backend is **Apero-LLM at
  `http://45.78.203.38:8003/v1/chat/completions`** — a plain-HTTP, **stateless OpenAI
  chat-completions** API; the client resends the full `messages[]` each turn. A second,
  unused backend (`/api/tutor/threads/*`) speaks the **OpenAI Assistants** shape (threads /
  messages / runs).
- **Production says:** one main host
  **`https://api-chatbot-ai-iip505.dev.aperogroup.ai/api/v1`**, accessed via the
  `AperoServiceKitSwift` SDK. The conversation model is `POST /conversations` →
  `POST /learning/session/{conversationId}` **SSE** (events `stream_chunk`, `lesson_turn`,
  `tts_ready`, `stream_end`, …), tied to lessons/missions/CEFR/scoring.
  **`contracts/api/openapi.yaml` explicitly states the `45.78.203.38` host "does NOT exist in
  this codebase — there is one main host"** (header comment, lines 10-11).
- **→ PM decides:** The prototype is built on a host the production contract calls legacy /
  nonexistent, and on a completely different conversation protocol. Nothing in this repo's API
  wiring should inform `contracts/api/`. (The *one* exception worth a look is the lip-sync
  schedule — see #8 / Promote.)

## 2. Auth model

- **Reference says:** static bearer token (`APERO_API_KEY`, default `token-abc123`) for
  Apero-LLM; a separate `TUTOR_API_TOKEN` + `app-name`/`x-api-bundleid` headers for the tutor
  API. No login, no refresh.
- **Production says:** anonymous **deviceId login → JWT (access+refresh)**, auto-refresh on
  ERR108 then re-login on failure, tokens in Keychain, plus an SDK-managed RSA **signature trio**
  (`x-api-signature`/`x-api-timestamp`/`x-api-bundleid`). (openapi §Global conventions.)
- **→ PM decides:** Entirely different auth. Prototype auth is throwaway.

## 3. TTS delivery

- **Reference says:** dedicated **Inhouse TTS** call
  (`…/ai-wrapper-service…/api/v5/tts`, `{input, refAudio}` → `data.url` MP3), made *after* the
  LLM reply, with a fixed reference voice `uploads/grateful_soft_father.mp3`.
- **Production says:** TTS arrives **inside the session SSE stream** as a `tts_ready` event
  carrying an `audioUrl` (served from the `static.apero.vn` CDN). No separate client TTS call,
  no `refAudio` knob exposed.
- **→ PM decides:** Different mechanism and different audio host. Prototype's standalone TTS
  endpoint + ref-voice is not the production path.

## 4. STT / mic capture

- **Reference says:** browser **Web Speech API** (Chrome/Safari only; Firefox shows a fallback),
  500 ms release tail, transcript-only (no audio uploaded).
- **Production says:** on-device iOS STT **plus** per-turn **audio upload to S3** via
  `GET /upload/presigned-url` (best-effort, exponential backoff, text-only fallback); mic rules
  are richer (<1s ignored, 30s auto-release, barge-in). (`features/ai-speaking/spec.md`.)
- **→ PM decides:** Web-platform STT is a porting constraint, not a product decision. The
  prototype has no audio upload at all.

## 5. Persona & audience — "kids" vs adult roleplay

- **Reference says:** system prompt = *"You are Reed, a friendly English tutor **for kids**.
  Reply in 1-2 short, simple sentences."* (`api/chat/route.ts:22`).
- **Production says:** CEFR-leveled **adult roleplay scenarios** — the prototype's own
  `knowledgeTree.ts` lists *HR phone screen, salary negotiation, quarterly roadmap presentation,
  performance reviews*. Those are not "for kids," and production talk-timers/missions/scoring are
  built around them.
- **→ PM decides:** The "Reed / for kids" persona contradicts the adult-professional scenario
  catalog (even the one in this same repo). Don't treat the prompt as canonical.

## 6. Design language / tokens

- **Reference says:** a full-screen **dark, immersive 3D scene** — radial gradients (mid-blue
  → navy `rgb(8,18,50)`), per-lesson backdrop PNGs, 3-point lighting; UI chrome uses **Tailwind
  default colors** (`blue-500`, `red-500`) and no custom font.
- **Production says:** `contracts/design/tokens.json` is **light-mode-only** (`background
  #FFFFFF`), brand = **indigo ramp** (`primary500 #6366F1`), font = **Bricolage Grotesque**.
  (Partial overlap: the production `color.component.quiz` *does* use a dark navy stack —
  `backgroundTop #061226` — which is the one place the immersive-dark look is sanctioned.)
- **→ PM decides:** The mascot's dark immersive look is its own visual world; it ignores the
  production token system. If a mascot/quiz screen ships, only the `quiz` dark palette is
  contract-backed — the rest of the prototype's colors are ad-hoc.

## 7. Scenario catalog — IDs & sourcing

- **Reference says:** scenarios are a **hardcoded TS tree** (`lib/knowledgeTree.ts`) with local
  IDs (`context.001`/`topic.001`/`scenario.001`), optionally rebuilt from a **Google Sheet**
  (IDs become `sheet.sc.<slug>`), images uploaded to **Strapi** and written back to the sheet.
- **Production says:** explore/scenario data comes from the backend —
  `GET /explore/contexts`, `/explore/contexts/{id}/topics`, scenarios with server IDs, progress,
  CEFR `availableLessons[]`. No client-side hardcoded tree, no sheet/Strapi runtime dependency.
- **→ PM decides:** The Sheet→tree→CMS flow is a **content-authoring** tool, not the runtime
  data source. The structural intent ("26 scenarios × 6 CEFR = 156 lessons") matches production's
  CEFR model, but the IDs and delivery do not. Good as content-ops tooling; not a runtime contract.

## 8. Lip-sync timing source

- **Reference says:** lip-sync is driven by a **synthetic, client-computed** word/viseme
  schedule (CMU dict + ARPABET coarticulation), with words spaced **evenly** across the audio
  and the mouth walked off `audio.currentTime`. No server timing.
- **Production says:** `features/ai-speaking/spec.md` puts lipsync in shared `Core/MascotModel`
  infra and notes TTS audio arrives via SSE `tts_ready`; the **viseme timing source is not
  specified** in the contracts.
- **→ PM decides:** Not a hard conflict — more an **unfilled gap in production**. This is the
  strongest *promote* candidate (see below): a working, deterministic, server-timing-free
  lip-sync that any TTS-returning-a-URL can use.

---

## Quick "promote?" pointers (detail in the other notes)

- **Promote-worthy:** the lip-sync pipeline (`mascot-lipsync.md`), the Blender→GLB(ARKit
  blendshapes, Draco)→USDZ asset pipeline, the backdrop-authoring spec + AI prompt template, the
  gesture/beat-sync techniques, and the Sheet→CMS content-ops workflow.
- **Do NOT promote as-is:** any API host/endpoint/auth/TTS/persona/design value above — those
  are prototype scaffolding that contradicts the SoT.
