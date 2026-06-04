# Backend endpoints, TTS & công cụ content-ops

Prototype này gọi gì và gọi thế nào, cộng với pipeline content Google-Sheet → CMS. **Mọi host /
shape ở đây đều là của riêng prototype — xem `CONFLICTS.md` để biết chúng phân kỳ thế nào so với
SoT production (`contracts/api/openapi.yaml`).**

## LLM + TTS (đường dẫn `/api/chat` live)

- **Apero-LLM** (chat completions): `POST http://45.78.203.38:8003/v1/chat/completions`
  (src: `api/chat/route.ts:15`). Model `Apero-LLM`, `temperature 0.7`, `max_tokens 80`. Auth:
  `Authorization: Bearer ${APERO_API_KEY}` (default `token-abc123`). Proxy ở server vì
  nó là **HTTP** thuần (browser sẽ chặn). Stateless — client gửi full lịch sử `messages[]`
  mỗi lượt.
  - **System prompt**: `"You are Reed, a friendly English tutor for kids. Reply in 1-2 short,
    simple sentences."` (src: `api/chat/route.ts:22`).
  - Reply parse từ shape OpenAI `choices[0].message.content`.
- **Inhouse TTS**: `POST https://ai-wrapper-service.dev.aperogroup.ai/api/v5/tts`
  (src: `api/chat/route.ts:19`). Body `{ input, refAudio: 'uploads/grateful_soft_father.mp3' }`
  (một giọng tham chiếu cố định), trả về `data.url` → một MP3 URL. Không có header auth.
- Response cho client: `{ reply, audioUrl, schedule }` trong đó `schedule` là track
  word/viseme tổng hợp (xem `mascot-lipsync.md`).
- `app/api/tts/route.ts` — TTS + schedule giống vậy, không có LLM (dùng cho panel dev).
- `app/api/audio/route.ts` — CORS proxy cho fallback MP3.

## Backend tutor mồ côi (`/api/tutor/threads/*`)

Một proxy **theo dạng OpenAI Assistants** (`threads` → `messages` → `runs`, SSE trên runs) tới một
backend `AI Core English Tutor` qua `lib/tutor.ts` (env `TUTOR_API_BASE`, `TUTOR_API_TOKEN`,
`TUTOR_APP_NAME=english-tutor-web`, `TUTOR_BUNDLE_ID=com.apero.englishtutor`; header thêm
`app-name` + `x-api-bundleid`). **Không có code client nào gọi các route này** — trông như một
thử nghiệm thay thế đã bỏ. Đề cập chủ yếu để không bị nhầm là backend thật.

## Công cụ content-ops (cây tri thức scenario)

Prototype gồm một pipeline content nhỏ để dựng catalog scenario từ một Google
Sheet và đính kèm ảnh backdrop được sinh ra — hữu ích như tham khảo về **quy trình** cho content ops.

- **`lib/knowledgeTree.ts`** — hardcode **2 context → 8 topic → 26 scenario** (Work + Daily
  Life), VD `scenario.001` "Tech company HR phone screen". Comment ghi rõ chủ đích thiết kế:
  **26 scenario × 6 cấp CEFR = 156 lesson** ở production; cây chỉ mang cấu trúc ở
  mức scenario. ID là local (`scenario.NNN`, hoặc `sheet.sc.<slug>` khi nạp từ sheet).
- **`POST /api/sheet`** (src: `api/sheet/route.ts`) — đọc một Google Sheet qua **Sheets API
  có xác thực** (file OAuth token tại `GOOGLE_OAUTH_TOKEN_PATH`, nên sheet riêng tư cũng dùng được),
  cho trước số cột 1-indexed cho context/topic/scenario(+detail/image). Phân giải tab theo GID,
  dedupe theo tên giữ nguyên thứ tự (lần xuất hiện đầu thắng với image/detail), dựng `Context[]`.
- **`POST /api/upload-cms`** (src: `api/upload-cms/route.ts`) — upload multipart tới **Strapi**
  (`APERO_CMS_UPLOAD_URL`, default `https://cms.aperogroup.ai/api/upload`, bearer
  `APERO_CMS_TOKEN`, folder id `1609`), rồi ghi public URL kết quả trở lại
  các hàng sheet khớp (cả ~6 hàng CEFR của scenario đó), tự mở rộng grid nếu cột image
  vượt quá chiều rộng sheet. Trả về URL kể cả khi ghi ngược vào sheet thất bại (để một upload
  không bao giờ bị bỏ rơi).
- **`POST /api/generate-image`** (src: `api/generate-image/route.ts`) — **Gemini "Nano Banana"**
  (`gemini-2.5-flash-image-preview`, env `GEMINI_API_KEY`) → trả về byte ảnh thô để
  frontend bọc vào một `File` và tái dùng luồng upload S3/CMS. Quy tắc prompt backdrop
  nằm trong `backdrop-spec.md`.

**Gotcha chung** của ba route này: chúng trả về **HTTP 200 + JSON `{error}`** khi
thất bại, vì Cloudflare viết lại 5xx upstream thành HTML có brand và làm hỏng client JSON.

## Các env var thấy được

`APERO_API_KEY` · `TUTOR_API_BASE` / `TUTOR_API_TOKEN` / `TUTOR_APP_NAME` / `TUTOR_BUNDLE_ID` ·
`GOOGLE_OAUTH_TOKEN_PATH` / `GOOGLE_SHEET_ID` / `GOOGLE_SHEET_GID` · `APERO_CMS_UPLOAD_URL` /
`APERO_CMS_TOKEN` / `APERO_CMS_FOLDER_ID` · `GEMINI_API_KEY` / `GEMINI_IMAGE_MODEL`.
