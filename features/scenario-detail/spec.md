# Feature: Scenario Detail

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.scenario-detail`
> Kênh Discord: **#feat-scenario-detail**
> PM sở hữu file này. Digest agent có thể bổ sung/chỉnh sửa từ các quyết định trong chat ở
> #feat-scenario-detail; mọi thay đổi đều đi qua một PR do bạn phê duyệt.
> _Phần thân bên dưới được dựng ngược từ `Presentation/Main/AISpeaking/ScenarioDetail/*` (src: IIP505)._

## Mục đích
**Phần brief trước session** mà người dùng thấy trước cuộc hội thoại trực tiếp: intro tình
huống, các mission, và một "quick look" về vocabulary + phrase — do mascot thuyết minh —
kèm đếm ngược tự khởi động vào cuộc nói chuyện.

## Trong phạm vi
- Nạp lesson detail và đi qua các bước `situation → mission → quickLook → summary`. Mỗi bước phát audio của section (remote `introAudioUrl` nếu là http(s), ngược lại **fallback TTS** của text); mascot lipsync và chơi gesture theo từng bước. (src: `ScenarioDetailViewModel.swift`)
- **Audio cho scenario description**: BE trả thêm trường `data.scenario.descriptionAudioUrl` (remote); phần scenario description phát audio riêng từ trường này. SDK cần thêm 1 trường để nhận audio. (source: discord msg 1512289943643361450, 1512290101391134762)
- **TTS dùng service in-house** (toàn app, không dùng TTS mặc định theo device) — fallback TTS ở các bước/chip nay là in-house. (xem `decisions/0006-inhouse-tts-toan-app.md`; source: discord msg 1512295819875979377)
- Bước summary hiện các **chip** vocabulary và phrase bấm được; bấm vào mở bottom sheet chi tiết (`WordDetailSheetView` / `PhraseDetailSheetView`) và phát audio của từ/cụm từ (URL remote hoặc fallback TTS).
- Màn scenario_detail phải hiển thị thêm data **`meaningNative`** (nghĩa phrase theo ngôn ngữ mẹ đẻ; field `meaningNative` đã có sẵn trong contract cho `LessonPhrase`). (source: discord msg 1512314087202099353)
- **Tự khởi động khi idle**: sau khi prompt summary đọc xong, ngưỡng idle 5s rồi một đếm ngược 5s hiển thị tự khởi động lesson; bất kỳ drag/tap nào cũng reset lại.
- **Redirect `pendingScore`**: nếu lesson đã finished-nhưng-chưa-scored, bỏ qua phần brief và đi thẳng tới scoring/Summary (`onResumeScoring(conversationId)`).
- Đường lỗi: nếu call API `lesson_detail` không nhận được data trả về → hiển thị popup `NoLessonSheetContent` (Try Again / Back to Home) ([Figma](https://www.figma.com/design/FSbG2FIBhHsCxSv7wmGnwh/iOS-English-App?node-id=3355-22603)); xử lý scene-phase dừng/tiếp tục audio khi background/foreground. (source: discord msg 1512313035484565625)

## Ngoài phạm vi (thuộc nơi khác)
- Bản thân cuộc hội thoại → `ai-speaking`. Chấm điểm → `lesson-summary`. Danh sách lesson/roadmap → `home` / `lesson`.

## Các contract feature này phụ thuộc
- `contracts/api/openapi.yaml` → `GET /learning/lessons/{lessonId}?source=` (LP → không source; explore → `source=explore`).
- `contracts/db/schema.sql` → `LessonDetail`, `LessonScenario`, `LessonMission`, `LessonVocabulary`, `LessonPhrase`.
- `contracts/design/tokens.json` → brand ramp, styling glass/sheet.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Lesson detail nạp được; các bước phát audio của mình (ưu tiên URL remote, fallback TTS khi thiếu).
- [ ] AC2: Bấm một chip vocab / phrase mở sheet chi tiết và phát audio của nó.
- [ ] AC3: Sau prompt summary, idle → đếm ngược 5s → tự khởi động hội thoại; tương tác reset lại.
- [ ] AC4: Lesson có `pendingScore` bỏ qua phần brief và đi tới scoring.
- [ ] AC5: Lỗi nạp hiện sheet No-Lesson với Try Again / Back to Home.

## Câu hỏi mở
- Đường iOS 26 dùng `.glassEffect`; đường legacy dùng fallback `Ios26Button` — xác nhận cả hai render đúng.
- Prompt mascot "quickLook"/"summary" là chuỗi hardcode — nên server- hay config-driven?
