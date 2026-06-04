# Mascot rendering, animation, AR tracking & asset pipeline

Techniques from the 3D mascot (`components/Mascot.tsx`, ~2800 lines), the AR experiments, and
the Blender asset-prep scripts. Mostly a port/extension of the iOS `MascotScene` /
`MascotModel`. All experimental, but the techniques are reusable.

## A. Rendering & per-frame animation (`components/Mascot.tsx`)

**Blendshape application** — a `BLEND_MAP` lookup (src: Mascot.tsx:41) maps ARKit shape names
to the 13 viseme weights; iterates every mesh's `morphTargetDictionary` / `morphTargetInfluences`
each frame. Missing shape keys are silently skipped, so rigs with partial coverage still work.
When AR provides live blendshapes, **all unmapped shapes are zeroed** to stop stale viseme
bleed-through (src: Mascot.tsx:2274).

**Three-point lighting rig** (src: Mascot.tsx:2801) — warm KEY front-left `(1.0,0.92,0.82)`,
cool FILL opposite `(0.78,0.88,1.0)`, lesson-tinted RIM behind/above for silhouette pop, on top
of a studio HDRI environment (so PBR metalness/roughness materials don't read flat-dark). The
backdrop-authoring spec is tuned to match this rig (warm top-front, no under-lighting).

**Procedural skin/lip-pink pass** (src: Mascot.tsx:67) — for head-only models with no baked
texture, paints a 1024² canvas texture: peach base + radial lip-pink gradient at UV-y≈0.37 +
eye-socket shading; teeth tinted near-white via a separate material. Mirrors iOS
`applySkinTextureSubstitute`. **Skipped for full-body GLBs** (`isHead:false`) so it doesn't wipe
baked PBR materials.

**Idle life** so the mascot is never static:
- Spine breathing — ±0.015 rad tilt + ±1.2% chest scale at ~0.25 Hz (src: Mascot.tsx:1112).
- Pelvis weight-shift ±0.6° at ~0.15 Hz; head micro-sway yaw ±2°/pitch ±1° (src: Mascot.tsx:1692).
- **Eye saccades** — new random gaze target every 1–3 s, low-pass smoothed, mapped to ARKit
  `eyeLook*` morphs (src: Mascot.tsx:2246). Disabled when AR Mirror owns the eyes.
- **Smile sequence** — a 10 s, 7-keyframe evolving-smile loop with smoothstep easing, plus
  random "smile pulses" every 10–20 s (src: Mascot.tsx:2631) — avoids a frozen grin.

**Gesture / pose system:**
- **One-shot gesture queue** — parent sets `pendingGestureRef.current = 'hello'|'bye'|'laugh'`;
  the mascot picks it up on the next frame and clears it (only when idle). Auto-fires `hello`
  once per page load, `bye` on clear-chat (src: page.tsx:165, 456).
- **Hand poses** — 9 finger presets (fist/point/thumbsUp/peace/ok/one/two/three/heart) as
  3-segment curl values per finger; ease in/out + pose-to-pose crossover (src: Mascot.tsx:186,
  2143). `count123` raises the arm and counts "one/two/three" with synced finger poses + speech.
- **Arm gestures via world-space deltas** — `bone.quaternion = parentWorldInv·(worldDelta·restWorld)`
  (src: Mascot.tsx:2035). World deltas are symmetric L/R even though each clavicle's local frame
  differs; this is the only stable frame for mirrored arm poses.

**Beat gestures synced to TTS words** (src: Mascot.tsx:1716) — reads the same
`WordScheduleEntry[]` schedule + `audio.currentTime`, fires a small forearm flick on **every 3rd
word**, alternating L/R, with a 0.22 s sin envelope. Re-uses the lip-sync schedule for body
emphasis — cheap, effective.

**Critical update ordering** (src: Mascot.tsx ~2511) — procedural writes first (idle, lean,
legs, posture, head, arm gestures), then **`mixer.update()` last** (Mixamo clips override only
their whitelisted bones), then **finger curl last of all** so curls always win. The
`AnimationMixer` is built **lazily on first demo-mode use**, never at mount, to avoid
pre-registering property bindings that fight procedural bone writes (src: Mascot.tsx:1265).

## B. AR Mirror — face → blendshapes (`components/ARMirror.tsx`, experimental)

Webcam → MediaPipe **FaceLandmarker** (GPU, `runningMode:VIDEO`, `outputFaceBlendshapes` +
`outputFacialTransformationMatrixes`). MediaPipe emits **ARKit-standard** blendshape names, so
the mapping to the mascot is **direct by name** (skip `_neutral`); writes straight into
`arBlendshapesRef` (src: ARMirror.tsx:129). Head pose: decompose the 4×4 transform matrix to
Euler `YXZ`, with **empirically-determined per-axis sign flips** (negate yaw/pitch/roll for
mirror feel, verified 2026-05-11) and amplitude clamps. Gotchas: re-process guard on
`video.currentTime` to skip duplicate frames; on face-lost set neutral `{}` so the mascot falls
back to idle.

## C. AR Body — pose → bones (`components/ARBody.tsx`, experimental)

Webcam → MediaPipe **PoseLandmarker** (lite, 33 landmarks, `worldLandmarks`). Uses
**calibration-relative retargeting**: user taps "Calibrate" in a neutral pose, then each frame
applies `(currentDirection − calibratedDirection)` as a delta rotation per bone — sidesteps
absolute coordinate-frame conversion entirely. `aimBone` computes a segment's world direction
from two joints (shoulder→elbow, elbow→wrist, ears→nose), converts the delta to parent-local
(`parentWorld⁻¹·delta·parentWorld`), and slerps it in (src: ARBody.tsx:506). X is negated for a
literal mirror feel (changed from "dance-partner" feel on 2026-05-11).

## D. Asset-prep pipeline (Blender + Python, `scripts/*.py`)

How the GLBs in `public/` are produced. Pipeline: **Mixamo FBX animations → Rokoko retarget onto
the mascot rig → bake to NLA tracks → auto-weight skin → export GLB with ARKit blendshapes +
Draco**, plus a separate **USDZ export for iOS**.

- `bake_mixamo_anims.py` (arkit8 / head) & `bake_mixamo_anims_arkit12.py` (arkit12 / full-body +
  fingers): import each Mixamo FBX, set Rokoko source/target armatures, `build_bone_list()` +
  `retarget_animation()`, rename the result action with `use_fake_user`, push to an NLA track per
  clip (Walking/Waving/turns/etc.).
- **Rest-pose binding timing** (the key gotcha): set armature `pose_position = 'REST'` *after* all
  NLA baking but *before* auto-weight, so the skin binds to the true T-pose (not frame 1 of the
  Walking clip); flip back to `'POSE'` before export so the NLA strips actually evaluate.
- **Blender 5.x shim** — a proxy reinstates the removed `Action.fcurves` API (and the
  `action_group`→`group_name` kwarg rename) so the older Rokoko addon still runs (src:
  bake_mixamo_anims.py:39).
- Export: `export_animation_mode="NLA_TRACKS"` (each clip a separate glTF animation),
  `export_morph=True` (ARKit blendshapes), Draco level 6. Three.js GLTFLoader auto-detects Draco.
- `export_mascot_usdz.py` — iOS variant: unpack packed textures to /tmp (USD exporter can't read
  packed images), attach eyes/teeth/tongue via **skinning** not bone-parenting (Blender's USD
  exporter makes private skeletons for bone-parented meshes, breaking iOS), and
  `export_animation=False` (iOS drives the rig procedurally).
- `rebind_and_export*.py` — re-skin a non-Mixamo body model; `inspect_*.py` — diagnostics
  (shape keys, fingers, legs, extents).

## E. Designer-facing specs (checked into the repo)

- **`backdrop-spec.md`** — how to author/generate per-scenario backdrop PNGs (1080×1920, top 78%
  scene, bottom 22% masked out, stylised 3D-cartoon, warm top-front light to match the rig, no
  people/text/faces, empty center column for the mascot silhouette). Includes a ready-to-use
  Midjourney/SDXL prompt template and a per-scenario color brief tied to `lesson.backdropGradient`.
  **Reusable for production scenario backgrounds.**
- **`hand-gesture.md`** — the V12 mascot finger-rig spec: 15 bones/hand (5 chains × 3), exact bone
  names (`L_HandIndex1..3` etc.), placement at anatomical joints, **local +X = curl axis**,
  weighting via automatic weights, ≥2 edge loops per finger segment, glTF export settings. This is
  the rig the hand-pose code in `Mascot.tsx` depends on.
