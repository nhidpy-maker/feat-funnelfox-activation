# Feature: Explore

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.explore`
> Discord channel: **#feat-explore**
> PM sở hữu file này. Digest agent có thể bổ sung/điều chỉnh từ các quyết định chat trong
> #feat-explore; mọi thay đổi đều qua PR bạn duyệt.
> _Phần thân bên dưới được reverse-engineer từ `Presentation/Main/Explore/*` (src: IIP505)._

## Mục đích
Duyệt các conversation luyện tập được tổ chức theo **context** đời sống (Work, Travel, …) → **topic**
→ **scenario**, và bắt đầu một lesson **ngoài** learning path tuyến tính bị khoá (luyện tập tự
chọn). Đây là tab thứ hai trong ba tab.

## Trong phạm vi
- Tải tất cả context, rồi fetch topic của từng context song song (`withThrowingTaskGroup`). (src: `ExploreViewModel.swift`)
- **Carousel context** ngang (`ContextConversationCarousel`) với hiệu ứng scale/opacity khi cuộn + page indicator; chọn một context sẽ mở ra **danh sách topic** có thể bung (`ConversationTopicList` → các hàng topic → các hàng scenario với connector hình chữ L).
- Chạm vào một scenario sẽ chọn một `lessonId` (ưu tiên cái recommended, nếu không thì cái khả dụng đầu tiên) và bắt đầu lesson qua `onStartLesson`, **chặn sau** `paywallGate.show(.lessonExploreClick)` — chỉ đi tiếp nếu là premium. Scenario không có `lessonId` thì trơ (không tương tác).
- Luồng phía sau được gắn **`source: .explore`** để backend bỏ qua bước kiểm tra unlock của learning path.

## Ngoài phạm vi (do nơi khác sở hữu)
- Luồng lesson mà nó khởi chạy (ScenarioDetail → Speaking → Quiz → Summary) → các feature tương ứng.
- UI paywall → `monetization`.

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → `GET /explore/contexts`, `GET /explore/contexts/{id}/topics`, `POST /explore/scenarios/{id}/reset`; phía sau là `GET /learning/lessons/{id}?source=explore` + `POST /conversations` (`source=EXPLORE`).
- `contracts/db/schema.sql` → `ExploreContext`, `ExploreTopic`, `ExploreScenario`, `ExploreAvailableLesson`, `CEFRLevel`.
- `contracts/design/tokens.json` → brand ramp; màu theming theo từng context.

## Tiêu chí nghiệm thu  (← đây là cổng CI)
- [ ] AC1: Context tải được; topic/scenario của mỗi context tải được (song song) và render trong carousel + danh sách topic.
- [ ] AC2: Chạm scenario mở paywall tại `lesson_explore_click`; nếu premium, bắt đầu lesson đã chọn với `source=explore`.
- [ ] AC3: Scenario không có lesson khả dụng thì không chạm được.

## Câu hỏi còn mở
- Branding theo context (`contextTheme(for:)`) đang **hardcode theo tên** (Work/Finance/…) kèm fallback thumbnail từ API. Đưa theming vào contract design hay vào API?
- `ExploreCoordinatorView` đánh dấu `?source=explore` đang chờ một bản cập nhật SDK — xác nhận đã có chưa.
