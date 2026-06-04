# AI-core English Tutor API — knowhow worth keeping

> Source: `API_INTEGRATION.md` (root of `~/Languoso homepage`). This documents the **raw
> AI-core backend** — lesson chatbot + scoring + learning-path generation. The production
> `contracts/api/openapi.yaml` describes a **different (gateway/SDK) layer** over what looks
> like the same service; the *endpoint vocabulary differs* (see `CONFLICTS.md`). What's gold
> here is the **semantics** the contract only summarizes: the scoring math, the 6 dimensions,
> the adaptive swap engine, and the conversational behaviours. Capture the *ideas*, not the URLs.

Host in the doc: `https://api-chatbot-ai-iip505.dev.aperogroup.ai/api` (same host as production,
different paths). Swagger: `…/api/docs`.

---

## 1. The lesson lifecycle (conceptual — names differ from production)

```
create thread → create run (opening) → chat loop (turns) → all missions done OR timeout
  → quiz phase (1 by 1) → lesson scoring → (every N) overall profile
```

Each turn returns a **`lesson_turn_result`** object — the heart of the conversation contract
(src: `API_INTEGRATION.md` §4.4):

| Field | Meaning |
|---|---|
| `correction` | grammar/vocab fix for the user's last message (or `null`) |
| `botText` | the NPC's reply text |
| `hint` | a suggested phrasing for the user |
| `npcLines[]` | **per-sentence animation directives** — `{emotion, action, pace, emphasis[]}` (e.g. `friendly`/`nodding`/`normal`/`["experience"]`) |
| `situation` | scene description (first turn only) |
| `displayMissions[]` | user-facing mission text (first turn only) |
| `flags.missionMoment` | true when the user is at a point where a mission *can* be completed |
| `flags.justCompleted[]` | mission refs completed this turn |
| `flags.isFinished` | true when all missions done |
| `progress.{completed,total}` | mission counters |
| `selectedQuizIds[]` | quiz refs for the quiz phase — populated **only when `isFinished`** |

The `npcLines` expression schema (emotion + action + pace + word-level `emphasis`) is a nice,
compact contract for driving a mascot's gestures/lipsync emphasis off the LLM turn — worth
keeping as a model even though production puts lipsync in shared `Core/MascotModel` infra.

### The "nudge" behaviour (clever, undocumented elsewhere)

If the client calls *create-run again without sending a new user message* (e.g. the user has
been silent ~5s), the server detects that the last message is from the assistant and **auto-asks
the bot to rephrase with a simpler, more open-ended question**. No flag needed — silence handling
is server-side. (src: §4 "Auto follow-up (nudge)")

---

## 2. Scoring model — the formula + the 6 dimensions

**Lesson score** (src: §7):

```
LScore = 0.25·VScore + 0.25·PScore + 0.50·MScore
```
- `VScore` vocabulary usage, `PScore` phrase usage, `MScore` mission completion (each 0–100).
  Mission completion is weighted half the total — task achievement dominates.

**Six dimensions D1–D6** (each 0–100):
- **D1 Pronunciation & Fluency** — **set to 0 when no audio is provided**. Sub-dimensions:
  - `D1a` segmental accuracy (individual sounds)
  - `D1b` prosody (rhythm, stress, intonation)
  - `D1c` fluency (smoothness, pace)
- **D2** Vocabulary Range & Accuracy
- **D3** Grammar & Structure
- **D4** Communicative Competence
- **D5** Task Achievement
- **D6** Interaction & Discourse Management

The score response also carries `vocabScores`/`phraseScores`/`missionScores` (per-item maps),
`weakestDim`/`weakestSubDim`, a `summary[]`, a single `toptip`, and **`topMistakes[]`** — the
top *3* most critical `{wrong, correct}` pairs from the conversation (empty if none).

### Quiz penalization tied to conversation memory (the subtle bit)

A quiz answered **correctly** can still score **0.5 instead of 1.0** if it tests something the
learner **got wrong earlier in the conversation** — feedback says e.g. *"✅ Correct, but you made
this mistake during the conversation…"* (src: §6). So quiz scoring is **not stateless** — it
reads the conversation's error memory. This is a genuine product mechanic, not in the contract.

Quiz types: **`MCQ`** (answer = 0-based option index), **`READ_ALOUD`** (answer = audio URL,
pronunciation-scored), **`SENTENCE_BUILD`** (answer = constructed sentence; scored on using all
words + grammar). Partial credit (0.5) for "all words used but a grammar slip."

### Standalone pronunciation scoring (Gemini 2.5 Flash)

`POST /v1/scoring/audio` takes `{audio_url, reference_text, cefr_level?, native_language?}` and
returns `{asrScore, pronunciationDims{D1a,D1b,D1c,score}, transcription, feedback}` (src: §9).
It's **independent** of lessons/quizzes — a reusable "score this WAV against this text" service.
Production has **no standalone equivalent** (pronunciation is folded into the session score) —
**promote candidate** if a feature ever needs ad-hoc pronunciation scoring.

---

## 3. Learning-path generation — the math

`POST /v1/learning-path/generate` builds a personalized **30-lesson starter path** from the
onboarding profile and returns path + milestones + the first 3 lessons fully detailed
(src: §11). The interesting derivations:

- `totalLessonsJourney` — full estimated journey to the target CEFR, by **level gap**
  (e.g. A1→B2 = 275). The 30 returned is just the starter batch (`totalLessonsToTarget`).
- `lwRequired = ceil(totalLessonsJourney / deadline_weeks)` — required lessons/week.
- `lessonsPerDay = ceil(lwRequired / study_days_per_week)`, min 1.
- **Pace guard:** when `lwRequired > 18`, the response adds a `recommends` block with a
  sustainable alternative: `recommends.durations = ceil(totalLessonsJourney / 18)` weeks, and a
  `recommends.targetLevel` that fits the current deadline at Lw ≤ 18. Below 18, `recommends` is
  `null`. (This 18-lessons/week ceiling is the de-facto "sustainable pace" constant.)
- `levelDistribution` — lessons per CEFR level as a **Gaussian curve weighted toward the
  target**, shaped by `pace`: `aggressive` (boosted toward target), `normal` (peaks ~65% through
  the band), `relaxed` (more foundation lessons).
- `selectedContexts` — 2–5 contexts the LLM picks for the user's goal, priority-ordered.
- **Goal polishing (`target`):** gibberish / single-char input → falls back to a CEFR-based goal
  (e.g. "Reach B2 conversational fluency"); a meaningful non-English goal is **rewritten to
  concise English** (e.g. Vietnamese "Phỏng vấn tiếng anh" → "Pass an English-speaking job
  interview").
- `checkpoints[]` — milestone messages at specific lesson numbers, types `phase_start` /
  `level_up` / `midpoint` / `final_stretch`. Copy rule: **4–7 words, celebrates exposure/progress,
  never claims mastery.**

### Adaptive next-lesson (the swap engine)

`POST /v1/learning-path/next-lesson` decides whether to keep the planned next lesson or swap it
(src: §12). Server-side swap logic:
- Swap **only on consistent weakness**: `overallScore < 60` across **2+ recent lessons**, OR a
  specific dimension `< 40` repeatedly.
- Weak vocab/phrase patterns are read from the user's **accumulated performance memory** — the
  client doesn't pass them in.
- If no suitable alternative exists, the planned lesson is **always kept**.
- Returns `{lessonDetail, swapped, swapReason}` — `swapReason` is a human-readable explanation
  (e.g. *"User scored below 50 in the last 3 lessons — stepping back to reinforce A1 travel
  vocabulary…"*).

This adaptive engine + `swapReason` UX is **promote-worthy** — production's contract exposes
lessons/current-lesson but no dedicated "adaptive swap with reason" endpoint (see `CONFLICTS.md`).

---

## 4. Other reusable details

- **Overall profile** (`/v1/scoring/overall`) aggregates all stored lesson scores → `LScore`,
  per-dim averages, `weakestDim`/`strongestDim`, a per-dim `trend`, and an
  `overallFeedback` paragraph (encouraging, emoji-friendly, names the strongest + weakest dim
  with a concrete drill). First-lesson users get a "welcome" variant.
- **Lesson timeout** distinguishes `type: "lesson"` (server then selects quizzes by progress →
  returns `selectedQuizIds`) vs `type: "quiz"`.
- **Mixed error shapes by service:** `/threads*` returns OpenAI-style
  `{error:{message,type,param,code}}`; `/v1/scoring/*` and `/v1/learning-path/*` return
  FastAPI-style `{detail}` (string or validation array). Handle both. (Production unifies these
  into one envelope — see `CONFLICTS.md`.)
- Vocab/phrase objects carry bilingual fields (`definitionTarget`/`definitionNative`,
  `meaningTarget`/`meaningNative`), IPA `phonetic`, and nullable audio URLs — the shape matches
  production's `LessonDetail` closely.
