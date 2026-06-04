# 0004 — Logic engine học & chấm điểm (thu thập từ BA logic docs)

- **Date:** 2026-06-04
- **Status:** proposed (phần lớn là **design intent / draft**, chưa ship — PM rà soát)
- **Deciders:** thu thập từ bộ tài liệu logic nghiệp vụ (BA/Product) tại `/private/tmp/languoso-logic-docs`
- **Source:** đợt backfill SoT một lần từ **tài liệu logic** (KHÁC với 0003 — vốn thu từ code iOS). Đây không phải code; là spec mô tả thuật toán BE/engine mà app dự kiến chạy.

> **Lưu ý quan trọng về numbering & tên file:** template harvest yêu cầu `00NN-tech-stack.md`,
> nhưng tech-stack đã được nắm ở [0003](0003-tech-stack.md) và nguồn lần này KHÔNG mô tả tech-stack —
> nó mô tả **logic engine**. File này vì vậy ghi lại các quyết định **thuật toán/nghiệp vụ** đã chốt
> trong tài liệu, không phải stack. Nhiều mục còn ở trạng thái draft/"chờ confirm" hoặc **có hai phiên
> bản mâu thuẫn** (xem §lesson-state). Đừng coi là chính thức cho tới khi PM duyệt.

## Decision (những gì tài liệu đã chốt)

Engine học của Languoso được mô tả ở tầng nghiệp vụ qua 5 nhóm tài liệu: **AI-Speaking** (chấm điểm,
talk→quiz, hint anti-drift, lesson state, talk ending), **Learning-Path** (sizing, rolling, pass gate,
weekly review, checkpoint/achievement), **Gamification** (badge, streak), **Dashboard-Report** (phân loại
user), **Monetization** (paywall placement). Các quyết định cốt lõi:

### 1. Chấm điểm — 6 Dimension + L_score
- Mỗi lesson chấm bằng **1 LLM call** sau khi Talk + Quiz xong, ra **6 dim** (thang 0.0–1.0, engine-internal):
  **D1** Pronunciation · **D2** Fluency · **D3** Grammar · **D4** Vocabulary · **D5** Task Completion · **D6** Register.
  (src: `AI-Speaking/logic-cham-diem-lesson-overall.md` §2)
- Điểm hiển thị `L_score` (0–100): `L_score = 0.25·V_score + 0.25·P_score + 0.50·M_score`, trong đó
  V=vocab, P=phrase, M=mission; mỗi item chấm **0 / 0.5 / 1.0**. Quiz **bổ sung** vào điểm Talk (cơ hội thứ 2). (src: cùng file §2.3, §11)
- Cứ **3 lesson liên tiếp** → cập nhật **overall** (running weighted average theo batch) + sinh text đánh giá overall.
  Lý do chọn 3 (không phải mỗi lesson): giảm noise, đủ sample, tạo milestone. (src: cùng file §3)
- 6 dim ánh xạ rubric IELTS + CEFR (sub-aspect per dim). (src: `Learning-Path/tong-hop-lp-ver1.md` §3.5 "6 Dimensions reference")

### 2. Talk → Quiz thích ứng (adaptive)
- 1 lesson = 3 missions, 5 vocab, 3 phrases, **đúng 5 quiz** (3 type: **MCQ**, **READ-ALOUD**, **SENTENCE-BUILD**).
- Sau Talk, đo coverage + quality vocab/phrase → rẽ **4 nhánh vocab (A/B/C/D)** và **4 nhánh phrase (PA/PB/PC/PD)**:
  LEARN → LEARN+DRILL → DRILL → CHALLENGE; quyết định loại quiz nào trong 5 slot. (src: `AI-Speaking/logic-danh-gia-talk-quiz.md` §4–6)
- Quiz **organic** (kết thúc khi trả lời xong 5 câu) nhưng cap = `talk_duration × 0.5`. Talk fixed theo CEFR
  (A1/A2 300s, B1/B2 420s, C1/C2 600s). (src: cùng file §2)

### 3. Hint Anti-Drift + Mission State Machine
- Hint **luôn neo vào Topic Anchor** (vocab/phrase/mission/scenario — bất biến) + bước mission hiện tại,
  KHÔNG neo vào câu user vừa nói. Drift detection 3 mức (≥0.6 / 0.3–0.6 / <0.3) bằng semantic similarity;
  Recovery 3 cấp (Soft Redirect → Re-ask → Hard Re-anchor). Tách ASR-error vs off-topic thật. (src: `AI-Speaking/logic-hint-anti-drift.md`)

### 4. Talk ending — không bao giờ cụt
- State machine kết Talk: NORMAL → (BONUS nếu 3/3 mission xong sớm & còn >60s, max 3 turn) → WRAP (≤60s) →
  CLOSING (≤20s) → GOODBYE (≤10s) → ENDED. Prompt inject theo từng giai đoạn. (src: `AI-Speaking/logic-talk-ending.md`)

### 5. ⚠️ Lesson state — HAI PHIÊN BẢN MÂU THUẪN (chưa chốt)
- **v5** (`logic-lesson-states-v5.md`): có resume/pending/expiry. BE-authoritative timer chạy tiếp khi user thoát;
  vào lại còn giờ → tiếp; Quiz window 1 giờ. ~10 endpoint (start/pause/resume/heartbeat/status…).
- **v6** (`logic-lesson-states-v6.md`): **Thoát = reset về đầu, làm lại hết.** Không save, không resume, không pending.
  8 endpoint (bỏ pause/resume/heartbeat). "Đơn giản, không edge case."
- → **Đây là quyết định ĐỐI NGHỊCH chưa giải quyết.** PM phải chọn v5 hay v6 trước khi BE build. (src: cả hai file)
- Cả hai dùng endpoint **`/lesson/{id}/...`** — KHÁC với endpoint thật trong code iOS (`/conversations` + `/learning/session/{conversationId}`). Đây là contract đề xuất, chưa hiện thực. (đối chiếu `contracts/api/openapi.yaml`)

### 6. Learning Path engine
- Pool **720 lessons + element library**; LLM **không sáng tác text mới** — chỉ pick nguyên bản (Mode A) hoặc
  ráp element (Mode B, cap 30% slot). OB end fix **30 bài**, mở rộng dần qua **rolling +1** (buffer 3 ahead). (src: `Learning-Path/tong-hop-lp-ver1.md` §1–4)
- **CEFR jump table** (số bài/bậc): A1→A2 **50**, A2→B1 **100**, B1→B2/B2→C1/C1→C2 **125**, maintain **40**; nhảy nhiều bậc → cộng dồn. (src: cùng file §1.1; `help-me-decide-spec.md` §3.1; `logic-lesson-per-week.md` §1.1)
- **Pass gate**: PASS LESSON ⇔ `L_score ≥ 50` (fail → bài làm thêm 🔴, max 2/node); PASS LEVEL ⇔ ≥70% subset CEFR
  hoàn thành AND `L_avg ≥ T_L[X]` (fail → Remedial 5 bài, 1 vòng); PASS TARGET ⇔ done hết + pass level target. (src: `logic-update-lp-checkpoint-v2.md` §1)
- **Checkpoint/Achievement**: 3 loại CP (Progress Update silent / Achievement / Level Check). Tới **61 wins**
  (5 Quality + 36 Per-Dim×CEFR + 4 Streak + 4 Path Progress + 6 Halfway + 6 Mastered). (src: cùng file §2)

### 7. Lessons-per-week (Lw) — derived, ngưỡng cảnh báo 18
- **Lw KHÔNG do user nhập** — derive: `Lw = ceil(N_remaining / weeks_remaining)`. (src: `logic-lesson-per-week.md` §1)
- **Chỉ cảnh báo khi Lw > 18 bài/tuần** (cơ sở: Duolingo + spaced practice + cognitive load hội tụ ~18). Khi cảnh báo →
  LLM gợi ý hạ target / dời deadline (có fallback rule-based). Cron mỗi CN 24h recalc. (src: cùng file §2–5)
- "Help me decide" ở OB: auto tính deadline từ CEFR gap, LPW default theo level (A1=3, A2=4, B1+=5). (src: `help-me-decide-spec.md`)

### 8. Phân loại user (Dashboard CTA) — 4 segment
- Thứ tự ưu tiên: **Starter** (total=0) → **Off pace** (`days_since_last_lesson ≥ 10`) →
  **Active** (`completed_this_week ≥ expected_by_today`) → **Behind** (còn lại).
  `expected_by_today = floor(required_this_week × (current_day_of_week−1) / 7)`. (src: `Dashboard-Report/profile-report-phan-loai-user-v1.md`)

### 9. Gamification
- **Badge V1**: 12 badge (4 nhóm), trao 1 lần, kiểm ngay khi event trigger (`lesson_completed`, `talk_session_end`,
  `quiz_completed`, `scoring_result_received`, `streak_updated`). (src: `Gamification/badge-v1-logic.md`)
- **Streak V2** (V1 không có streak): +1 mỗi ngày local có ≥1 lesson done (không yêu cầu L_score), bỏ lỡ 1 ngày →
  reset 0 (không freeze/recovery). Tính theo **local date** từ `timezone_offset`. Celebration screen trước Summary. (src: `Gamification/streak-v2-logic.md`)

### 10. Monetization — paywall placement
- Map placement P1–P7: P1/P2 onboarding tuần tự, P4 `lesson_explore_click` (Explore), P5 `lesson_home_click` (Home),
  `banner_report_click` → Speak→P5, P7 `home_discount_popup`. Free **3 bài**; bài thứ 4 → Scenario Details → hết SD mới hiện paywall.
  P1 layout long-scroll (Hero→Plan→Benefit→Social proof→Pricing→CTA→Legal). (src: `Monetization/paywall-placement.md`)

## Why
Các tài liệu này là "knowhow" nghiệp vụ chưa nằm trong SoT: contracts/feature spec hiện tại được thu từ
**code iOS client**, còn engine logic (chấm điểm, sizing path, pass gate, weekly review, badge/streak) sống ở
**backend/AI** và mới chỉ tồn tại dưới dạng spec. Ghi lại đây để feature agent + BE team có một nguồn chung.

## Consequences
- Feature spec liên quan được bổ sung mục **"Logic engine (BA spec)"**: `ai-speaking`, `lesson`, `quizz-practice`,
  `lesson-summary`, `gamification`, `report`, `monetization`, `onboarding`, và feature **mới** `learning-path`.
- Data shape đề xuất (streak/badge/wins/level-check tables, JSON state) được thêm vào `contracts/db/schema.sql`
  trong một mục **PROPOSED BACKEND** có gắn cờ rõ ràng — KHÔNG ghi đè domain entity iOS đã harvest.
- `contracts/api/openapi.yaml` **không bị sửa**: endpoint `/lesson/{id}/...` trong tài liệu là đề xuất, KHÁC với
  endpoint thật `/learning/session/{conversationId}` mà client gọi. Chênh lệch này được ghi ở feature spec + Gaps.
- **Quyết định v5 vs v6 lesson-state phải được PM chốt** — đây là blocker thiết kế, không phải chi tiết.

## Provenance
Thu thập từ tài liệu logic thật (BA/Product), không phải code chạy được. Mọi tuyên bố trích dẫn đường dẫn file
dưới `/private/tmp/languoso-logic-docs`. Tài liệu dùng cả hai bundle id **IIP505** (code) và **IIP506** (một số doc
gamification/monetization) cho cùng sản phẩm — xem `glossary.md`. PM rà soát trước khi coi là chính thức.
