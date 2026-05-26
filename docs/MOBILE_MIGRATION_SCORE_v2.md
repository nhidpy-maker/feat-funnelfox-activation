# Mobile Migration — `POST /session/:convId/score` v1 → v2

> **Audience**: iOS / Android app teams đang tích hợp `AperoServiceKitSwift` (hoặc gọi API trực tiếp).
> **Status**: Backend đã chuyển sang shape mới. SDK Swift `main` đã update. App **phải** đổi model + UI binding.
> **Endpoint không đổi**: `POST /v1/learning/session/:conversationId/score` (HTTP 201).

---

## 1. TL;DR — Cần làm gì

1. **Đổi DTO `LessonScore`**: response không còn flat (`overallScore`, `d1Pronunciation`, …) — toàn bộ điểm gom vào `data.lessonScore { … }`.
2. **Số điểm giờ là `Double`** (0–100, có thập phân), không còn `Int`.
3. **Có thêm các block mới**: `count`, `dims` (kèm sub-scores D1a/D1b/…), `vocabScores`, `phraseScores`, `missionScores`, `weakestDim`, `weakestSubDim`.
4. **`mistakes` → `topMistakes`** (giữ shape `{ wrong, correct }`).
5. **`topTip` → `toptip`** (lowercase, 1 chữ).
6. **`lesson` và `nextLesson`** giữ nguyên vị trí — nằm cạnh `lessonScore` trong `data`.

Nếu dùng SDK Swift: chỉ cần `pod update` / bump SPM version → đổi UI code đọc `score.lessonScore.scores.lScore` thay vì `score.overallScore`.

---

## 2. Shape cũ (v1) — bỏ

```json
{
  "data": {
    "overallScore": 59,
    "d1Pronunciation": 0,
    "d2Fluency": 0,
    "d3Grammar": 80,
    "d4Vocabulary": 80,
    "d5Task": 42,
    "d6Register": 90,
    "wordCorrect": 4,
    "wordTotal": 5,
    "phraseCorrect": 1,
    "phraseTotal": 3,
    "missionCompleted": 2,
    "missionTotal": 3,
    "summary": ["..."],
    "topTip": "Practice ...",
    "mistakes": [
      { "wrong": "I work in the marketing", "correct": "I work in marketing" }
    ],
    "lesson": { ... },
    "nextLesson": { ... }
  }
}
```

## 3. Shape mới (v2) — dùng từ giờ

```json
{
  "statusCode": 201,
  "data": {
    "lessonScore": {
      "lessonId": "lesson.001",
      "scores": {
        "VScore": 70,
        "PScore": 33.33,
        "MScore": 66.67,
        "LScore": 59.17
      },
      "count": {
        "vocabCompleted": 4,
        "vocabTotal": 5,
        "phraseCompleted": 1,
        "phraseTotal": 3,
        "missionCompleted": 2,
        "missionTotal": 3,
        "topMistakesTotal": 3
      },
      "dims": {
        "D1": { "D1a": 0,  "D1b": 0,  "D1c": 0,  "score": 0 },
        "D2": { "D2a": 0,  "D2b": 0,  "D2c": 0,  "score": 0 },
        "D3": { "D3a": 80, "D3b": 80,            "score": 80 },
        "D4": { "D4a": 80, "D4b": 80,            "score": 80 },
        "D5": { "D5a": 33, "D5b": 50,            "score": 42 },
        "D6": { "D6a": 90, "D6b": 90,            "score": 90 }
      },
      "vocabScores":   { "hello": 1, "name": 1, "job": 0.5, "good": 0, "thank": 1 },
      "phraseScores":  { "Hello, nice to meet you": 1, "Thank you, goodbye..": 0 },
      "missionScores": { "Introduce yourself ...": 1, "Ask the interviewer ...": 0 },
      "weakestDim": "D1",
      "weakestSubDim": "D1a",
      "summary": [
        "Used polite greetings and professional vocabulary effectively",
        "Said 'I work in the marketing' instead of 'I work in marketing'"
      ],
      "toptip": "Practice using the target phrases ...",
      "topMistakes": [
        { "wrong": "I work in the marketing", "correct": "I work in marketing" }
      ]
    },
    "lesson":     { "scenarioTitle": "...", "contextName": "Work", "topicName": "...", "level": "A1" },
    "nextLesson": { "lessonId": "...", "scenarioTitle": "...", "contextName": "...", "topicName": "...", "level": "A2" }
  }
}
```

> `nextLesson` = `null` khi không còn bài kế (LP: đã hết path; Explore: đang ở C2).
> `weakestDim` / `weakestSubDim` có thể `null` khi chưa đủ dữ liệu.
> `toptip` có thể `null`.

---

## 4. Mapping field — v1 → v2

| v1 (cũ)              | v2 (mới)                                              | Kiểu      | Ghi chú |
|----------------------|-------------------------------------------------------|-----------|---------|
| `overallScore`       | `lessonScore.scores.LScore`                           | `Double`  | 0–100, float |
| —                    | `lessonScore.scores.VScore`                           | `Double`  | mới (vocab) |
| —                    | `lessonScore.scores.PScore`                           | `Double`  | mới (phrase) |
| —                    | `lessonScore.scores.MScore`                           | `Double`  | mới (mission) |
| `d1Pronunciation`    | `lessonScore.dims.D1.score`                           | `Double`  | + sub `D1a/D1b/D1c` |
| `d2Fluency`          | `lessonScore.dims.D2.score`                           | `Double`  | + sub `D2a/D2b/D2c` |
| `d3Grammar`          | `lessonScore.dims.D3.score`                           | `Double`  | + sub `D3a/D3b` |
| `d4Vocabulary`       | `lessonScore.dims.D4.score`                           | `Double`  | + sub `D4a/D4b` |
| `d5Task`             | `lessonScore.dims.D5.score`                           | `Double`  | + sub `D5a/D5b` |
| `d6Register`         | `lessonScore.dims.D6.score`                           | `Double`  | + sub `D6a/D6b` |
| `wordCorrect`        | `lessonScore.count.vocabCompleted`                    | `Int`     | đổi tên |
| `wordTotal`          | `lessonScore.count.vocabTotal`                        | `Int`     | đổi tên |
| `phraseCorrect`      | `lessonScore.count.phraseCompleted`                   | `Int`     | đổi tên |
| `phraseTotal`        | `lessonScore.count.phraseTotal`                       | `Int`     | — |
| `missionCompleted`   | `lessonScore.count.missionCompleted`                  | `Int`     | — |
| `missionTotal`       | `lessonScore.count.missionTotal`                      | `Int`     | — |
| —                    | `lessonScore.count.topMistakesTotal`                  | `Int`     | mới |
| —                    | `lessonScore.lessonId`                                | `String`  | mới — ref lesson vừa hoàn thành |
| —                    | `lessonScore.vocabScores` (map `word → 0..1`)         | `[String: Double]` | mới — chi tiết per-vocab |
| —                    | `lessonScore.phraseScores` (map `phrase → 0..1`)      | `[String: Double]` | mới |
| —                    | `lessonScore.missionScores` (map `mission → 0..1`)    | `[String: Double]` | mới |
| —                    | `lessonScore.weakestDim`                              | `String?` | mới — `"D1"`…`"D6"` |
| —                    | `lessonScore.weakestSubDim`                           | `String?` | mới — `"D1a"`… |
| `summary`            | `lessonScore.summary`                                 | `[String]`| giữ nguyên |
| `topTip`             | `lessonScore.toptip`                                  | `String?` | **đổi tên** (lowercase) |
| `mistakes[]`         | `lessonScore.topMistakes[]`                           | `[{wrong,correct}]` | đổi tên |
| `lesson`             | `lesson` (cùng cấp với `lessonScore`)                 | object    | không đổi nội dung |
| `nextLesson`         | `nextLesson` (cùng cấp với `lessonScore`)             | object?   | không đổi nội dung |

---

## 5. iOS — dùng SDK `AperoServiceKitSwift`

### 5.1 Bump version

```
.package(url: "https://.../AperoServiceKitSwift.git", from: "<bản v2-score>")
```

### 5.2 Gọi API (không đổi)

```swift
let resp = try await learning.scoreLesson(conversationId: convId)
// resp: ApiResponse<LessonScore>
let score = resp.data
```

### 5.3 Đọc field — đổi binding

```swift
// OLD ❌
label.text  = "\(score.overallScore)"
d1Bar.value = Float(score.d1Pronunciation)
tipLabel.text = score.topTip
let mistakes = score.mistakes ?? []

// NEW ✅
let s = score.lessonScore
label.text  = String(format: "%.1f", s.scores.lScore)         // Double
d1Bar.value = Float(s.dims.d1.score)
tipLabel.text = s.toptip
let mistakes = s.topMistakes

// Các block mới:
let vocabRows  = s.vocabScores.sorted { $0.key < $1.key }     // [(word, 0..1)]
let weakBadge  = s.weakestSubDim ?? s.weakestDim ?? ""
let vocabDone  = "\(s.count.vocabCompleted)/\(s.count.vocabTotal)"

// Sub-dim của D1:
let d1a = s.dims.d1.subScores["D1a"] ?? 0
```

### 5.4 Type cheat sheet (Swift)

```
LessonScore
├── lessonScore: LessonScoreDetail
│   ├── lessonId: String
│   ├── scores: { vScore, pScore, mScore, lScore } (Double)
│   ├── count:  { vocabCompleted, vocabTotal, phraseCompleted, phraseTotal,
│   │            missionCompleted, missionTotal, topMistakesTotal } (Int)
│   ├── dims:   { d1, d2, d3, d4, d5, d6 } — mỗi cái là LessonScoreDim
│   │            ├── score: Double
│   │            └── subScores: [String: Double]   // "D1a", "D1b", ...
│   ├── vocabScores:  [String: Double]   // 0...1
│   ├── phraseScores: [String: Double]   // 0...1
│   ├── missionScores:[String: Double]   // 0...1
│   ├── weakestDim:    String?
│   ├── weakestSubDim: String?
│   ├── summary: [String]
│   ├── toptip:  String?
│   └── topMistakes: [LessonScoreMistake]   // { wrong, correct }
├── lesson:     LessonScoreLessonInfo?
└── nextLesson: LessonScoreNextLesson?
```

---

## 6. Android / gọi API trực tiếp

Backend giữ cùng JSON key như shape mới ở §3. Đề xuất model Kotlin:

```kotlin
@Serializable
data class LessonScoreResponse(
    val lessonScore: LessonScoreDetail,
    val lesson: LessonInfo? = null,
    val nextLesson: NextLesson? = null,
)

@Serializable
data class LessonScoreDetail(
    val lessonId: String,
    val scores: Scores,
    val count: Counts,
    val dims: Dims,
    val vocabScores: Map<String, Double> = emptyMap(),
    val phraseScores: Map<String, Double> = emptyMap(),
    val missionScores: Map<String, Double> = emptyMap(),
    val weakestDim: String? = null,
    val weakestSubDim: String? = null,
    val summary: List<String> = emptyList(),
    val toptip: String? = null,
    val topMistakes: List<Mistake> = emptyList(),
)

@Serializable
data class Scores(
    @SerialName("VScore") val vScore: Double,
    @SerialName("PScore") val pScore: Double,
    @SerialName("MScore") val mScore: Double,
    @SerialName("LScore") val lScore: Double,
)

@Serializable
data class Dims(
    @SerialName("D1") val d1: Dim,
    @SerialName("D2") val d2: Dim,
    @SerialName("D3") val d3: Dim,
    @SerialName("D4") val d4: Dim,
    @SerialName("D5") val d5: Dim,
    @SerialName("D6") val d6: Dim,
)

// Dim có shape động: { "score": X, "D1a": X, "D1b": X, ... }
// → decode JsonObject rồi tách "score" khỏi các sub-keys.
```

> Lưu ý: 4 điểm tổng dùng key **viết hoa** (`VScore`, `PScore`, `MScore`, `LScore`); 6 dimension dùng key viết hoa (`D1`–`D6`); sub-dim viết thường thêm hậu tố (`D1a`, `D3b`…). `toptip` viết liền, lowercase.

---

## 7. UI — gợi ý chỗ cần đổi

| Màn hình            | Cũ                                  | Mới                                                   |
|---------------------|-------------------------------------|-------------------------------------------------------|
| Result — vòng tròn  | `overallScore` (Int)                | `scores.LScore` (Double, format 1 chữ số thập phân)   |
| Result — 6 dim chart| `d1…d6Pronunciation` Int            | `dims.D1.score … dims.D6.score` Double                |
| Result — counts     | `wordCorrect/wordTotal`             | `count.vocabCompleted/vocabTotal`                     |
| Result — top tip    | `topTip`                            | `toptip` (cẩn thận chính tả: lowercase, không camel)  |
| Result — mistakes   | `mistakes`                          | `topMistakes`                                         |
| Result — vocab list | (chưa có)                           | `vocabScores` map → list `(word, 0..1)`               |
| Result — phrase list| (chưa có)                           | `phraseScores` map                                    |
| Result — mission list| (chưa có)                          | `missionScores` map                                   |
| Result — weak badge | (chưa có)                           | `weakestSubDim ?? weakestDim`                         |
| Sub-dim breakdown   | (chưa có)                           | `dims.D{n}.subScores["D{n}a"|"D{n}b"|…]`              |

---

## 8. Checklist QA mobile

- [ ] Parse được response mới mà không crash khi `weakestDim`, `weakestSubDim`, `toptip`, `nextLesson` = `null`.
- [ ] `LScore` hiển thị có thập phân (không bị truncate về Int).
- [ ] 6 dimension chart đọc từ `dims.D{n}.score`, không còn flat field.
- [ ] Mistake list đọc từ `topMistakes` (key cũ `mistakes` không còn).
- [ ] `toptip` (lowercase) — không còn `topTip` camelCase.
- [ ] Sub-dim map (`D1a/D1b/…`) decode đúng kể cả khi backend bỏ bớt key.
- [ ] Khi `nextLesson == null` → hide nút "Next lesson" / hiện trạng thái "đã hết path".
- [ ] Vocab / phrase / mission list render đúng thứ tự ổn định (tự sort theo key nếu cần — JSON object order không đảm bảo).

---

## 9. References

- Spec: [`MOBILE_API_INTEGRATION_v2.md` §5.8 Score Lesson](./MOBILE_API_INTEGRATION_v2.md#58-score-lesson)
- SDK Swift: `Sources/AperoServiceKitSwift/Models/Learning/Score.swift`
- SDK call: `LearningService.scoreLesson(conversationId:)`
