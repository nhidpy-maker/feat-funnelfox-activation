# Feature: Home

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.home`
> Discord channel: **#feat-home**
> PM sở hữu file này. Digest agent có thể bổ sung/điều chỉnh từ các quyết định chat trong
> #feat-home; mọi thay đổi đều qua PR bạn duyệt.
> _Phần thân bên dưới được reverse-engineer từ `Presentation/Main/Home/*` (src: IIP505)._

## Mục đích
**Home learning-path thích ứng** của người học — tab mặc định. Hiển thị chuỗi lesson uốn lượn
hướng tới mục tiêu của người dùng, tiến độ mục tiêu tuần, và là điểm vào của luồng speaking-lesson
(ScenarioDetail → Speaking → Quiz → Summary).

## Trong phạm vi
- Tải danh sách lesson và render một path uốn lượn có animation (`LearningPathView`) với trạng thái từng node: `completed` (good/medium/bad theo score: ≥80 good, ≥60 medium, còn lại bad), `current`, `locked`. (src: `Home/Components/LearningPathView.swift`)
- Chạm node **current** sẽ fetch lesson detail để đọc `pendingScore`, rồi điều hướng tới hoặc resume-scoring (→ Summary) hoặc một lesson mới (→ ScenarioDetail). Chặn double-tap qua `isResolvingLesson`. (src: `HomeViewModel.swift`)
- Chạm node **locked** kích hoạt `paywallGate.show(.lessonHomeClick)`; node **completed** thì trơ.
- Header có streak + Pro badge; card mục tiêu tuần (`PersonalTargetCardView`) hiển thị mục tiêu + `completedThisWeek / targetPerWeek`, kèm cảnh báo vượt mục tiêu khi `targetPerWeek > 30`.
- Banner "Personalizing for you" → bottom sheet giải thích "Adaptive Learning Path".
- Nút nổi "Jump to current" (cuộn tới qua `ScrollViewReader`).
- Tải lại lesson + mục tiêu tuần mỗi khi router path của Home trở về rỗng.

## Ngoài phạm vi (do nơi khác sở hữu)
- Các màn speaking-lesson mà nó push → thuộc `scenario-detail`, `ai-speaking`, `quizz-practice`, `lesson-summary`.
- UI paywall → `monetization`. Ngữ nghĩa dữ liệu streak/mục tiêu tuần → `gamification`.

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → `GET /learning/lessons` (danh sách), `GET /learning/lessons/{id}` (detail, để đọc `pendingScore`), `GET /auth/me` (mục tiêu tuần được **suy ra** từ profile).
- `contracts/db/schema.sql` → `Lesson`, `LessonStatus`, `LessonScore`, `LessonCheckpoint`, `WeeklyTarget`.
- `contracts/design/tokens.json` → `color.component.learningPath`, `color.component.badge`, brand ramp.

## Tiêu chí nghiệm thu  (← đây là cổng CI; feature không merge vào build tới khi xanh)
- [ ] AC1: Path render các node ở trạng thái `completed`/`current`/`locked` khớp lesson status + ngưỡng score.
- [ ] AC2: Chạm node current khi `pendingScore == true` thì điều hướng tới Summary (scoring); ngược lại tới ScenarioDetail.
- [ ] AC3: Chạm node locked mở paywall tại placement `lesson_home_click`.
- [ ] AC4: Card mục tiêu tuần hiển thị `completedThisWeek/targetPerWeek` và hàng cảnh báo >30.
- [ ] AC5: Quay lại Home thì tải lại lesson + mục tiêu tuần.

## Câu hỏi còn mở
- `streak` và `isPro` đang là **placeholder hardcode** trong `HomeViewModel` (`streak = 2`, `isPro = true`) — nối với dữ liệu thật? (→ gamification / monetization)
- Một số file `Home/Components/*SheetContent.swift` và `LearningPathAnimationDemo.swift` là code chết/không dùng — giữ hay xoá?
