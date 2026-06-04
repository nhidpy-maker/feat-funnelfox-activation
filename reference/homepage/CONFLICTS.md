# CONFLICTS — homepage vs. production SoT

Nơi tài liệu này **lệch** với source of truth production
(`contracts/api/openapi.yaml`, `contracts/design/tokens.json`, các feature spec đã harvest).
Format: **Reference nói X / Production nói Y → PM quyết.** Không có gì ở đây là bug cần sửa — chỉ
flag lại để không ai lỡ copy một giá trị reference vào contract, và để PM quyết cái gì (nếu có) nên
promote. So sánh ngày 2026-06-04 với `contracts/api/openapi.yaml`, `contracts/design/tokens.json`,
`features/ai-speaking/spec.md`, `features/onboarding/spec.md`.

---

## A. Cái lớn nhất — `API_INTEGRATION.md` mô tả một TẦNG API KHÁC

Cả doc reference lẫn contract production đều trỏ tới **cùng một host**
(`api-chatbot-ai-iip505.dev.aperogroup.ai`), nhưng dùng một **từ vựng endpoint hoàn toàn khác**.
Reference trông giống **service AI-core thô** (dạng OpenAI-Assistants + FastAPI); production trông
giống **tầng gateway/SDK** (`AperoServiceKitSwift`) mà app iOS thực sự gọi. Chúng là hai tầng của
cùng một backend, không phải cùng một surface.

> Tóm: **đừng nối dây `contracts/api/` từ path/shape của `API_INTEGRATION.md`.** Nhưng *ngữ nghĩa*
> mà reference ghi lại (phần toán chấm điểm, các dimension, logic swap) là lời giải thích tốt nhất
> cho ý nghĩa của contract production vốn rất cô đọng — xem `ai-core-api.md`.

| Vấn đề | Reference (`API_INTEGRATION.md`) | Production (`openapi.yaml`) |
|---|---|---|
| Tạo conversation | `POST /threads` (body rỗng) | `POST /conversations` `{lessonId, title, source:LP\|EXPLORE}` |
| Gửi một lượt | `POST /threads/{id}/runs` `{assistant_id:"english_tutor", stream, metadata.lessonRef}` | `POST /learning/session/{conversationId}` `{message, audioUrl}` |
| Thêm tin nhắn user | `POST /threads/{id}/messages` riêng `{role,content}` | gộp vào body của session-turn (`message`); `GET /conversations/{id}/messages` là transcript chỉ đọc |
| SSE events | `thread.message.created/delta`, `thread.run.completed` (mang `metadata.lesson_turn_result`) | `stream_chunk`, `lesson_turn`, `tts_ready`, `tts_error/timeout`, `stream_end`, `error` |
| TTS | **không** — chỉ animation `npcLines`, không audio trong stream | **`tts_ready`** SSE event với `audioUrl` từ CDN |
| List/detail quiz | không — `selectedQuizIds` điều khiển client trực tiếp | `GET …/quizzes` + `GET …/quizzes/{quizId}` (**fetch detail BẮT ĐẦU timer cho từng quiz**) |
| Eval quiz | `POST /v1/scoring/quiz` `{thread_id, quiz_id, user_answer}` (snake_case) | `POST /learning/session/{conversationId}/quiz-eval` `{quizId, userAnswer}` (camelCase, id trong path) |
| Chấm điểm bài học | `POST /v1/scoring/lesson` — **client upload toàn bộ `transcript[]` + `quiz_results[]`** | `POST /learning/session/{conversationId}/score` — **không body; server đã giữ sẵn transcript** |
| Overall profile | `POST /v1/scoring/overall` `{user_id, native_language}` | `POST /learning/session/overall` (không body; user lấy từ token) |
| Chấm audio độc lập | `POST /v1/scoring/audio` (Gemini 2.5 Flash) | **không có endpoint độc lập** (phát âm gộp vào điểm session) |
| Sinh learning-path | `POST /v1/learning-path/generate` (body snake_case) | `POST /learning/onboarding` (schema `OnboardingRequest`) |
| Bài kế tiếp thích ứng | `POST /v1/learning-path/next-lesson` → `{lessonDetail, swapped, swapReason}` | **không có endpoint swap thích ứng riêng** (`/learning/current-lesson`, `/learning/lessons/{id}`) |
| Key kết quả timeout | `selectedQuizIds` (camelCase) | `selected_quiz_ids` (snake_case) |
| Envelope lỗi | hỗn hợp: OpenAI `{error:{message,type,param,code}}` cho `/threads*`; FastAPI `{detail}` cho `/v1/*` | một `{statusCode, message, errorCode, timestamp, path, correlationId}` thống nhất với code `ERRxxx` |
| Auth headers | header tracking tuỳ chọn (`app-name`/`x-api-bundleid`/`correlation-id`); **không có signature** | bộ ba **signature** RSA `x-api-signature`/`x-api-timestamp`/`x-api-bundleid` (do SDK dựng) |

**→ PM quyết** cách xử lý doc AI-core. Nó *không* phải host sai/legacy như prototype `web-mascot`
— nó bám một backend live. Cách đọc thực tế: contract production là gateway mà app nói chuyện, còn
`API_INTEGRATION.md` là service nền dưới. Giữ reference làm **bộ giải thích ngữ nghĩa** đằng sau
contract; giữ contract làm **surface ràng buộc**.

### A.1 Một điểm thực sự ĐỒNG THUẬN — URL auth login
Base reference `…/api` + path `/v1/auth/login` và base production `…/api/v1` + path `/auth/login`
**resolve về cùng một URL** (`…/api/v1/auth/login`), cả hai với body `{deviceId}` trả về
`{accessToken, refreshToken, user}`. Mô hình device-login → JWT (access+refresh),
refresh-khi-`ERR108` là **dùng chung**. (Refresh của reference gửi `{refreshToken}` trong body;
production lưu ý client thực sự gửi nó dưới dạng `Authorization: Bearer` — chính là điểm lệch mà
contract đã flag.)

### A.2 Các ứng viên promote từ doc AI-core (chi tiết trong `ai-core-api.md`)
- **Chấm phát âm độc lập** (`/v1/scoring/audio`, Gemini, trả `D1a/D1b/D1c` + transcription) —
  production không có tương đương ad-hoc. **Gap cần đóng** nếu một feature cần.
- **Engine swap bài thích ứng + `swapReason`** — heuristic `<60 qua 2+ bài` / `dim <40` và chuỗi
  lý do hiển thị cho người dùng. Production lộ ra lessons nhưng không có logic này.
- **Bản thân ngữ nghĩa chấm điểm** — `LScore = .25V+.25P+.5M`, D1=0-khi-không-audio, cơ chế
  phạt-quiz-theo-lỗi-hội-thoại, chốt chặn pace `lwRequired>18`. Những thứ này giải thích contract
  điểm số production và an toàn để gấp vào feature spec dưới dạng *tài liệu*.

---

## B. Màu brand marketing: blue vs indigo của app — **xung đột thật**

- **Reference nói:** brand website là một **dải blue** — `--blue #1D9BF5` (`#1A90E5`/`#98D3FD`),
  component ở `#3EA5EF`. (src: `Homepage-juan.html` `:root` L19;
  `ui_kits/components.jsx` `COLORS.primary #3EA5EF`)
- **Production nói:** brand của `tokens.json` là **dải indigo Tailwind** — `primary500 #6366F1`
  (== AccentColor), nền `#FFFFFF`.
- **Sắc thái:** blue của website **không** tuỳ tiện — nó khớp các blue *component* của production
  (`nextLesson.title #1D94E7`, `quiz.progressActive/micIdle #3EA5EF`) và stack quiz navy tối. Vậy
  site marketing chọn blue *accent/quiz* của app làm brand chính, còn brand *hệ thống* của app là
  indigo.
- **→ PM quyết** blue/indigo nào là "the brand" cho nhất quán xuyên surface. **Font đồng thuận**
  (Bricolage Grotesque ở cả hai) và **dải radius đồng thuận** (8/12/16/20/24) — chỉ tông brand và
  nền (`#F1F5FD` vs `#FFFFFF`) lệch nhau.

## C. Cách framing "IELTS band" vs CEFR + điểm 6-D 0–100 — **xung đột cách framing**

- **Reference nói:** trang landing bán một **IELTS band** ("Know the band you'd actually score" →
  số animation **7.5**; "Six dimensions. One combined band"). (src: `Homepage-juan.html`
  L989–1055)
- **Production nói:** chấm điểm là **level CEFR + sáu dimension 0–100 (D1–D6) + `LScore`** —
  không hề có IELTS band ở bất cứ đâu trong `contracts/` hay doc chấm điểm.
- **→ PM quyết** liệu cách framing marketing theo IELTS band là lựa chọn định vị cố ý hay cần
  reconcile với mô hình CEFR/0–100 thật trước khi launch. (Các số demo marketing
  `20/50/100/70/70/70` và màu theo từng thanh là trang trí, không phải palette sản phẩm.)

## D. Tên mascot không nhất quán giữa các nguồn — **nhỏ / mang tính thông tin**

- **Reference nói:** trang marketing đặt tên mascot là **"Jamie"** ("Practice with Jamie").
- **Các nguồn khác:** system prompt của prototype `web-mascot` đặt tên nó là **"Reed"**; các spec
  production (`ai-speaking`, `scenario-detail`, `quizz-practice`, `splash`) chỉ nói **"mascot"** —
  không có tên canonical.
- **→ PM quyết** tên canonical của mascot trước khi nó ship trong marketing + app + prompt.

## E. Nguồn của talk-timer — **nhỏ**

- **Reference nói:** lesson detail trả về một field phẳng **`timeTalk: 300`, `timeQuiz: 120`** theo
  từng bài. (src: `API_INTEGRATION.md` §11–12)
- **Production nói:** talk timer được **scale theo CEFR** phía client — `talkDurationInSec` A1/A2
  300s, B1/B2 420s, C1/C2 600s. (src: `features/ai-speaking/spec.md`)
- **→ PM quyết** field `timeTalk` theo từng bài hay bảng CEFR là nguồn chính khi chúng lệch nhau
  (vd một bài B2: 300 từ field vs 420 từ bảng).

---

### Những điểm ĐỒNG THUẬN (không cần làm gì)
- **Host** giống nhau (`api-chatbot-ai-iip505.dev.aperogroup.ai`) — và URL auth login resolve giống
  hệt (§A.1).
- Mô hình auth **device-login → JWT (access+refresh), refresh-khi-lỗi**.
- Từ vựng chấm điểm **sáu dimension D1–D6 + V/P/M/L**, level CEFR, loại quiz MCQ/READ_ALOUD/
  SENTENCE_BUILD, hình dạng vocab/cụm từ song ngữ — tất cả nhất quán với contract.
- **Font** Bricolage Grotesque và **dải radius** (8/12/16/20/24) khớp `tokens.json`.
- Đổ bóng nút inset nhiều lớp dùng chung giữa website và snapshot `ui_kits` của iOS.
