# 0005 — Chốt mô hình Learning Path / LPW / Onboarding (hợp nhất v3 ↔ help-me-decide) + product = IIP506

- **Date:** 2026-06-04
- **Status:** accepted
- **Deciders:** trungpt (PM)
- **Source:** quyết định trong chat khi review harvest logic-docs. Giải mâu thuẫn giữa
  `tong-hop-lp-ver1.md` (v3, locked 2026-05-15) và `help-me-decide-spec.md` (2026-06-03) +
  `logic-lesson-per-week.md`.

## Decision

1. **Tổng số bài lộ trình = jump-table CEFR theo gap** (A1→A2 = 50, A2→B1 = 100,
   B1→B2 / B2→C1 / C1→C2 = 125 mỗi bậc; maintain = 40; multi-level cộng dồn).
   Đây là `total_lessons` **thật**, quyết định lộ trình trong app.
   - **"30 bài" chỉ là batch HIỂN THỊ** ở cuối onboarding (Plan Reveal) và là lô reveal đầu
     tiên. App reveal dần phần còn lại (rolling). **Bỏ khái niệm "30 fixed total"** của v3.

2. **LPW (`lessons_per_week`) auto theo CEFR** (A1 = 3, A2 = 4, B1/B2/C1 = 5) — user **không**
   tự chọn. **Ngưỡng cảnh báo = > 30 bài/tuần** (theo logic mới nhất, khớp client iOS
   `targetPerWeek > 30`). Ghi đè đề xuất ngưỡng 18 trong `logic-lesson-per-week.md`
   (18 có cơ sở NCKH nhưng PM chọn 30). Weekly review vẫn auto-adjust ±1 (min 3 / max 21).

3. **Bỏ `study_days_per_week`** khỏi onboarding và mọi công thức (mâu thuẫn với
   `lessons_per_week`). UI hiển **"X bài/tuần"**, không dùng "bài/ngày". Bỏ luôn
   `lessons_per_day_avg` và cap `LPW = study_days × 3`.

4. **Product chốt = IIP506** (Languoso). Repo code iOS dán nhãn **IIP505** — **cùng một sản
   phẩm** (IIP505 = số hiệu code/đời trước; IIP506 = product/spec hiện hành). Khi gặp "IIP505"
   trong code và "IIP506" trong doc, hiểu là một.

## Why
Hai tài liệu mô tả hai hướng: v3 (khoá 15/05) = "30 bài fixed + user chọn study_days + LPW
3–21"; help-me-decide (03/06) = "tổng theo CEFR + bỏ study_days + LPW auto". PM **hợp nhất**:
lấy onboarding mới (CEFR-based, bỏ study_days, LPW auto) **và** giữ engine v3 (compose Mode A/B,
LLM, weekly review, checkpoints). "30" là số hiển thị, không phải tổng.

## Consequences
- `features/learning-path/spec.md`: `total_lessons` = CEFR total; "30 slot" = batch hiển thị;
  Lw cảnh báo > 30; AC1/AC4 chỉnh theo.
- `features/onboarding/spec.md`: bỏ `study_days_per_week`; "Help me decide" dùng jump-table CEFR;
  LPW auto-set.
- **Còn mở** (chưa thuộc quyết định này): LLM model cụ thể; rolling extend tới đâu; các threshold
  `velocity_ratio` / `avg_L` / `progress_ratio` (chờ A/B calibrate).
