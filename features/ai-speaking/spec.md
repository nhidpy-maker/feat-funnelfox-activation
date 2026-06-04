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
- Đồng hồ đếm ngược **talk timer** có độ dài theo CEFR (`talkDurationInSec`: A1/A2 300s, B1/B2 420s, C1/C2 600s); tạm dừng khi mascot đang nói; khi hết giờ thì poll lesson detail tối đa 3× để lấy quiz ID, rồi điều hướng sang Quiz.
- Sheet xác nhận thoát ("Leaving already?" → Keep going / Leave anyway).

## Ngoài phạm vi (do nơi khác sở hữu)
- Briefing lesson → `scenario-detail`. Quiz → `quizz-practice`. Scoring/summary → `lesson-summary` (nó gọi `scoreLesson`, không phải feature này).
- Engine STT/TTS + mascot 3D/lipsync nằm ở `Core/Speech`, `Core/Audio`, `Core/MascotModel` (hạ tầng dùng chung, không thuộc feature).

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → `POST /conversations`, `POST /learning/session/{conversationId}` (SSE), `GET /upload/presigned-url` (audio), `GET /learning/lessons/{id}` (re-fetch lấy quiz ID khi hết giờ).
- `contracts/db/schema.sql` → `LessonDetail`, `CEFRLevel`, `SpeakingSessionEvent`, `RecordingOutput`, `SpeakingTranscript`, `ConversationSource`.
- `contracts/design/tokens.json` → `color.component.quiz` (màu mic/active), brand ramp.

## Tiêu chí nghiệm thu  (← đây là cổng CI)
- [ ] AC1: Lượt mở đầu stream theo từng phần (chunk text → lượt hoàn tất → TTS), không chờ trọn response.
- [ ] AC2: Giữ <1s bị bỏ qua kèm toast; ≥1s thì ghi âm; 30s tự nhả.
- [ ] AC3: Upload audio thất bại thì hạ xuống lượt chỉ-có-text (không crash, không mất lượt).
- [ ] AC4: Talk timer khớp CEFR của lesson; khi hết giờ người dùng được đưa sang Quiz với các quiz ID do server chọn.
- [ ] AC5: Sự kiện SSE `error` đóng stream một cách êm đẹp kèm bề mặt báo lỗi.

## Câu hỏi còn mở
- TODO trong code: early-end khi đạt 3/3 mission (AC11.2), banner "Keep going" khi hoàn thành một phần mission (AC8.5), toast bổ sung khi ASR fail 3× (AC7.4) — ship trong v1?
- `HintManager.isAutoHintEnabled` ghi chú "set via remote config" — nối với remote config?
- `SessionManager.saveSession(...)` / `RecordingUseCaseImpl.saveSession(...)` đang là stub rỗng — có cần lưu session cục bộ không?
