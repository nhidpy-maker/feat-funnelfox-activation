# Architecture — luồng, state machine, backends

Ghi chú tham khảo về cách prototype web được đấu nối. (đường dẫn src tương đối so với `~/english-app-web`.)

## Client state machine

`app/page.tsx` chạy một state machine 4 trạng thái: `idle → recording → thinking → speaking → idle`
(src: `app/page.tsx:51`). Một `<main>` với ba tab: **Chat** (luồng thật), **AR
Mirror**, **AR Body** (cả hai đều là thử nghiệm dev, import động — Three.js + MediaPipe
WASM cần trình duyệt, nên đặt `ssr: false`).

Mẫu thiết kế đáng giữ: **mirror React state vào refs** để vòng `useFrame` của Three.js
và vòng driver viseme rAF có thể đọc giá trị live *mà không cần remount
`<Canvas>`* mỗi lần đổi state. `appState`, `demoMode`, `emotion`, hand/arm pose đều
có một shadow `useEffect(() => { ref.current = state })` (src: `app/page.tsx:78-105`). Mascot
đọc refs, không bao giờ đọc các prop hay thay đổi.

## Pipeline một lượt (Inhouse / tab chat)

1. `HoldToTalk` (`components/HoldToTalk.tsx`) — nhấn giữ mic, Web Speech API STT,
   `continuous + interimResults`. Khi thả ra vẫn tiếp tục thu trong **500 ms đuôi** để
   từ cuối không bị cắt cụt, rồi mới phát transcript cuối cùng (src: `HoldToTalk.tsx:131-145`).
   Tự khởi động lại nhận diện `onend` khi vẫn còn giữ (Chrome dừng sau khi im lặng).
2. `sendTurn(text)` (src: `app/page.tsx:269`) — thêm `{role:'user'}` vào mảng `messages[]`
   không trạng thái, POST toàn bộ mảng tới `/api/chat`, bật stopwatch ms ("thinking…").
3. Server trả về `{ reply, audioUrl, schedule }`. Client tải MP3 (`<Audio>`,
   `crossOrigin=anonymous`), có **fallback CORS-proxy**: nếu tải trực tiếp lỗi, thử lại qua
   `/api/audio?url=…` (src: `app/page.tsx:338-342`).
4. Khi `loadedmetadata` → `setAppState('speaking')`, bắt đầu hiện từ (320 ms/từ) và
   **driver viseme** (`startVisemeDriver`, xem `mascot-lipsync.md`), rồi `audio.play()`.
5. `audio.onended` → snap phần hiện về full text, hủy rAF, đưa miệng nhẹ nhàng về im lặng.

## Hai backend LLM song song (quan trọng — chúng không khớp nhau)

Repo mang **hai backend tutor không liên quan**; chỉ cái đầu được đấu vào UI:

| | `/api/chat` (live) | `/api/tutor/threads/*` (mồ côi) |
|---|---|---|
| Shape | OpenAI **chat-completions** (`messages[]`, stateless, gửi full history mỗi lượt) | OpenAI **Assistants** (threads / messages / runs, server-stateful) |
| Host | `http://45.78.203.38:8003/v1/chat/completions` (Apero-LLM) | env `TUTOR_API_BASE` (`AI Core English Tutor`) |
| Auth | static bearer `APERO_API_KEY` (default `token-abc123`) | bearer `TUTOR_API_TOKEN` + header `app-name` + `x-api-bundleid` |
| Streaming | không (một JSON reply) | có — SSE passthrough trên `runs` khi `stream:true` (src: `runs/route.ts:23`) |
| UI dùng không? | **có** | **không** — không tìm thấy client gọi; trông như đã bỏ / thử nghiệm |

Cả hai đều khác sâu sắc so với backend production SoT — xem `CONFLICTS.md`.

## Server routes (`app/api/*`)

- `chat/route.ts` — Apero-LLM → Inhouse TTS → lịch tổng hợp (đường dẫn live).
- `tts/route.ts` — chỉ TTS (không LLM); dùng bởi panel dev `backdrop-test` để drive
  lip-sync cho một câu cố định khi test cử chỉ/cảm xúc.
- `audio/route.ts` — CORS proxy cho MP3 (fallback khi tải cross-origin trực tiếp lỗi).
- `tutor/threads/*` — proxy kiểu Assistants (mồ côi, xem trên).
- `sheet`, `upload-cms`, `generate-image` — công cụ content-ops (xem `backend-and-content-ops.md`).

**Gotcha xuyên suốt đáng giữ:** các route content-ops cố ý trả về **HTTP 200
với body JSON `{error}`** thay vì 4xx/5xx, vì **Cloudflare thay thế 5xx upstream
bằng trang HTML có brand của chính nó**, sẽ làm hỏng client JSON. (src:
`generate-image/route.ts:78`, `sheet/route.ts:103`, `upload-cms/route.ts:156`.)

## Lessons

`lib/lessons.ts` — mỗi lesson tự chọn model mascot, backdrop, gradient, màu rim-light,
yaw của model, và **voice backend** (`inhouse` = pipeline STT→LLM→TTS; `browser` = MP3 tĩnh hoặc
`speechSynthesis`). Chỉ có 2 lesson được định nghĩa (Inhouse, Food). Port từ iOS `Lesson.swift`.
