# Feature: AI Speaking

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.ai-speaking`
> Discord channel: **#feat-ai-speaking**
> PM sở hữu file này. Digest agent có thể bổ sung/điều chỉnh từ các quyết định chat trong
> #feat-ai-speaking; mọi thay đổi đều qua PR bạn duyệt.
> _Phần thân bên dưới được reverse-engineer từ `Presentation/Main/AISpeaking/Speaking/*` (src: IIP505)._

## Mục đích
Phần **roleplay trực tiếp, điều khiển bằng giọng nói** là trái tim của một lesson: người dùng
giữ mic để nói với một AI **mascot**, thấy transcript trực tiếp của mình cùng câu trả lời stream
của mascot (text + TTS), và làm tới các "missions" của lesson cho đến khi đồng hồ nói hết giờ hoặc
server kết thúc session. Sau đó chuyển tiếp sang Quiz.

## Trong phạm vi
- Tạo một conversation, stream một **lượt mở đầu của mascot**, rồi stream các lượt của người dùng qua **SSE**. STT trực tiếp trên thiết bị khi ghi âm; commit transcript + audio đã upload theo từng lượt. (src: `SpeakingViewModel.swift`, `Components/States/*`)
- **TTS dùng service inhouse**, KHÔNG dùng TTS mặc định của thiết bị (device default). (source: discord msg 1512055000325427290)
- Biểu cảm (motions) của user khi ở trạng thái **Talk** auto trả về `enthusiastic`. (source: discord msg 1512057177844482228, 1512058569405501500)
- Quy tắc **giữ-mic-để-nói**: <1s → toast "too short" (bỏ qua); ≥1s tính là một lượt giữ (nhãn "Hold to talk" ẩn sau 10 lần giữ); tối đa 30s thì tự nhả; barge-in ngắt TTS của mascot.
- Upload audio mỗi lượt theo kiểu **best-effort** với backoff lũy thừa (1s/2s/4s, 3 lần thử lại); nếu thất bại thì lùi về lượt chỉ-có-text.
- Banner/toast mission được điều khiển bởi cờ SSE (`missionMoment`, `completedMissions`); hệ thống gợi ý khi rảnh (tối đa 3 gợi ý tiếp nối; **3s idle** / 10s fade / 15s cooldown). (cập nhật: auto bắn hint sau 3s thay cho 5s — source: discord msg 1512057177844482228, 1512058514196009010)
- **Hint timing (chốt mới):** mốc 3s tính **từ lúc mascot nói xong** (voice play + chạy chữ xong), KHÔNG cần user bấm mic; sau 3s thì hiện hint. Hint **hiện liên tục, không tự fade** — chỉ tắt khi user nhả nút speak VÀ đã nhận được câu nói hợp lệ (không lỗi không nghe thấy / không quá ngắn); transcript của user cũng hiện cùng lúc. (thay cho rule "10s fade" cũ). Lý do hiện hint sớm: data hiện hơi khó với A1/A2, target ban đầu là user yếu cần luyện nói trơn tru, không gián đoạn; thời gian này về sau sẽ adapt theo năng lực/nhu cầu user (làm sau). (source: discord msg 1512713730780168195, 1512713956794568775, 1512714232410669088, 1512716699974107146)
- **Gửi chuỗi rỗng lên BE/AI (độc lập với hint):** dùng để báo cho BE/AI biết user không nói gì — KHÔNG liên quan tới hint. Tính từ lúc mascot nói xong: nếu **10s** mà user không bấm speak → gửi chuỗi rỗng; hoặc user giữ nút speak nhưng không ghi nhận được nội dung gì → cũng gửi chuỗi rỗng. Bộ đếm 10s **reset** khi user bấm speak. (thay cho mốc 5s/2s cũ — tăng lên 10s để bớt vội, đỡ ảnh hưởng UX). (source: discord msg 1512714149807919194, 1512718259806273577, 1512718426500501694, 1512718528816484383)
- Đồng hồ đếm ngược **talk timer** có độ dài theo CEFR (`talkDurationInSec`: A1/A2 300s, B1/B2 420s, C1/C2 600s); tạm dừng khi mascot đang nói; khi hết giờ thì poll lesson detail tối đa 3× để lấy quiz ID, rồi điều hướng sang Quiz.
- **Im lặng → hết giờ → khoá lesson**: nếu user im lặng vẫn chạy đủ logic loop hint 3 lần; BE/Mobile vẫn đếm ngược tới khi hết giờ; hết giờ thì mobile check list quiz — nếu **rỗng** thì back về `scenario-detail`. Vào lại lesson sẽ **không talk lại được** (đã hết giờ), không quiz, không action gì với lesson này. **BE chốt xử lý bằng 2 API: 1 API `pending` + 1 API `start lại`** (bàn giao trên dev sáng hôm sau). (source: discord msg 1512431666038177953)
- Sheet xác nhận thoát ("Leaving already?" → Keep going / Leave anyway).

## Ngoài phạm vi (do nơi khác sở hữu)
- Briefing lesson → `scenario-detail`. Quiz → `quizz-practice`. Scoring/summary → `lesson-summary` (nó gọi `scoreLesson`, không phải feature này).
- Engine STT/TTS + mascot 3D/lipsync nằm ở `Core/Speech`, `Core/Audio`, `Core/MascotModel` (hạ tầng dùng chung, không thuộc feature).

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → `POST /conversations`, `POST /learning/session/{conversationId}` (SSE), `GET /upload/presigned-url` (audio), `GET /learning/lessons/{id}` (re-fetch lấy quiz ID khi hết giờ).
- `contracts/db/schema.sql` → `LessonDetail`, `CEFRLevel`, `SpeakingSessionEvent`, `RecordingOutput`, `SpeakingTranscript`, `ConversationSource`.
- `contracts/design/tokens.json` → `color.component.quiz` (màu mic/active), brand ramp.

## Tiêu chí nghiệm thu  (← đây là cổng CI)
- [ ] AC1: Mỗi lượt của mascot stream **voice và text đồng thời** — KHÔNG trả về toàn bộ text rồi mới phát speech; vẫn stream theo từng phần, không chờ trọn response. (source: discord msg 1512075819311304784)
- [ ] AC2: Giữ <1s bị bỏ qua kèm toast; ≥1s thì ghi âm; 30s tự nhả.
- [ ] AC3: Upload audio thất bại thì hạ xuống lượt chỉ-có-text (không crash, không mất lượt).
- [ ] AC4: Talk timer khớp CEFR của lesson; khi hết giờ người dùng được đưa sang Quiz với các quiz ID do server chọn.
- [ ] AC5: Sự kiện SSE `error` đóng stream một cách êm đẹp kèm bề mặt báo lỗi.

## Logic engine (BA spec — design intent, chưa ship; src: `AI-Speaking/*`)
> Đây là logic AI/BE đứng sau phần roleplay; tách khỏi hành vi client ở trên. Xem `decisions/0004-learning-engine-logic.md`.
- **Hint Anti-Drift + Mission State Machine** (`logic-hint-anti-drift.md`): hint **LUÔN** sinh từ **Topic Anchor**
  (vocab/phrase/mission/scenario — bất biến) + bước mission hiện tại, KHÔNG neo vào câu user vừa nói. Lesson model hóa
  thành chuỗi bước mission có checkpoint; user lệch → đứng yên, không advance.
  - **Drift detection 3 mức** (semantic similarity, không keyword): ≥0.6 NONE (advance) · 0.3–0.6 LIGHT (giữ chủ đề, không advance) · <0.3 HEAVY (Recovery).
  - Trước drift: phân loại **ASR_ERROR** (fuzzy ≥0.5 → không phạt) / **UNCERTAIN** (0.3–0.5 → mascot confirm) / **OFF_TOPIC**.
  - **Recovery 3 cấp** tăng dần: Soft Redirect (lần 1) → Re-ask (lần 2) → Hard Re-anchor (lần 3+, reset về last good checkpoint, bỏ history lệch).
- **Talk ending** (`logic-talk-ending.md`): state machine NORMAL → BONUS (3/3 mission xong & còn >60s, max 3 turn free-talk) →
  WRAP (≤60s, hỏi 1 câu cuối) → CLOSING (≤20s, tóm tắt 1 câu) → GOODBYE (≤10s, ≤8 từ) → ENDED. Prompt inject riêng mỗi
  giai đoạn; timer PAUSE khi mascot nói (TTS); grace tối đa 15s nếu user đang nói lúc hết giờ.
- **Talk → Quiz thích ứng** (`logic-danh-gia-talk-quiz.md`): sau Talk đo coverage/quality 5 vocab + 3 phrase → rẽ nhánh
  vocab **A/B/C/D** + phrase **PA/PB/PC/PD** (LEARN/LEARN+DRILL/DRILL/CHALLENGE), quyết định phân bổ **đúng 5 quiz** (3 type).
  Chi tiết phân bổ + scoring quiz: xem feature `quizz-practice`.
- **Chấm điểm 6-dim + overall**: xem feature `lesson-summary` (`logic-cham-diem-lesson-overall.md`).
- **Trạng thái lesson (v5/v6 mâu thuẫn)**: xem feature `lesson`.

> ⚠️ Endpoint trong các tài liệu này (`/lesson/{id}/...`) là **đề xuất**, KHÁC endpoint thật client gọi
> (`POST /conversations` + `POST /learning/session/{conversationId}` SSE). Đừng trỏ feature theo tài liệu logic.

## Câu hỏi còn mở
- TODO trong code: early-end khi đạt 3/3 mission (AC11.2), banner "Keep going" khi hoàn thành một phần mission (AC8.5), toast bổ sung khi ASR fail 3× (AC7.4) — ship trong v1?
- `HintManager.isAutoHintEnabled` ghi chú "set via remote config" — nối với remote config?
- `SessionManager.saveSession(...)` / `RecordingUseCaseImpl.saveSession(...)` đang là stub rỗng — có cần lưu session cục bộ không?
- (BA) Hint hiện sinh theo conversation history (gây drift) — bao giờ chuyển sang Topic-Anchor như spec anti-drift?
