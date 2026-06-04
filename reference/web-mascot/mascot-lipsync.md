# Mascot lip-sync pipeline (the gold)

A **fully deterministic, client-side, audio-timing-free** lip-sync system: from a reply
string, derive a per-word viseme track, then play it against the TTS audio's clock with a
critically-damped spring smoother. No phoneme-level forced alignment, no server timestamps —
just the word order, the CMU dictionary, and English phonotactics.

This is a **TypeScript port of the iOS prototype's `Viseme.swift` / `VisemeSpring.swift` /
`LipSyncTuning.swift`** (src headers say so). The iOS production spec says lip-sync lives in
`Core/MascotModel` shared infra — **this is a working reference implementation of it.**

## Pipeline stages

```
reply text
  → tokenize to words (strip punctuation)                    (api/chat buildSchedule)
  → CMU dict lookup → ARPABET phonemes (OOV → letter heuristic)
  → coarticulatedVisemes(phonemes) → TimedViseme[]           (lib/coart.ts)
  → WordScheduleEntry { word, startFrac, entries[] }         per word, even time slices
  → [client] rAF loop walks schedule by audio.currentTime    (page.tsx startVisemeDriver)
  → addWeights(visemeWeights(picked), coartBlend) → target
  → VisemeSpring.update(target, dt) → 13 blendshape weights  (lib/visemeSpring.ts)
  → Mascot applies weights to morph targets each frame
```

## 1. Viseme set (`lib/viseme.ts`)

15 visemes (`silence`, `bilabial`, `labiodental`, `dental`, `alveolar`, `velar`,
`postalveolar`, `sibilant`, `lateral`, `approximant`, `openVowel`, `midVowel`, `frontVowel`,
`roundedMid`, `roundedHigh`) mapped onto **13 ARKit mouth blendshapes** (`jawOpen`,
`mouthClose`, `mouthSmile`, `mouthFunnel`, `mouthPucker`, `mouthShrugUpper`, `mouthLowerDown`,
`mouthUpperUp`, `mouthStretch`, `mouthDimple`, `mouthPress`, `mouthRollLower`, `mouthRollUpper`).

- `visemeWeights(v)` — peak blendshape recipe per viseme (src: `viseme.ts:112`). e.g.
  `bilabial` = `mouthClose 0.60 + mouthPress 0.25 + roll 0.10/0.10` (lips sealed);
  `roundedHigh` = `mouthFunnel 0.55 + mouthPucker 0.50` ("oo").
- `durationWeight(v)` — how long a viseme typically holds (src: `viseme.ts:148`). Vowels 1.0;
  stops (bilabial/velar) 0.30–0.35; fricatives 0.45; liquids 0.50. Drives time allocation.
- `lipShape(w)` — filter to *lip-only* shapes (smile/funnel/pucker/stretch), used for
  coarticulation blends so a consonant borrows the *next* vowel's lip rounding without its jaw.
- `addWeights` (clamped sum), `scaleWeights`, `l2Distance` (used by the merge step).

## 2. ARPABET → viseme + coarticulation (`lib/coart.ts`)

Port of `ARPABETPhonemes.coarticulatedVisemes`. Tuning constants up top (src: `coart.ts:11`):
`COART_STRENGTH 0.40`, `CLUSTER_DURATION_WEIGHT 0.50`, `ESTIMATED_SEC_PER_PHONEME 0.10`,
`MIN_VISEME_SEC 0.050`.

The clever linguistics, in order:

1. **Flap rule** (src: `coart.ts:89`) — drop a `T`/`D` flanked by vowels (American "butter" →
   the flap isn't a visible closure). Improves naturalness on intervocalic stops.
2. **Diphthong split** (src: `coart.ts:50`) — `AY/AW/OW/OY/EY` each expand into **two** visemes
   with a 55/45-ish weight split (e.g. `OW → roundedMid .55 + roundedHigh .45`), so the mouth
   *moves through* the glide instead of holding one shape.
3. **Stress-reduced vowels** — `AH0/IH0/ER0` (schwa-ish) collapse to `midVowel` (src: `coart.ts:81`).
4. **Cluster collapse** (src: `coart.ts:118`) — two adjacent consonant visemes merge into one,
   choosing the **visually dominant** member by a precedence list `[bilabial, labiodental,
   sibilant, postalveolar]` (the shapes a viewer actually notices), at half duration.
5. **Coarticulation** (src: `coart.ts:139`) — a consonant immediately before a vowel borrows
   `COART_STRENGTH × lipShape(nextVowel)` (anticipatory lip rounding — the "you" in "Sue"
   rounds during the /s/).
6. **Min-visible clamp** (src: `coart.ts:154`) — if a viseme's time slice would fall below
   `MIN_VISEME_SEC`, merge it into its **nearest neighbor by `l2Distance`** of blendshape
   recipes (merge into whichever looks most similar, so the merge is invisible). Iterative.
7. Output: `TimedViseme[]` with `durationFraction` normalized to sum 1 across the word, plus
   the per-viseme `coartBlend`.

OOV fallback: `dominantVisemeForWord(word)` (src: `coart.ts:225`) — when CMU has no entry,
pick a single dominant viseme from spelling (digraph table `ee→frontVowel`, `oo→roundedHigh`,
… then single-letter vowel, then first-consonant fallback). Crude but keeps the mouth moving.

## 3. CMU dictionary loader (`lib/cmudict.ts`)

Server-side only (uses `fs`). Reads `server/cmudict.txt` once, caches a
`Map<word, phonemes[]>`. Strips `WORD(2)` variant suffixes (keeps first pronunciation),
lowercases, strips non-`[a-z']`. ~134k words, ~3.5 MB — **not shipped to the client**; the
schedule is computed server-side in `/api/chat` so the dict stays on the server. (Vercel
bundles `server/cmudict.txt` into the function automatically — README note.)

## 4. Word schedule (`api/chat/route.ts` `buildSchedule`)

```
words = text.toLowerCase().split(/[\s\p{P}]+/u).filter(...)
each word → { word, startFrac: i/words.length, entries: coarticulatedVisemes(phonemes) }
```

**Naïve but pragmatic timing model:** words are spaced **evenly** across the audio
(`startFrac = i / N`). There is *no* real per-word duration — it assumes the TTS speaks at a
roughly constant word rate. Within a word, visemes subdivide that slot by `durationFraction`.
This is the biggest accuracy compromise and the obvious place a real forced-aligner would slot
in.

## 5. The driver loop (`app/page.tsx` `startVisemeDriver`, src:196)

A `requestAnimationFrame` loop (not audio events) that each frame:

- `dt = min((now-last)/1000, 0.1)` — clamp dt so a tab-switch stall doesn't explode the spring.
- elapsed time: prefer `audio.currentTime`; **fall back to wallclock** if it's not finite/>0.
- duration: prefer `audio.duration`; fall back to `max(1, words×0.4 s)`; floor 1 s.
  > **Mobile-Safari gotcha (documented in code, src: page.tsx:202-209):** iOS Safari returns
  > `Infinity`/`NaN` for `audio.duration` until fully buffered, which broke `frac = t/dur` and
  > **locked the mouth open** (open-vowel) on the first phone. The finite-check + fallback
  > chain fixes it. Worth keeping for any web port.
- `LOOKAHEAD_SEC = 0.08` (src: page.tsx:44) — sample the schedule 80 ms *ahead* of audio, so
  the spring has time to move the jaw before the sound lands (lip-sync reads "early," not late).
- walk schedule: find current word by `startFrac ≤ frac`, then the active viseme within the
  word by accumulating `durationFraction`; `target = addWeights(visemeWeights(picked),
  picked.coartBlend)`.
- `springRef.update(target, dt)`; write `weightsRef.current` (the Mascot reads this ref).
- when audio ends/pauses → ease to `silence()`.

## 6. Critically-damped spring smoother (`lib/visemeSpring.ts`)

Per-blendshape **SmoothDamp** (Game Programming Gems 4 formula, src: `visemeSpring.ts:17`) —
no overshoot, frame-rate independent. Each shape group has its own time constant `tau` from
`LipSyncTuning.swift` (src: `visemeSpring.ts:9`): jaw fastest (`0.050`), lip-round slowest
(`0.110`), corners/vertical/detail/roll in between. **Snap shortcut:** if `dt > 0.1 s`
(a stall), jump straight to target with zero velocity instead of integrating (src:
`visemeSpring.ts:41`). This per-shape-tau detail is what makes the mouth feel organic rather
than rubbery — jaw snaps, lips round lazily.

## Why this is worth promoting

- Deterministic, offline-capable, **no dependency on server-side phoneme timing** — works with
  any TTS that returns an audio URL.
- The whole thing is ~700 lines of pure TS/Swift logic, already cross-platform (TS port +
  Swift original both exist).
- Per-shape spring tuning + lookahead + mobile-Safari duration fallback are the kind of details
  that take days to rediscover.

See `CONFLICTS.md` → this approach differs from however production currently times lip-sync
(production streams `tts_ready` audioUrl via SSE; timing source for visemes is unconfirmed).
