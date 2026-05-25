# `LessonScore` DTO đổi shape — App cần sửa gì

## DTO mới

```swift
public struct LessonScore: Codable, Sendable, Equatable {
    public let overallScore: Int            // 0–100
    public let d1Pronunciation: Int
    public let d2Fluency: Int
    public let d3Grammar: Int
    public let d4Vocabulary: Int
    public let d5Task: Int
    public let d6Register: Int

    public let wordCorrect: Int?
    public let wordTotal: Int?
    public let phraseCorrect: Int?
    public let phraseTotal: Int?
    public let missionCompleted: Int?
    public let missionTotal: Int?

    public let summary: [String]
    public let topTip: String?
    public let mistakes: [LessonScoreMistake]?

    public let lesson: LessonScoreLessonInfo?
    public let nextLesson: LessonScoreNextLesson?
}

public struct LessonScoreMistake: Codable, Sendable, Equatable {
    public let wrong: String
    public let correct: String
}

public struct LessonScoreLessonInfo: Codable, Sendable, Equatable {
    public let scenarioTitle: String?
    public let contextName: String?
    public let topicName: String?
    public let level: String?            // "A1".."C2"
}

public struct LessonScoreNextLesson: Codable, Sendable, Equatable {
    public let lessonId: String?
    public let scenarioTitle: String?
    public let contextName: String?
    public let topicName: String?
    public let level: String?
}
```

## App cần sửa

### Field đổi tên (find & replace)

| Cũ                          | Mới                                                  |
| --------------------------- | ---------------------------------------------------- |
| `score.scores.lScore`       | `score.overallScore`                                 |
| `score.scores.vScore`       | `score.wordCorrect` / `score.wordTotal`              |
| `score.scores.pScore`       | `score.phraseCorrect` / `score.phraseTotal`          |
| `score.scores.mScore`       | `score.missionCompleted` / `score.missionTotal`      |
| `score.dims.d1.score`       | `score.d1Pronunciation`                              |
| `score.dims.d2.score`       | `score.d2Fluency`                                    |
| `score.dims.d3.score`       | `score.d3Grammar`                                    |
| `score.dims.d4.score`       | `score.d4Vocabulary`                                 |
| `score.dims.d5.score`       | `score.d5Task`                                       |
| `score.dims.d6.score`       | `score.d6Register`                                   |

### Field bị xoá khỏi SDK — phải refactor UI

| Field cũ (không còn)                | Hành động app phải làm                              |
| ----------------------------------- | --------------------------------------------------- |
| `score.lessonId`                    | Dùng `score.lesson?.scenarioTitle` / `level` thay   |
| `score.dims.dX.subScores`           | Xoá UI sub-dimension (D1a/D1b/...)                  |
| `score.vocabScores`                 | Xoá UI list từng vocab → score                      |
| `score.phraseScores`                | Xoá UI list từng phrase → score                     |
| `score.missionScores`               | Xoá UI list từng mission → score                    |
| `score.weakestDim` / `weakestSubDim`| Derive client-side: tìm min của `d1..d6`            |

### Field mới — nên thêm UI

| Field mới                         | UI gợi ý                                                                |
| --------------------------------- | ----------------------------------------------------------------------- |
| `score.mistakes`                  | Section "Lỗi sai" — list `wrong → correct`                              |
| `score.lesson`                    | Header score screen — title scenario + context/topic + level chip       |
| `score.nextLesson`                | CTA "Continue" → navigate tới `nextLesson.lessonId` (nil = hoàn thành) |

### Không đổi

- Signature: `client.learning.scoreLesson(conversationId:)` — y nguyên.
- `score.summary: [String]` — y nguyên.
- `score.topTip: String?` — y nguyên.
- Error codes (`ERR24` / `ERR19` / `ERR107`) — y nguyên.

### Derive "weakest dimension" client-side (nếu app cần)

```swift
extension LessonScore {
    var weakestDimension: (label: String, score: Int) {
        let items: [(String, Int)] = [
            ("Pronunciation", d1Pronunciation),
            ("Fluency",       d2Fluency),
            ("Grammar",       d3Grammar),
            ("Vocabulary",    d4Vocabulary),
            ("Task",          d5Task),
            ("Register",      d6Register)
        ]
        return items.min(by: { $0.1 < $1.1 })!
    }
}
```
