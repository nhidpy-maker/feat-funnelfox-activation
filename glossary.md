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
| **Paywall 1 / Paywall 2** | Tên gọi nội bộ team QA cho **2 paywall trong luồng onboarding**: Paywall 1 là paywall nằm giữa luồng onboarding. Alias của P1/P2 (`onboarding_paywall_201/202`) trong spec monetization. (source: discord msg 1512655816002633889, 1512655856607432864, 1512655967802753084) | P4–P7 (paywall lesson/report/discount, không thuộc onboarding). |
| **Re-target** | Đổi mục tiêu/trình độ sau onboarding. Được hiện thực bằng cách **gọi lại** `POST /learning/onboarding`, không phải một endpoint riêng. | Onboarding lần đầu. |
| **Apero SDK** | `AperoServiceKitSwift` (`ApeClient`) — client nội bộ mà mọi HTTP đi qua (`sdk.auth/learning/explore/upload`). | Một `APIClient` tự ghép (không tồn tại; file CLAUDE.md ở root mô tả nó đã lỗi thời). |

## Thuật ngữ logic engine (thu từ BA logic docs — design intent)

> Các từ dưới đây đến từ tài liệu **logic nghiệp vụ** (`/private/tmp/languoso-logic-docs`), mô tả engine BE/AI
> **dự kiến** — phần lớn còn draft/"chờ confirm". Xem `decisions/0004-learning-engine-logic.md`.
> **IIP505 vs IIP506:** cùng một sản phẩm (Languoso). Code/contract dùng bundle **IIP505**; một số doc gamification/
> monetization ghi **IIP506**. Coi như alias cho tới khi PM xác nhận bundle chuẩn.

| Thuật ngữ | Nghĩa | Đừng nhầm với |
|------|-------|-------------------------|
| **V / P / M score** | Sub-score của `L_score`: V=vocab (Σ/5×100), P=phrase (Σ/3×100), M=mission (Σ/3×100). `L_score = 0.25V+0.25P+0.50M`. | **L-Score** (tổng hợp), **dim D1–D6**. |
| **Item score (0/0.5/1.0)** | Thang chấm mỗi vocab/phrase/mission/quiz item: 1 đúng, 0.5 đúng-một-phần/sai-rồi-đúng, 0 sai/chưa dùng. | Dim 0.0–1.0 (continuous), L_score 0–100. |
| **Overall** | Profile tích lũy cập nhật **mỗi 3 lesson** (weighted avg L_score + dims + trend + feedback). | `L_score` một lesson đơn lẻ. |
| **Coverage / Quality branch (A/B/C/D, PA/PB/PC/PD)** | Nhánh quyết loại quiz sau Talk theo số item dùng + chất lượng: LEARN/LEARN+DRILL/DRILL/CHALLENGE. | Loại quiz (MCQ/READ_ALOUD/SENTENCE_BUILD) — nhánh *chọn* loại. |
| **Topic Anchor** | Tập bất biến (vocab/phrase/mission/scenario) mà hint LUÔN neo vào, chống drift. | Live conversation (thay đổi, có thể lệch). |
| **Drift level** | Mức lệch chủ đề của câu user: NONE ≥0.6 / LIGHT 0.3–0.6 / HEAVY <0.3 (semantic similarity). | ASR error (lỗi kỹ thuật, không phải off-topic). |
| **Lw (lessons_per_week)** | Số bài/tuần, **derived** `ceil(N_remaining/weeks_remaining)`, KHÔNG do user nhập. Cảnh báo khi >18. | `study_days_per_week`; `targetPerWeek` của WeeklyTarget (cùng ý, nguồn khác). |
| **CEFR jump table** | Số bài cần mỗi bậc: A1→A2 50, A2→B1 100, B1→B2/B2→C1/C1→C2 125, maintain 40. | Số bài đã hoàn thành; total_lessons (path size thực, có 🔴). |
| **Mode A / Mode B** | Cách LLM tạo 1 slot path: A = pick lesson nguyên bản từ pool 720; B = ráp element library (cap 30%). | Sáng tác text mới (KHÔNG bao giờ — chỉ pick/ráp). |
| **PASS LESSON / LEVEL / TARGET** | Gate: lesson `L_score≥50`; level ≥70% subset + `L_avg≥T_L`; target = done hết + pass level đích. | Checkpoint (milestone hiển thị); Win (achievement). |
| **Bài làm thêm 🔴** | Lesson bổ sung khi fail (cùng scenario, đổi item theo error log), max 2/node, **count vào total_lessons**. | Remedial round (5 bài, theo CEFR level fail). |
| **Win / Achievement** | Tới 61 mốc (Quality / Per-Dim×CEFR / Streak / Path Progress / Halfway / Mastered) trao 1 lần. | **Checkpoint** (4 marker cá nhân hóa sinh ở OB); **Badge** (12, hệ riêng). |
| **Badge (B01–B12)** | 12 huy hiệu Gamification V1 (4 nhóm), trao 1 lần theo event. | **Win** (hệ LP, 61 mốc); **Checkpoint**. |
| **Streak** | Số ngày local liên tiếp có ≥1 lesson done (V2; V1 không có). Bỏ lỡ 1 ngày → reset 0. | **Win streak_5/10/25/50** (đếm lesson pass liên tiếp, không theo ngày). |
| **User segment** | Phân loại CTA: Starter / Active / Behind / Off pace (priority order). = `LearningStatus`/`CardType`. | (Đã có ở bảng trên là "Learning status".) |
| **Pool coverage** | % pool 720 đáp ứng `specific_target` (high/medium 80/20) → gap_summary cho content team. | `progress_ratio` (tiến độ user vs lịch). |
| **Lesson sub-status (v5)** | TALK_ACTIVE/PENDING/DONE, QUIZ_ACTIVE/PENDING/DONE, SCORING — chỉ tồn tại ở bản v5 (resume). | **v6** (không có sub-status: thoát = reset). |
