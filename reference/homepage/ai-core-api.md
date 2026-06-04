# AI-core English Tutor API — knowhow đáng giữ

> Nguồn: `API_INTEGRATION.md` (gốc của `~/Languoso homepage`). File này ghi lại **backend AI-core
> thô** — chatbot dạy bài + chấm điểm + sinh learning-path. `contracts/api/openapi.yaml`
> production mô tả một **tầng khác (gateway/SDK)** trên cái có vẻ là cùng service; *từ vựng
> endpoint khác nhau* (xem `CONFLICTS.md`). Phần vàng ở đây là **ngữ nghĩa** mà contract chỉ tóm
> tắt: phần toán chấm điểm, 6 dimension, engine swap thích ứng, và các hành vi hội thoại. Hãy nắm
> *ý tưởng*, không phải URL.

Host trong doc: `https://api-chatbot-ai-iip505.dev.aperogroup.ai/api` (cùng host với production,
khác path). Swagger: `…/api/docs`.

---

## 1. Vòng đời bài học (khái niệm — tên khác production)

```
create thread → create run (opening) → chat loop (turns) → all missions done OR timeout
  → quiz phase (1 by 1) → lesson scoring → (every N) overall profile
```

Mỗi lượt trả về một object **`lesson_turn_result`** — trái tim của contract hội thoại
(src: `API_INTEGRATION.md` §4.4):

| Field | Ý nghĩa |
|---|---|
| `correction` | sửa grammar/vocab cho tin nhắn cuối của user (hoặc `null`) |
| `botText` | text trả lời của NPC |
| `hint` | một gợi ý cách diễn đạt cho user |
| `npcLines[]` | **chỉ dẫn animation theo từng câu** — `{emotion, action, pace, emphasis[]}` (vd `friendly`/`nodding`/`normal`/`["experience"]`) |
| `situation` | mô tả cảnh (chỉ ở lượt đầu) |
| `displayMissions[]` | text mission hiển thị cho user (chỉ ở lượt đầu) |
| `flags.missionMoment` | true khi user đang ở điểm mà một mission *có thể* hoàn thành |
| `flags.justCompleted[]` | các ref mission hoàn thành trong lượt này |
| `flags.isFinished` | true khi mọi mission xong |
| `progress.{completed,total}` | bộ đếm mission |
| `selectedQuizIds[]` | các ref quiz cho phase quiz — chỉ có **khi `isFinished`** |

Schema biểu cảm của `npcLines` (emotion + action + pace + `emphasis` theo từng từ) là một contract
gọn, đẹp để điều khiển cử chỉ/nhấn lipsync của mascot dựa trên lượt LLM — đáng giữ làm mẫu kể cả
khi production đặt lipsync trong hạ tầng dùng chung `Core/MascotModel`.

### Hành vi "nudge" (khéo, không thấy ghi ở chỗ khác)

Nếu client gọi *create-run lần nữa mà không gửi tin nhắn user mới* (vd user im lặng ~5s), server
phát hiện tin nhắn cuối là từ assistant và **tự yêu cầu bot diễn đạt lại bằng một câu hỏi đơn giản,
mở hơn**. Không cần flag — xử lý im lặng nằm phía server. (src: §4 "Auto follow-up (nudge)")

---

## 2. Mô hình chấm điểm — công thức + 6 dimension

**Điểm bài học** (src: §7):

```
LScore = 0.25·VScore + 0.25·PScore + 0.50·MScore
```
- `VScore` mức dùng từ vựng, `PScore` mức dùng cụm từ, `MScore` mức hoàn thành mission (mỗi cái
  0–100). Hoàn thành mission chiếm nửa tổng điểm — task achievement chi phối.

**Sáu dimension D1–D6** (mỗi cái 0–100):
- **D1 Pronunciation & Fluency** — **đặt = 0 khi không có audio**. Sub-dimension:
  - `D1a` độ chính xác âm vị (từng âm riêng)
  - `D1b` prosody (nhịp điệu, trọng âm, ngữ điệu)
  - `D1c` độ trôi chảy (sự mượt mà, tốc độ)
- **D2** Vocabulary Range & Accuracy
- **D3** Grammar & Structure
- **D4** Communicative Competence
- **D5** Task Achievement
- **D6** Interaction & Discourse Management

Response chấm điểm còn mang `vocabScores`/`phraseScores`/`missionScores` (map theo từng item),
`weakestDim`/`weakestSubDim`, một `summary[]`, một `toptip` duy nhất, và **`topMistakes[]`** — *3*
cặp `{wrong, correct}` nghiêm trọng nhất trong hội thoại (rỗng nếu không có).

### Phạt quiz gắn với trí nhớ hội thoại (chỗ tinh tế)

Một quiz trả lời **đúng** vẫn có thể chấm **0.5 thay vì 1.0** nếu nó kiểm tra thứ mà người học
**đã làm sai trước đó trong hội thoại** — feedback ghi vd *"✅ Correct, but you made this mistake
during the conversation…"* (src: §6). Vậy chấm quiz **không stateless** — nó đọc bộ nhớ lỗi của hội
thoại. Đây là một product mechanic thật, không có trong contract.

Loại quiz: **`MCQ`** (đáp án = chỉ số option theo 0-based), **`READ_ALOUD`** (đáp án = URL audio,
chấm phát âm), **`SENTENCE_BUILD`** (đáp án = câu được dựng; chấm theo việc dùng đủ các từ +
grammar). Điểm một phần (0.5) cho "dùng đủ từ nhưng trượt grammar".

### Chấm điểm phát âm độc lập (Gemini 2.5 Flash)

`POST /v1/scoring/audio` nhận `{audio_url, reference_text, cefr_level?, native_language?}` và trả
`{asrScore, pronunciationDims{D1a,D1b,D1c,score}, transcription, feedback}` (src: §9). Nó **độc
lập** với lesson/quiz — một service tái dùng "chấm WAV này so với text này". Production **không có
tương đương độc lập** (phát âm được gộp vào điểm session) — **ứng viên promote** nếu sau này có
feature cần chấm phát âm ad-hoc.

---

## 3. Sinh learning-path — phần toán

`POST /v1/learning-path/generate` dựng một **path starter 30 bài** được cá nhân hoá từ profile
onboarding và trả về path + milestone + 3 bài đầu chi tiết đầy đủ (src: §11). Các phép suy đáng
chú ý:

- `totalLessonsJourney` — tổng hành trình ước tính tới CEFR mục tiêu, theo **khoảng cách level**
  (vd A1→B2 = 275). 30 bài trả về chỉ là batch starter (`totalLessonsToTarget`).
- `lwRequired = ceil(totalLessonsJourney / deadline_weeks)` — số bài/tuần cần thiết.
- `lessonsPerDay = ceil(lwRequired / study_days_per_week)`, tối thiểu 1.
- **Chốt chặn pace:** khi `lwRequired > 18`, response thêm một block `recommends` với phương án bền
  vững hơn: `recommends.durations = ceil(totalLessonsJourney / 18)` tuần, và một
  `recommends.targetLevel` vừa với deadline hiện tại ở mức Lw ≤ 18. Dưới 18, `recommends` là
  `null`. (Mức trần 18 bài/tuần này là hằng số "pace bền vững" trên thực tế.)
- `levelDistribution` — số bài theo từng level CEFR dưới dạng một **đường Gaussian nghiêng về phía
  mục tiêu**, định hình bởi `pace`: `aggressive` (đẩy mạnh về mục tiêu), `normal` (đỉnh ~65% qua
  band), `relaxed` (nhiều bài nền tảng hơn).
- `selectedContexts` — 2–5 context mà LLM chọn cho mục tiêu của user, sắp theo độ ưu tiên.
- **Đánh bóng mục tiêu (`target`):** input vô nghĩa / một ký tự → fallback về một mục tiêu dựa trên
  CEFR (vd "Reach B2 conversational fluency"); một mục tiêu non-English có nghĩa được **viết lại
  thành tiếng Anh gọn** (vd tiếng Việt "Phỏng vấn tiếng anh" → "Pass an English-speaking job
  interview").
- `checkpoints[]` — các thông điệp milestone ở những số bài cụ thể, type `phase_start` /
  `level_up` / `midpoint` / `final_stretch`. Quy tắc copy: **4–7 từ, tôn vinh sự tiếp xúc/tiến bộ,
  không bao giờ tuyên bố đã thành thạo.**

### Bài kế tiếp thích ứng (engine swap)

`POST /v1/learning-path/next-lesson` quyết định giữ bài kế tiếp đã lên kế hoạch hay swap nó
(src: §12). Logic swap phía server:
- Swap **chỉ khi yếu nhất quán**: `overallScore < 60` qua **2+ bài gần đây**, HOẶC một dimension cụ
  thể `< 40` lặp lại.
- Pattern vocab/cụm từ yếu được đọc từ **bộ nhớ hiệu suất tích luỹ** của user — client không
  truyền vào.
- Nếu không có phương án thay thế phù hợp, bài đã lên kế hoạch **luôn được giữ**.
- Trả về `{lessonDetail, swapped, swapReason}` — `swapReason` là lời giải thích đọc được cho người
  (vd *"User scored below 50 in the last 3 lessons — stepping back to reinforce A1 travel
  vocabulary…"*).

Engine thích ứng này + UX `swapReason` là **đáng promote** — contract production lộ ra
lessons/current-lesson nhưng không có endpoint riêng cho "swap thích ứng kèm lý do" (xem
`CONFLICTS.md`).

---

## 4. Các chi tiết tái dùng khác

- **Overall profile** (`/v1/scoring/overall`) gộp toàn bộ điểm bài đã lưu → `LScore`, trung bình
  theo từng dim, `weakestDim`/`strongestDim`, một `trend` theo từng dim, và một đoạn
  `overallFeedback` (khích lệ, thân thiện emoji, nêu tên dim mạnh nhất + yếu nhất kèm một bài drill
  cụ thể). User mới học bài đầu nhận một biến thể "welcome".
- **Timeout bài học** phân biệt `type: "lesson"` (server rồi chọn quiz theo tiến độ → trả
  `selectedQuizIds`) với `type: "quiz"`.
- **Hình dạng lỗi khác nhau theo service:** `/threads*` trả lỗi kiểu OpenAI
  `{error:{message,type,param,code}}`; `/v1/scoring/*` và `/v1/learning-path/*` trả lỗi kiểu
  FastAPI `{detail}` (string hoặc mảng validation). Phải xử lý cả hai. (Production hợp nhất chúng
  vào một envelope — xem `CONFLICTS.md`.)
- Các object vocab/cụm từ mang field song ngữ (`definitionTarget`/`definitionNative`,
  `meaningTarget`/`meaningNative`), IPA `phonetic`, và các URL audio có thể null — hình dạng khớp
  sát với `LessonDetail` của production.
