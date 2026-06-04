# Glossary

Bộ từ vựng dùng chung để con người và agent dùng cùng một từ cho cùng một khái niệm.
Nếu hai người dùng từ khác nhau cho một khái niệm, hãy chọn một từ ở đây và ghi chú alias.

> App: **Languoso** (id nội bộ **IIP505**). Các thuật ngữ bên dưới được thu thập từ code.

| Thuật ngữ | Nghĩa | Đừng nhầm với |
|------|-------|-------------------------|
| **Lesson** | Một đơn vị nội dung học (scenario + mission + vocab/phrase + quiz cuối). Domain `Lesson` / `LessonDetail`. | *Conversation/Session* (một buổi nói lúc runtime), *Quiz* (bài kiểm tra sau buổi nói). |
| **Conversation** | Một bản ghi backend liên kết user+lesson; được tạo bởi `POST /conversations`, định danh bằng `conversationId`. Điều khiển SSE session. | *Lesson* (nội dung). Trong API, một session được khoá theo **conversationId**. |
| **Session** | Một lần chạy trực tiếp của cuộc hội thoại nói, được stream qua **SSE** (`POST /learning/session/{conversationId}`). | *Lesson*; *Conversation* (bản ghi mà session chạy dựa trên đó). |
| **Quiz** | Bài kiểm tra sau buổi nói (MCQ / read-aloud / sentence-build), mỗi lần một câu hỏi dưới đồng hồ đếm giờ. Đậu thì góp vào score. | *Score* (các con số mà nó giúp tạo ra). |
| **Score** | Kết quả của một session đã hoàn tất. Hai dạng: **`LessonScore`** (dim dạng số nguyên, trên các card roadmap) và **`SessionScore`** (dim dạng float + sub-score, sau session). | Quiz; `overallScore` trên dashboard. |
| **Dimension (D1–D6)** | 6 kỹ năng được chấm: **D1 Pronunciation, D2 Fluency, D3 Grammar, D4 Vocabulary, D5 Task, D6 Register**. | Chỉ số tổng hợp **L-Score**. |
| **L-Score** | Điểm ngôn ngữ tổng thể (`LScore`) hiển thị trên dashboard / summary. Sub-score: V (vocab), P (phrase), M (mission). | Một dimension đơn lẻ. |
| **Learning path** | Chuỗi lesson được sắp xếp thích ứng hướng tới mục tiêu của user, sinh ra lúc onboarding (`POST /learning/onboarding`). Onboarding lại sẽ tăng `pathVersion`. | Một *Lesson* đơn lẻ (một node trên path). |
| **Unlock** | Một lesson trở nên chơi được. **Do server điều khiển** qua `LessonStatus` (`AVAILABLE`/`UPCOMING`/`LOCKED`/`COMPLETED`) — không có kho unlock phía client. | — |
| **pendingScore** | Một lesson đã xong (nói + quiz) nhưng chưa được chấm; client phải gọi `…/score`. | Một lesson LOCKED/UPCOMING (chưa từng chơi). |
| **CEFR level** | Trình độ `A1–C2` (`A0` xuất hiện cho mức hiện tại/mục tiêu). Quy định thời lượng buổi nói (A1/A2 300s, B1/B2 420s, C1/C2 600s). | — |
| **Context → Topic → Scenario** | Phân loại 3 cấp của Explore: **Context** (Work, Travel…) chứa **Topic**, mà Topic chứa **Scenario** (một tình huống luyện tập được với các lesson khả dụng theo từng CEFR). | Một lesson trên learning-path (tuyến tính, không chọn tự do). |
| **Explore** | Tab luyện tập chọn tự do; bắt đầu lesson với `source=explore` để bỏ qua khoá của path. | *Home* (path tuyến tính bị khoá). |
| **Mission** | Một mục tiêu nói bên trong một lesson mà user nên hoàn thành trong buổi nói. | Câu hỏi *Quiz*. |
| **Checkpoint** | Một bong bóng cột mốc trên path (`type`: pathProgress / quality / perDim). | *Mission*. |
| **Learning status** | Trạng thái nhịp độ học theo tuần của user trên dashboard: **Starter / Active / Behind / Off pace** (`CardType`/`LearningStatus`). | Một *Score*. |
| **Mascot** | Nhân vật 3D GLB (SceneKit) thuyết minh/đóng vai, có lipsync on-device (viseme từ điển CMU). | — |
| **Placement** | Một vị trí có tên nơi paywall được hiển thị (`PaywallPlacement`, vd `lesson_home_click`); điều khiển offering của RevenueCat. | Entitlement **pro** (thứ mà một lần mua cấp cho). |
| **Pro / entitlement** | Entitlement của RevenueCat (id `"pro"`) đánh dấu một user premium; mở khoá lesson + bỏ qua các paywall onboarding. | Một *Placement*. |
| **Re-target** | Đổi mục tiêu/trình độ sau onboarding. Được hiện thực bằng cách **gọi lại** `POST /learning/onboarding`, không phải một endpoint riêng. | Onboarding lần đầu. |
| **Apero SDK** | `AperoServiceKitSwift` (`ApeClient`) — client nội bộ mà mọi HTTP đi qua (`sdk.auth/learning/explore/upload`). | Một `APIClient` tự ghép (không tồn tại; file CLAUDE.md ở root mô tả nó đã lỗi thời). |
