# Backend endpoints, TTS & content-ops tooling

What this prototype calls and how, plus the Google-Sheet → CMS content pipeline. **All hosts /
shapes here are the prototype's own — see `CONFLICTS.md` for how they diverge from the
production SoT (`contracts/api/openapi.yaml`).**

## LLM + TTS (the live `/api/chat` path)

- **Apero-LLM** (chat completions): `POST http://45.78.203.38:8003/v1/chat/completions`
  (src: `api/chat/route.ts:15`). Model `Apero-LLM`, `temperature 0.7`, `max_tokens 80`. Auth:
  `Authorization: Bearer ${APERO_API_KEY}` (default `token-abc123`). Proxied server-side because
  it's plain **HTTP** (browser would block it). Stateless — client sends the full `messages[]`
  history each turn.
  - **System prompt**: `"You are Reed, a friendly English tutor for kids. Reply in 1-2 short,
    simple sentences."` (src: `api/chat/route.ts:22`).
  - Reply parsed from OpenAI shape `choices[0].message.content`.
- **Inhouse TTS**: `POST https://ai-wrapper-service.dev.aperogroup.ai/api/v5/tts`
  (src: `api/chat/route.ts:19`). Body `{ input, refAudio: 'uploads/grateful_soft_father.mp3' }`
  (a fixed reference voice), returns `data.url` → an MP3 URL. No auth header.
- Response to client: `{ reply, audioUrl, schedule }` where `schedule` is the synthetic
  word/viseme track (see `mascot-lipsync.md`).
- `app/api/tts/route.ts` — same TTS + schedule, no LLM (dev panel use).
- `app/api/audio/route.ts` — CORS proxy for the MP3 fallback.

## Orphan tutor backend (`/api/tutor/threads/*`)

An **OpenAI-Assistants-shaped** proxy (`threads` → `messages` → `runs`, SSE on runs) to an
`AI Core English Tutor` backend via `lib/tutor.ts` (envs `TUTOR_API_BASE`, `TUTOR_API_TOKEN`,
`TUTOR_APP_NAME=english-tutor-web`, `TUTOR_BUNDLE_ID=com.apero.englishtutor`; headers add
`app-name` + `x-api-bundleid`). **No client code calls these routes** — looks like an
abandoned/alternative experiment. Mentioned mainly so it's not mistaken for the real backend.

## Content-ops tooling (scenario knowledge tree)

The prototype includes a small content pipeline for building the scenario catalog from a Google
Sheet and attaching generated backdrop images — useful **process** reference for content ops.

- **`lib/knowledgeTree.ts`** — hardcoded **2 contexts → 8 topics → 26 scenarios** (Work + Daily
  Life), e.g. `scenario.001` "Tech company HR phone screen". Comment notes the design intent:
  **26 scenarios × 6 CEFR levels = 156 lessons** in production; the tree only carries
  scenario-level structure. IDs are local (`scenario.NNN`, or `sheet.sc.<slug>` when sheet-loaded).
- **`POST /api/sheet`** (src: `api/sheet/route.ts`) — reads a Google Sheet via the **authenticated
  Sheets API** (OAuth token file at `GOOGLE_OAUTH_TOKEN_PATH`, so private sheets work), given
  1-indexed column numbers for context/topic/scenario(+detail/image). Resolves the tab by GID,
  dedupes by name preserving order (first occurrence wins for image/detail), builds `Context[]`.
- **`POST /api/upload-cms`** (src: `api/upload-cms/route.ts`) — multipart upload to **Strapi**
  (`APERO_CMS_UPLOAD_URL`, default `https://cms.aperogroup.ai/api/upload`, bearer
  `APERO_CMS_TOKEN`, folder id `1609`), then writes the resulting public URL back into the
  matching sheet rows (all ~6 CEFR rows for that scenario), auto-expanding the grid if the image
  column is past the sheet width. Returns the URL even if the sheet write-back fails (so an upload
  is never stranded).
- **`POST /api/generate-image`** (src: `api/generate-image/route.ts`) — **Gemini "Nano Banana"**
  (`gemini-2.5-flash-image-preview`, env `GEMINI_API_KEY`) → returns raw image bytes so the
  frontend can wrap them in a `File` and reuse the S3/CMS upload flow. The backdrop prompt rules
  live in `backdrop-spec.md`.

**Shared gotcha** across these three routes: they return **HTTP 200 + `{error}` JSON** on
failure, because Cloudflare rewrites upstream 5xx into branded HTML and breaks JSON clients.

## Env vars seen

`APERO_API_KEY` · `TUTOR_API_BASE` / `TUTOR_API_TOKEN` / `TUTOR_APP_NAME` / `TUTOR_BUNDLE_ID` ·
`GOOGLE_OAUTH_TOKEN_PATH` / `GOOGLE_SHEET_ID` / `GOOGLE_SHEET_GID` · `APERO_CMS_UPLOAD_URL` /
`APERO_CMS_TOKEN` / `APERO_CMS_FOLDER_ID` · `GEMINI_API_KEY` / `GEMINI_IMAGE_MODEL`.
