# web-mascot — English Tutor Inhouse (Web)

> **Chỉ để tham khảo.** Thu thập ngày 2026-06-04 từ `~/english-app-web` (git: `Apero-Vibecode`,
> branch `main`). Đây là knowhow R&D / prototype, **không phải** hợp đồng production. Đọc
> `CONFLICTS.md` trước khi đưa bất cứ thứ gì vào `contracts/` hay `features/`.

## Nó là gì

Một **prototype web Next.js 16** port luồng tutor tiếng Anh speech-to-speech "Inhouse" của app
iOS sang trình duyệt, với mặt tiền là một **mascot 3D nhép miệng (lip-sync) khi nói**. Đây là
sân chơi cho công nghệ mascot (lip-sync, cử chỉ, AR face/body tracking) và cho bộ công cụ
content ops (scenario sheet → pipeline ảnh CMS), không phải app phát hành.

Luồng nó hiện thực end-to-end:

```
hold mic → Web Speech API STT → POST /api/chat
  → Apero-LLM reply → Inhouse TTS → MP3 URL + lịch word/viseme tổng hợp
  → play audio + drive blendshapes của mascot từng frame (CMU dict → ARPABET visemes
    → coarticulation → critically-damped springs)
  → hiện reply từng từ một
```

## Trạng thái

**Prototype / thử nghiệm.** Một dev duy nhất (`Languoso SoT`), commit cuối cuối tháng 5/2026. Đây
là một bản *port* từ prototype iOS trước đó (`~/english-app-prototype/EnglishMascot/*.swift`) —
các file lip-sync, lesson và viseme đều ghi rõ "Port of X.swift". Một số tab (AR Mirror, AR Body)
và route (tutor threads, image-gen, sheet sync) là công cụ dev / thử nghiệm, không phải một sản
phẩm liền mạch. Không có test. README hướng tới deploy lên Vercel.

## Tech stack

- **Next.js 16.2.5** (App Router, RSC + `'use client'`), **React 19**, **TypeScript 5**, **Tailwind 4**.
- **Three.js 0.184** + **@react-three/fiber 9** + **@react-three/drei 10** — mascot 3D, glTF/Draco.
- **@mediapipe/tasks-vision 0.10** — Face Landmarker (AR Mirror) + Pose Landmarker (AR Body), WASM/GPU.
- **@google/genai 2** — sinh ảnh Gemini "Nano Banana" (`gemini-2.5-flash-image-preview`).
- **googleapis 171** — đọc/ghi Google Sheets có xác thực cho cây tri thức scenario.
- **CMU Pronouncing Dictionary** chạy server-side (`server/cmudict.txt`, 134k từ, ~3.5 MB) để lấy phoneme.

> ⚠️ `AGENTS.md` cảnh báo đây là một bản Next.js *đã sửa đổi* với breaking change — "đọc
> `node_modules/next/dist/docs/` trước khi viết code." Hãy coi các pattern đặc thù của Next ở đây
> là không chuẩn.

## Bản đồ các phần đáng chú ý

| Khu vực | Files | Ghi chú |
|---|---|---|
| **Lip-sync pipeline** (phần đắt giá nhất) | `lib/viseme.ts`, `lib/coart.ts`, `lib/visemeSpring.ts`, `lib/cmudict.ts` | Bản port TS từ iOS `Viseme.swift` / `VisemeSpring.swift`. Xem `mascot-lipsync.md`. |
| **Vòng driver viseme** | `app/page.tsx` (`startVisemeDriver`) | Vòng rAF, audio.currentTime + lookahead, fallback cho mobile Safari. |
| **Điều phối chat** | `app/api/chat/route.ts` | Apero-LLM + Inhouse TTS + lịch tổng hợp. Xem `backend-and-content-ops.md`. |
| **Mascot 3D** | `components/Mascot.tsx` (~2800 dòng) | Blendshapes, rig 3 điểm, cử chỉ, beat-sync, breathing. Xem `mascot-rendering-and-animation.md`. |
| **AR tracking** | `components/ARMirror.tsx`, `components/ARBody.tsx` | MediaPipe face → blendshapes; pose → bones. Thử nghiệm. |
| **Chuẩn bị asset** | `scripts/bake_mixamo_anims*.py`, `rebind_and_export*.py`, `export_mascot_usdz.py` | Blender + Rokoko → GLB (ARKit blendshapes, Draco) + USDZ cho iOS. |
| **Content ops** | `app/api/sheet/route.ts`, `app/api/upload-cms/route.ts`, `app/api/generate-image/route.ts`, `lib/knowledgeTree.ts` | Google Sheet → cây scenario → Strapi CMS + backdrop Gemini. |
| **Specs (cho designer)** | `backdrop-spec.md`, `hand-gesture.md` | Cách tạo backdrop + rig ngón tay V12. |
| **Backend thay thế (gần như không dùng)** | `app/api/tutor/threads/*` | Proxy API tutor theo dạng OpenAI Assistants. Xem conflicts. |

## Các ghi chú trong thư mục này

- `architecture.md` — luồng, state machine, hai backend LLM song song.
- `mascot-lipsync.md` — **viên ngọc quý**: pipeline CMU→ARPABET→viseme→coarticulation→spring.
- `mascot-rendering-and-animation.md` — rig 3D, cử chỉ, beat-sync, AR tracking, pipeline asset Blender.
- `backend-and-content-ops.md` — endpoint/shape API, TTS, công cụ Google-Sheet/CMS/image-gen.
- `CONFLICTS.md` — **đọc cái này** — chỗ prototype này bất đồng với SoT production.
