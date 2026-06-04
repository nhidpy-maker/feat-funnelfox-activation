# Feature: Learning Path (engine)

> **Owner (PM):** trungpt · **Status:** harvested (draft — BA spec, chưa ship) · **Flag:** `feature.learning-path`
> _Phần thân được reverse-engineer từ tài liệu logic BA (src: `Learning-Path/*`). Đây là **engine phía BE/AI**,
> KHÁC với phần render path trên client (đã nắm ở `home`/`gamification`). Nhiều mục là design intent / "chờ confirm"._
> Xem `decisions/0004-learning-engine-logic.md`.

## Mục đích
**Engine sinh & cập nhật lộ trình học cá nhân hóa**: từ input onboarding (trình độ + mục tiêu + deadline),
hệ thống chọn/ráp một chuỗi lesson từ pool có sẵn, để user đi tuần tự tới `target_cefr`. Engine tự điều chỉnh
theo tiến độ thật (rolling +1, bài làm thêm khi fail, weekly review chỉnh nhịp, remedial khi không đạt level) và
trao các cột mốc (checkpoint + tới 61 "wins"). Mục tiêu: luôn cho user "bài kế đã sẵn" + cảm giác tiến bộ rõ ràng.

## Trong phạm vi (BA logic — design intent)
- **INIT**: OB submit → BE compute `baseline_total = deadline_weeks × lessons_per_week` → **LLM Call #1** filter pool
  (giữ lessons trong `[current_cefr, target_cefr]`), score 1–10 theo `specific_target`, **compose 30 slot** (Mode A pick
  nguyên bản / Mode B ráp từ element library, cap 30% Mode B), sinh `roadmap_summary` + **4 checkpoint** + `pool_coverage`.
  Mọi vocab/phrase/mission có `source_element_id` — LLM **không sáng tác text**. (src: `tong-hop-lp-ver1.md` §1–3)
- **Pool**: 720 lessons + element library (8 context × 5 topic × 3 scenario × 6 CEFR). (src: cùng file §1)
- **CEFR jump table** (số bài/bậc, cộng dồn khi nhảy nhiều bậc): A1→A2 **50** · A2→B1 **100** · B1→B2/B2→C1/C1→C2 **125** · maintain **40**. (src: §1.1)
- **Rolling +1**: pass bài N → gen full content N+3 (buffer luôn 3 ahead). Mode A pull nguyên bản; Mode B ráp `source_elements`; cả hai kèm LLM Call #2 mascot intro. Queue tuần tự, skeleton "Đang chuẩn bị…". (src: §4.1)
- **Pass gates** (src: `logic-update-lp-checkpoint-v2.md` §1):
  - PASS LESSON ⇔ `L_score ≥ 50`. Fail → **bài làm thêm 🔴** cùng scenario, đổi vocab/phrase theo error log; max 2/node gốc; 🔴 **count vào `total_lessons`**; sau 2 lần force unlock + LLM re-expose điểm yếu.
  - PASS LEVEL ⇔ completion ≥ **70%** subset CEFR AND `L_avg ≥ T_L[X]` → skip phần còn lại, jump CEFR kế. Fail (chỉ check ở 100%) → **Remedial 5 bài** focus weakest_dim, 1 vòng; vẫn fail → `not_mastered`, cho qua.
  - PASS TARGET ⇔ `lessons_completed == total` AND pass level `target_cefr`.
- **Sequential gate** (no skip) + **Spaced repetition** do LLM tự quyết (constraint: 1 vocab ≤ 3 lần/10 bài kế). (src: §1.6)
- **Weekly review** (CN 23:59 / sáng T2): điều chỉnh **LPW tuần sau** theo `velocity_ratio = done/lpw_cur` + `avg_L`
  (≥1.2 & ≥65 → +1; ≤0.6 hoặc <50 → −1; min 3, max 21); tính `needed_lpw_to_finish` + alignment (behind/on_track/ahead) +
  `projected_completion_date`; **off-track retarget** khi `days_since_last_lesson ≥ 7` (blocking modal: keep/retarget/dismiss). (src: `tong-hop-lp-ver1.md` §4.6)
- **Lessons-per-week (Lw)** (src: `logic-lesson-per-week.md`): Lw **derived** `ceil(N_remaining/weeks_remaining)`, hiển thị box
  "Mục tiêu tuần này" ở Home; **chỉ cảnh báo khi Lw > 30** (chốt — `decisions/0005`, ghi đè ngưỡng 18 trong doc) → LLM gợi ý hạ target / dời deadline (fallback rule-based khi LLM fail >5s); no escalation.
- **Checkpoints** (4, sinh ở OB): hiển **plain marker** trên path (không status visual), passive achieve khi `overall[target_dim] ≥ target_score`. `cp_name` ≤40 ký tự, bám `specific_target`, cấm số/dim-name/generic. (src: `tong-hop-lp-ver1.md` §3.5, §4.7)
- **Achievement / Wins** (tới 61): 5 Quality + **36 Per-Dim×CEFR** (≥5 lessons CEFR đó AND `dim_subset_avg ≥ threshold`) + 4 Streak (5/10/25/50 pass liên tiếp) + 4 Path Progress (25/50/75/100%) + 6 CEFR Halfway + 6 CEFR Mastered. Display max 3 inline/event theo priority. (src: `logic-update-lp-checkpoint-v2.md` §2–3, §A, §E)
- **Pool coverage**: đo % pool đáp ứng `specific_target` (80/20 high/medium) → `gap_summary` + `missing_topics_hint` cho content team. (src: `tong-hop-lp-ver1.md` §3.7)
- **Rebuild** (full drop upcoming, giữ history) khi re-target / manual change. (src: §4.8)

## Ngoài phạm vi (do nơi khác sở hữu)
- Render snake path / node UI → `home`. Checkpoint bubble UI + badge/streak → `gamification`. Phân loại Starter/Active/Behind/Off-pace cho CTA → `report`. "Help me decide" duration → `onboarding`. Chấm `L_score`/6-dim per lesson → `lesson-summary` + engine chấm điểm (`ai-speaking`).

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → **thật (client)**: `POST /learning/onboarding` (init + re-target → tăng `pathVersion`), `GET /learning/lessons`, `GET /auth/me` (weekly target). ⚠️ Phần lớn engine logic (rolling, pass gate, weekly review) là **server-side**, không có endpoint client riêng; các shape LLM/persistence ở mục PROPOSED của `schema.sql`.
- `contracts/db/schema.sql` → domain: `LearningPath`, `LearningPathLesson`, `LearningPathCheckpoint`, `LearningPathLessonDetail`. **PROPOSED**: `user_wins`, `level_check_history`, `user_progress.dim_avg` + JSON state (path items, checkpoints, lpw_history, pool_coverage, retarget_events).
- `contracts/design/tokens.json` → palette checkpoint/path (qua `home`/`gamification`).

## Tiêu chí nghiệm thu (← cổng CI — BA spec, chưa gate được bằng máy)
- [ ] AC1: INIT sinh **batch 30 bài đầu** (= số HIỂN THỊ; tổng path thật = CEFR jump-table — `decisions/0005`) (≤30% Mode B), mỗi slot có `source_element_id`; LLM Call #1 fail → fallback rule-based vẫn cho vào Paywall.
- [ ] AC2: PASS LESSON gate ở `L_score ≥ 50`; fail chèn 🔴 (max 2/node) đếm vào `total_lessons`.
- [ ] AC3: PASS LEVEL ở ≥70% subset + `L_avg ≥ T_L[X]` → skip phần còn lại, jump CEFR; fail → Remedial 5 bài 1 vòng.
- [ ] AC4: Lw derived đúng `ceil(N_remaining/weeks_remaining)`; **chỉ** Lw>30 mới gọi LLM gợi ý; fallback khi LLM timeout.
- [ ] AC5: Weekly review điều chỉnh LPW theo `velocity_ratio`+`avg_L` (min 3/max 21); off-track modal khi nghỉ ≥7 ngày.
- [ ] AC6: Wins trao 1 lần/win; Per-Dim star chỉ fire khi ≥5 lessons CEFR đó; display max 3 inline/event theo priority.

## Đã chốt (2026-06-04 — xem `decisions/0005`)
- **`total_lessons` = CEFR jump-table** (50/100/125/maintain 40, cộng dồn multi-level) — độ dài lộ trình thật. **"30 bài" chỉ là batch HIỂN THỊ** ở Plan Reveal + lô reveal đầu; app reveal dần phần còn lại (rolling).
- **LPW auto theo CEFR** (A1=3, A2=4, B1/B2/C1=5), user không chọn; **cảnh báo khi > 30 bài/tuần** (ghi đè 18). Weekly review vẫn auto-adjust ±1 (min 3 / max 21).
- **Bỏ `study_days_per_week`** (xem `onboarding/spec.md`). Product = **IIP506** (code repo dán nhãn IIP505 = cùng sản phẩm).

## Câu hỏi còn mở (từ tài liệu — "Open items")
- LLM model (Gemini Flash vs Haiku vs GPT-4o-mini)? Rolling extend tới đâu khi gần done 30 bài?
- Threshold weekly review (`velocity_ratio` 1.2/0.6, `avg_L` 65/50) có cần calibrate theo CEFR?
- Mode B cap 30% có nên scale theo coverage? Element library schema chi tiết (content team).
- Múi giờ cron CN (device vs UTC+7)? `overall_score` định nghĩa (L_score running avg vs E_score)?
- C2 threshold 0.90 — A/B post-launch. Per-Dim threshold uniform vs per-dim?

## Versions / Changelog
| Version | Flag | Trạng thái | Tóm tắt | Decision |
|---|---|---|---|---|
| LP v3 (sizing) | `feature.learning-path` | draft (BA) | init 30 bài + Mode A/B + 4 CP + pool coverage | `decisions/0004-learning-engine-logic.md` |
| checkpoint v5.1 | — | draft (BA) | pass level ở 70% subset, bỏ dim_avg gate, 61 wins | `decisions/0004-learning-engine-logic.md` |
| Lw (lessons-per-week) | — | draft (BA) | Lw derived, weekly cron | `decisions/0004-learning-engine-logic.md` |
| reconcile | `feature.learning-path` | accepted | total=CEFR jump-table (30=display), LPW auto + cảnh báo >30, bỏ study_days, product=IIP506 | `decisions/0005-lp-lpw-onboarding-iip506.md` |
