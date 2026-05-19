# Data Layer Design Guide — DTO & Entity

> Hướng dẫn thiết kế **DTO** (Data layer) và **Entity** (Domain layer) cho từng endpoint trong [MOBILE_API_INTEGRATION.md](./MOBILE_API_INTEGRATION.md).
> Đảm bảo ổn định khi backend đổi field optional, snake_case/camelCase trộn lẫn, date format ISO 8601, và stream SSE.

---

## Mục lục

- [0. Quy ước chung](#0-quy-ước-chung)
- [1. Hạ tầng dùng chung (Common Infrastructure)](#1-hạ-tầng-dùng-chung-common-infrastructure)
  - [1.1 `ApiResponse<T>` wrapper](#11-apiresponset-wrapper)
  - [1.2 `ApiErrorDTO` & mapping sang `NetworkError`](#12-apierrordto--mapping-sang-networkerror)
  - [1.3 `JSONDecoder` config (date, keys)](#13-jsondecoder-config-date-keys)
  - [1.4 Request body encoding](#14-request-body-encoding)
- [2. Auth](#2-auth)
  - [2.1 POST `/auth/login`](#21-post-authlogin)
  - [2.2 POST `/auth/refresh`](#22-post-authrefresh)
  - [2.3 GET `/auth/me`](#23-get-authme)
  - [2.4 POST `/auth/logout`](#24-post-authlogout)
- [3. Onboarding — POST `/learning/onboarding`](#3-onboarding--post-learningonboarding)
- [4. Lessons](#4-lessons)
  - [4.1 GET `/learning/lessons`](#41-get-learninglessons)
  - [4.2 GET `/learning/lessons/:id`](#42-get-learninglessonsid)
  - [4.3 GET `/learning/lessons/:id/scores`](#43-get-learninglessonsidscores)
- [5. Conversation & Session (SSE)](#5-conversation--session-sse)
  - [5.1 POST `/conversations`](#51-post-conversations)
  - [5.2 POST `/learning/session/:convId` — SSE event DTOs](#52-post-learningsessionconvid--sse-event-dtos)
  - [5.3 POST `/learning/session/:convId/quiz-eval`](#53-post-learningsessionconvidquiz-eval)
  - [5.4 POST `/learning/session/:convId/score`](#54-post-learningsessionconvidscore)
  - [5.5 POST `/learning/session/overall`](#55-post-learningsessionoverall)
  - [5.6 POST `/learning/session/:convId/timeout`](#56-post-learningsessionconvidtimeout)
- [6. Progress & Rolling Score](#6-progress--rolling-score)
  - [6.1 GET `/learning/progress`](#61-get-learningprogress)
  - [6.2 GET `/learning/rolling-score`](#62-get-learningrolling-score)
- [7. Upload — GET `/upload/presigned-url`](#7-upload--get-uploadpresigned-url)
- [8. Local Persistence — Token & User Cache](#8-local-persistence--token--user-cache)
- [9. Checklist khi thêm endpoint mới](#9-checklist-khi-thêm-endpoint-mới)

---

## 0. Quy ước chung

| Loại                            | Convention                                                                                                                          |
| ------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| **DTO file**                    | `Data/DTOs/<Domain>DTO.swift` — group theo nghiệp vụ (`AuthDTO.swift`, `LessonDTO.swift`, `SessionEventDTO.swift`…)                  |
| **DTO struct**                  | `nonisolated struct XxxDTO: Decodable, Sendable` (response) hoặc `Encodable, Sendable` (request body).                              |
| **Optional fields**             | **Luôn để optional (`?`)** cho mọi field backend có thể null/missing (xem doc, các field "null on first turn", "null = no limit"…). |
| **`toDomain()` mapper**         | Mỗi response DTO expose `func toDomain() -> XxxEntity`. Fallback giá trị mặc định ở đây (không leak `nil` lên Domain).              |
| **Entity file**                 | `Domain/Entities/<Name>.swift`.                                                                                                     |
| **Entity struct**               | `public nonisolated struct Xxx: Identifiable, Equatable, Sendable` + public init.                                                   |
| **Entity field types**          | Strong types: `URL` thay vì `String` URL, `Date` thay vì `String`, `UUID` cho `id` UUID-form, `enum` cho enum field.                |
| **ID type**                     | Backend dùng UUID string → Entity dùng `String` (hoặc `UUID` nếu chắc chắn format). KHÔNG dùng `Int` cho ID của API mới.            |
| **snake_case ↔ camelCase**      | Dùng `CodingKeys` per-DTO. KHÔNG bật global `keyDecodingStrategy = .convertFromSnakeCase` vì backend trộn 2 style.                  |
| **Date**                        | Backend trả ISO 8601 (`2026-05-18T10:30:00.000Z`). Decode bằng `JSONDecoder.dateDecodingStrategy = .iso8601` + custom fallback.     |
| **Repository protocol**         | `Domain/Repositories/XxxRepository.swift` — `Sendable`, async throws, trả về Entity.                                                |
| **Repository impl**             | `Data/Repositories/XxxRepositoryImpl.swift` — gọi DataSource, map DTO → Entity.                                                     |
| **Remote DataSource**           | `Data/DataSources/Remote/XxxRemoteDataSource.swift` — protocol + Implementation, build `APIEndpoint`, gọi `APIClient`, trả DTO.     |
| **UseCase**                     | `Domain/UseCases/<Verb><Noun>UseCase.swift` — conform `UseCase` protocol, `Input: Sendable`, `Output: Sendable`.                    |
| **Không leak DTO lên Domain**   | ViewModels chỉ thấy Entity. Nếu Entity cần field UI-only (như màu), tạo struct mapping ở Presentation.                              |

**Folder layout sau khi hoàn thiện:**

```
Data/
  Network/             # APIClient, Endpoint, NetworkError, HTTPMethod (đã có)
  DTOs/
    Common/
      ApiResponse.swift
      ApiErrorDTO.swift
    Auth/
      LoginDTO.swift
      RefreshTokenDTO.swift
      UserDTO.swift
    Onboarding/
      OnboardingRequestDTO.swift
    Lesson/
      LessonSummaryDTO.swift
      LessonDetailDTO.swift
      LessonScoreHistoryDTO.swift
    Session/
      ConversationDTO.swift
      SessionTurnRequestDTO.swift
      SessionEventDTO.swift          # Tất cả SSE event types
      QuizEvalDTO.swift
      LessonScoreDTO.swift
      OverallProfileDTO.swift
      TimeoutDTO.swift
    Progress/
      ProgressDTO.swift
      RollingScoreDTO.swift
    Upload/
      PresignedUrlDTO.swift
  DataSources/Remote/
    AuthRemoteDataSource.swift
    OnboardingRemoteDataSource.swift
    LessonRemoteDataSource.swift
    SessionRemoteDataSource.swift    # bao gồm SSE streaming API riêng
    ProgressRemoteDataSource.swift
    UploadRemoteDataSource.swift
  Repositories/
    AuthRepositoryImpl.swift
    OnboardingRepositoryImpl.swift
    LessonRepositoryImpl.swift
    SessionRepositoryImpl.swift
    ProgressRepositoryImpl.swift
    UploadRepositoryImpl.swift

Domain/
  Entities/
    AuthSession.swift, User.swift, CEFRLevel.swift,
    Lesson.swift, LessonDetail.swift, Mission.swift, Vocabulary.swift, Phrase.swift,
    Question.swift, QuizPayload.swift,
    Conversation.swift,
    LessonTurn.swift, StreamChunk.swift, TTSStatus.swift, StreamEnd.swift, SessionEvent.swift,
    QuizEvalResult.swift, LessonScore.swift, OverallProfile.swift,
    Progress.swift, RollingScore.swift, LessonScoreHistory.swift,
    PresignedUpload.swift
  Repositories/        # protocols (Sendable, async throws)
  UseCases/
```

---

## 1. Hạ tầng dùng chung (Common Infrastructure)

### 1.1 `ApiResponse<T>` wrapper

Doc nói rõ: *"Always read from `data`. Ignore top-level wrapper fields for business logic."*

→ Mọi response non-SSE đều bọc trong wrapper `{ statusCode, message, data, timestamp, path, traceId }`.

```swift
// Data/DTOs/Common/ApiResponse.swift
import Foundation

nonisolated struct ApiResponse<T: Decodable & Sendable>: Decodable, Sendable {
    let statusCode: Int
    let message: String?
    let data: T?
    let timestamp: String?
    let path: String?
    let traceId: String?
}
```

**Cách dùng trong DataSource** — luôn decode `ApiResponse<DTO>`, không decode trực tiếp `DTO`:

```swift
let response: ApiResponse<LoginResponseDTO> = try await apiClient.request(endpoint)
guard let data = response.data else { throw NetworkError.decoding(...) }
return data
```

> **Lưu ý:** Nếu endpoint trả `data: null` (logout, onboarding success), khai báo `LogoutResponseDTO`/`OnboardingResponseDTO` rỗng hoặc dùng `ApiResponse<EmptyDTO>` (xem dưới).

```swift
nonisolated struct EmptyDTO: Decodable, Sendable {}
```

### 1.2 `ApiErrorDTO` & mapping sang `NetworkError`

Doc trả error format khác với success, **không có** `data`:

```json
{ "statusCode": 401, "message": "...", "errorCode": "ERR108", "timestamp": "...", "path": "...", "correlationId": "..." }
```

```swift
// Data/DTOs/Common/ApiErrorDTO.swift
nonisolated struct ApiErrorDTO: Decodable, Sendable {
    let statusCode: Int
    let message: String?
    let errorCode: String?       // "ERR108", "ERR15", v.v.
    let timestamp: String?
    let path: String?
    let correlationId: String?
}
```

**Mở rộng `NetworkError`** để mang `errorCode`:

```swift
// Data/Network/NetworkError.swift — thêm case mới
public enum NetworkError: Error, Sendable {
    case transport(Error)
    case invalidResponse
    case http(statusCode: Int, data: Data)
    case decoding(Error)
    case invalidURL
    case api(ApiErrorDTO)        // ← thêm
}
```

Trong `APIClient.request`, khi `statusCode >= 400` thử decode `ApiErrorDTO` trước khi fallback `.http`:

```swift
guard (200..<300).contains(http.statusCode) else {
    if let apiError = try? decoder.decode(ApiErrorDTO.self, from: data) {
        throw NetworkError.api(apiError)
    }
    throw NetworkError.http(statusCode: http.statusCode, data: data)
}
```

**Tại sao quan trọng:** Token refresh strategy (mục 4 trong doc API) check theo `errorCode` (`ERR108` vs `ERR15` vs `ERR109`), không phải HTTP status đơn thuần.

### 1.3 `JSONDecoder` config (date, keys)

```swift
// Đăng ký trong ServiceModule.swift
extension Container {
    var apiClient: Factory<APIClientProtocol> {
        self {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601WithFractional()  // helper bên dưới
            // KHÔNG set keyDecodingStrategy — dùng CodingKeys per DTO
            return APIClient(
                baseURL: URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai")!,
                decoder: decoder
            )
        }.singleton
    }
}

extension JSONDecoder.DateDecodingStrategy {
    static func iso8601WithFractional() -> JSONDecoder.DateDecodingStrategy {
        .custom { decoder in
            let container = try decoder.singleValueContainer()
            let raw = try container.decode(String.self)
            let formatters: [ISO8601DateFormatter] = [
                {
                    let f = ISO8601DateFormatter()
                    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                    return f
                }(),
                {
                    let f = ISO8601DateFormatter()
                    f.formatOptions = [.withInternetDateTime]
                    return f
                }()
            ]
            for f in formatters {
                if let d = f.date(from: raw) { return d }
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid date: \(raw)"
            )
        }
    }
}
```

### 1.4 Request body encoding

```swift
// Helper extension
extension Encodable {
    func jsonBody(_ encoder: JSONEncoder = .snakeCase) throws -> Data {
        try encoder.encode(self)
    }
}

extension JSONEncoder {
    static let snakeCase: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        return e
    }()

    static let camelCase: JSONEncoder = {
        JSONEncoder()
    }()
}
```

Onboarding body dùng snake_case (`user_name`, `current_cefr`); session turn body dùng camelCase (`audioUrl`) — chọn encoder theo từng endpoint. **Nếu DTO body có CodingKeys riêng, dùng `JSONEncoder.camelCase` (không strategy) để tránh double-convert.**

---

## 2. Auth

### 2.1 POST `/auth/login`

**Request DTO**

```swift
// Data/DTOs/Auth/LoginDTO.swift
nonisolated struct LoginRequestDTO: Encodable, Sendable {
    let deviceId: String
}
```

**Response DTO**

```swift
nonisolated struct LoginResponseDTO: Decodable, Sendable {
    let accessToken: String
    let refreshToken: String
    let user: UserDTO

    func toDomain() -> AuthSession {
        AuthSession(
            accessToken: accessToken,
            refreshToken: refreshToken,
            user: user.toDomain()
        )
    }
}
```

**UserDTO** (dùng chung cho login + `/auth/me`)

```swift
// Data/DTOs/Auth/UserDTO.swift
nonisolated struct UserDTO: Decodable, Sendable {
    let id: String
    let deviceId: String
    let displayName: String?
    let nativeLocale: String?
    let targetLanguageId: String?
    let currentLevelId: String?
    let onboardingCompletedAt: Date?      // null nếu chưa onboarding
    let isActive: Bool
    let createdAt: Date

    func toDomain() -> User {
        User(
            id: id,
            deviceId: deviceId,
            displayName: displayName,
            nativeLocale: nativeLocale,
            targetLanguageId: targetLanguageId,
            currentLevelId: currentLevelId,
            isOnboardingCompleted: onboardingCompletedAt != nil,
            onboardingCompletedAt: onboardingCompletedAt,
            isActive: isActive,
            createdAt: createdAt
        )
    }
}
```

**Entities**

```swift
// Domain/Entities/User.swift
public nonisolated struct User: Identifiable, Equatable, Sendable {
    public let id: String
    public let deviceId: String
    public let displayName: String?
    public let nativeLocale: String?
    public let targetLanguageId: String?
    public let currentLevelId: String?
    public let isOnboardingCompleted: Bool
    public let onboardingCompletedAt: Date?
    public let isActive: Bool
    public let createdAt: Date
    public init(/*…*/) { /* gán */ }
}

// Domain/Entities/AuthSession.swift
public nonisolated struct AuthSession: Equatable, Sendable {
    public let accessToken: String
    public let refreshToken: String
    public let user: User
    public init(/*…*/) { /* gán */ }
}
```

> **Lưu ý:** `accessToken`/`refreshToken` KHÔNG `Codable` ra ngoài Domain — đừng cache `AuthSession` thẳng. Token lưu vào Keychain (xem §8).

---

### 2.2 POST `/auth/refresh`

```swift
nonisolated struct RefreshTokenResponseDTO: Decodable, Sendable {
    let accessToken: String
    let refreshToken: String

    func toDomain() -> TokenPair {
        TokenPair(accessToken: accessToken, refreshToken: refreshToken)
    }
}

public nonisolated struct TokenPair: Equatable, Sendable {
    public let accessToken: String
    public let refreshToken: String
    public init(accessToken: String, refreshToken: String) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
    }
}
```

> **Quan trọng:** Endpoint này gửi **refresh token** trong header `Authorization` (KHÔNG dùng access token). DataSource cần override header thay vì để interceptor mặc định.

---

### 2.3 GET `/auth/me`

Dùng lại `UserDTO` ở §2.1. Repository chỉ cần:

```swift
func fetchCurrentUser() async throws -> User
```

---

### 2.4 POST `/auth/logout`

`data: null` → dùng `ApiResponse<EmptyDTO>`. Không cần Entity. Repository signature:

```swift
func logout() async throws   // chỉ throws, không trả gì
```

---

## 3. Onboarding — POST `/learning/onboarding`

**Request DTO** (snake_case)

```swift
// Data/DTOs/Onboarding/OnboardingRequestDTO.swift
nonisolated struct OnboardingRequestDTO: Encodable, Sendable {
    let userName: String?
    let age: Int?
    let currentCefr: String       // REQUIRED — A1/A2/B1/B2/C1/C2
    let targetCefr: String?
    let specificTarget: String?
    let topics: [String]?
    let deadlineWeeks: Int?
    let studyDaysPerWeek: Int?
    let lessonsPerWeek: Int?
    let persona: String?
    let accent: String?
    let feedbackStyle: String?
    let l1Language: String?

    enum CodingKeys: String, CodingKey {
        case userName = "user_name"
        case age
        case currentCefr = "current_cefr"
        case targetCefr = "target_cefr"
        case specificTarget = "specific_target"
        case topics
        case deadlineWeeks = "deadline_weeks"
        case studyDaysPerWeek = "study_days_per_week"
        case lessonsPerWeek = "lessons_per_week"
        case persona
        case accent
        case feedbackStyle = "feedback_style"
        case l1Language = "l1_language"
    }
}
```

**CEFR enum** — Entity-side:

```swift
public enum CEFRLevel: String, CaseIterable, Sendable, Codable {
    case a1 = "A1", a2 = "A2", b1 = "B1", b2 = "B2", c1 = "C1", c2 = "C2"
}
```

Response: `data: null` → `ApiResponse<EmptyDTO>`.

> **Side effect** không trả qua response (`UserLessonProgress` tạo background) → sau khi onboarding xong, FORCE call lại `GET /auth/me` để refresh `currentLevelId` + `onboardingCompletedAt`, rồi reload `/learning/lessons`.

---

## 4. Lessons

### 4.1 GET `/learning/lessons`

```swift
// Data/DTOs/Lesson/LessonSummaryDTO.swift
nonisolated struct LessonSummaryDTO: Decodable, Sendable {
    let id: String
    let lessonRef: String
    let missions: [MissionDTO]
    let status: String                   // "AVAILABLE" / "LOCKED" / "COMPLETED"
    let unlockedAt: Date?
    let completedAt: Date?
    let lastScore: LessonLastScoreDTO?
    let scenario: ScenarioDTO
    let context: NamedRefDTO
    let topic: NamedRefDTO

    func toDomain() -> LessonSummary {
        LessonSummary(
            id: id,
            ref: lessonRef,
            missions: missions.map { $0.toDomain() },
            status: LessonStatus(rawValue: status) ?? .locked,
            unlockedAt: unlockedAt,
            completedAt: completedAt,
            lastScore: lastScore?.toDomain(),
            scenario: scenario.toDomain(),
            context: context.toDomain(),
            topic: topic.toDomain()
        )
    }
}

nonisolated struct MissionDTO: Decodable, Sendable {
    let id: String
    let title: String
    let intro: String?

    func toDomain() -> Mission {
        Mission(id: id, title: title, intro: intro)
    }
}

nonisolated struct ScenarioDTO: Decodable, Sendable {
    let id: String
    let title: String
    let description: String?
    let backgroundImg: String?      // chỉ có ở lesson detail

    func toDomain() -> Scenario {
        Scenario(
            id: id,
            title: title,
            description: description,
            backgroundImageUrl: backgroundImg.flatMap(URL.init(string:))
        )
    }
}

nonisolated struct NamedRefDTO: Decodable, Sendable {
    let id: String
    let name: String
    func toDomain() -> NamedRef { NamedRef(id: id, name: name) }
}

nonisolated struct LessonLastScoreDTO: Decodable, Sendable {
    let overallScore: Int
    let d1Pronunciation: Int
    let d2Fluency: Int
    let d3Grammar: Int
    let d4Vocabulary: Int
    let d5Task: Int
    let d6Register: Int
    let topTip: String?

    func toDomain() -> LessonLastScore { /* ... */ }
}
```

**Response wrapper:** `[LessonSummaryDTO]` nằm trong `data: [...]`. Dùng `ApiResponse<[LessonSummaryDTO]>`.

**Entities**

```swift
public enum LessonStatus: String, Sendable, Codable {
    case available = "AVAILABLE"
    case locked = "LOCKED"
    case completed = "COMPLETED"
}

public nonisolated struct LessonSummary: Identifiable, Equatable, Sendable {
    public let id: String
    public let ref: String
    public let missions: [Mission]
    public let status: LessonStatus
    public let unlockedAt: Date?
    public let completedAt: Date?
    public let lastScore: LessonLastScore?
    public let scenario: Scenario
    public let context: NamedRef
    public let topic: NamedRef
    public init(/*…*/) { /* … */ }
}
```

---

### 4.2 GET `/learning/lessons/:id`

DTO chứa lesson detail + vocab + phrases + questions (3 quiz types).

```swift
nonisolated struct LessonDetailDTO: Decodable, Sendable {
    let id: String
    let lessonRef: String
    let intro: String?
    let timeTalk: Int?            // null = no limit
    let timeQuiz: Int?
    let scenario: ScenarioDTO
    let level: LevelDTO
    let missions: [MissionDTO]
    let vocabulary: [VocabularyDTO]
    let phrases: [PhraseDTO]
    let questions: [QuestionDTO]

    func toDomain() -> LessonDetail { /* ... */ }
}

nonisolated struct LevelDTO: Decodable, Sendable {
    let code: String
    let label: String
    func toDomain() -> CEFRLevelInfo {
        CEFRLevelInfo(code: CEFRLevel(rawValue: code) ?? .a1, label: label)
    }
}

nonisolated struct VocabularyDTO: Decodable, Sendable {
    let id: String
    let vocabularyDisplay: String
    let wordType: String?
    let definitionTarget: String?
    let phonetic: String?
    let order: Int
    func toDomain() -> Vocabulary { /* ... */ }
}

nonisolated struct PhraseDTO: Decodable, Sendable {
    let id: String
    let text: String
    let audioUrl: String?         // relative S3 key, nullable
    let order: Int
    func toDomain() -> Phrase {
        Phrase(id: id, text: text, audioRelativeKey: audioUrl, order: order)
    }
}
```

**Question DTO — polymorphic payload theo `type`**

Đây là chỗ tricky: cùng key `payload` nhưng schema khác nhau theo `type`. Decode bằng `KeyedDecodingContainer` + switch:

```swift
nonisolated struct QuestionDTO: Decodable, Sendable {
    let id: String
    let type: String              // "MCQ" / "READ_ALOUD" / "SENTENCE_BUILD"
    let order: Int
    let prompt: String
    let quizTime: Int?
    let payload: QuizPayloadDTO

    enum CodingKeys: String, CodingKey { case id, type, order, prompt, quizTime, payload }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.type = try c.decode(String.self, forKey: .type)
        self.order = try c.decode(Int.self, forKey: .order)
        self.prompt = try c.decode(String.self, forKey: .prompt)
        self.quizTime = try c.decodeIfPresent(Int.self, forKey: .quizTime)

        switch type {
        case "MCQ":
            self.payload = .mcq(try c.decode(MCQPayloadDTO.self, forKey: .payload))
        case "READ_ALOUD":
            self.payload = .readAloud(try c.decode(ReadAloudPayloadDTO.self, forKey: .payload))
        case "SENTENCE_BUILD":
            self.payload = .sentenceBuild(try c.decode(SentenceBuildPayloadDTO.self, forKey: .payload))
        default:
            self.payload = .unknown
        }
    }

    func toDomain() -> Question { /* ... */ }
}

nonisolated enum QuizPayloadDTO: Sendable {
    case mcq(MCQPayloadDTO)
    case readAloud(ReadAloudPayloadDTO)
    case sentenceBuild(SentenceBuildPayloadDTO)
    case unknown
}

nonisolated struct MCQPayloadDTO: Decodable, Sendable {
    let options: [String]
    let correctIndex: Int
}

nonisolated struct ReadAloudPayloadDTO: Decodable, Sendable {
    let promptDisplay: String
    let options: [String]?        // luôn rỗng nhưng vẫn decode tránh crash
}

nonisolated struct SentenceBuildPayloadDTO: Decodable, Sendable {
    let wordGiven: [String]
    let examples: [String]

    enum CodingKeys: String, CodingKey {
        case wordGiven = "word_given"
        case examples
    }
}
```

**Domain side — discriminated union:**

```swift
public enum QuizKind: String, Sendable, Codable {
    case mcq = "MCQ"
    case readAloud = "READ_ALOUD"
    case sentenceBuild = "SENTENCE_BUILD"
}

public enum QuizContent: Equatable, Sendable {
    case mcq(options: [String], correctIndex: Int)
    case readAloud(promptDisplay: String)
    case sentenceBuild(words: [String], examples: [String])
}

public nonisolated struct Question: Identifiable, Equatable, Sendable {
    public let id: String
    public let kind: QuizKind
    public let order: Int
    public let prompt: String
    public let quizTimeSeconds: Int?
    public let content: QuizContent
    public init(/*…*/) { /* … */ }
}
```

> **Lý do tách enum thế này:** ViewModel chỉ cần `switch question.content` để render UI; không cần biết về DTO. Khi backend thêm quiz type mới, chỉ sửa DTO + enum, không phải đụng tới Domain users.

---

### 4.3 GET `/learning/lessons/:id/scores`

```swift
nonisolated struct LessonScoreHistoryDTO: Decodable, Sendable {
    let id: String
    let overallScore: Int
    let d1Pronunciation: Int
    let d2Fluency: Int
    let d3Grammar: Int
    let d4Vocabulary: Int
    let d5Task: Int
    let d6Register: Int
    let wordCorrect: Int
    let wordTotal: Int
    let phraseCorrect: Int
    let phraseTotal: Int
    let missionCompleted: Int
    let missionTotal: Int
    let summary: [String]
    let topTip: String?
    let createdAt: Date

    func toDomain() -> LessonScoreHistory { /* ... */ }
}
```

Response: `ApiResponse<[LessonScoreHistoryDTO]>` — đã sort newest-first ở backend, **không sort lại ở client** trừ khi cần.

---

## 5. Conversation & Session (SSE)

### 5.1 POST `/conversations`

```swift
nonisolated struct CreateConversationRequestDTO: Encodable, Sendable {
    let lessonId: String
}

nonisolated struct ConversationDTO: Decodable, Sendable {
    let id: String
    // … các field khác backend trả về (cần xác nhận spec, doc chỉ nói "data.id")

    func toDomain() -> Conversation { Conversation(id: id) }
}

public nonisolated struct Conversation: Identifiable, Equatable, Sendable {
    public let id: String
    public init(id: String) { self.id = id }
}
```

> **Hành động cần làm:** Hỏi backend response đầy đủ — doc chỉ nói "data.id" nhưng có thể có createdAt/status. Đánh dấu TODO trong file.

---

### 5.2 POST `/learning/session/:convId` — SSE event DTOs

**Đây là endpoint đặc biệt:** không trả JSON wrapper mà stream SSE. KHÔNG dùng `APIClient.request<T>` — viết handler riêng dùng `URLSession.bytes(for:)`.

**Request body**

```swift
nonisolated struct SessionTurnRequestDTO: Encodable, Sendable {
    let message: String?
    let audioUrl: String?

    static let opening = SessionTurnRequestDTO(message: nil, audioUrl: nil)
}
```

**Empty body (`{}`)**: Encode `SessionTurnRequestDTO(message: nil, audioUrl: nil)` với encoder không skip nulls → ra `{"message":null,"audioUrl":null}`. Doc yêu cầu `{}` → cần custom encoder skip nil hoặc thay bằng raw `Data("{}".utf8)` cho lần mở.

**Envelope chung của mọi SSE event:**

```swift
nonisolated struct SSEEnvelopeDTO: Decodable, Sendable {
    let type: String
    let stepIndex: Int
    let operationId: String?
    let timestamp: Int?
    // `data` decode riêng theo type bằng partial decoding (xem dưới)
}
```

**Strategy:** Đọc raw JSON `Data` của mỗi SSE frame → peek field `type` → decode thẳng vào event DTO phù hợp. Tạo một enum domain `SessionEvent` đại diện cho toàn bộ event types:

```swift
public enum SessionEvent: Sendable {
    case streamChunk(StreamChunk)
    case lessonTurn(LessonTurn)
    case ttsReady(audioRelativeKey: String)
    case ttsError(reason: String, retryable: Bool)
    case ttsTimeout(reason: String, retryable: Bool)
    case streamEnd(StreamEnd)
    case fatalError(message: String)
    case unknown(type: String)
}
```

**`stream_chunk`**

```swift
nonisolated struct StreamChunkDTO: Decodable, Sendable {
    struct Body: Decodable, Sendable {
        let chunkType: String
        let content: String
    }
    let type: String
    let stepIndex: Int
    let data: Body
}

public nonisolated struct StreamChunk: Equatable, Sendable {
    public let content: String
    public init(content: String) { self.content = content }
}
```

**`lesson_turn`** — payload phong phú nhất:

```swift
nonisolated struct LessonTurnDTO: Decodable, Sendable {
    struct Body: Decodable, Sendable {
        let botText: String
        let situation: String?
        let npcLines: [String]
        let correction: String?
        let hint: String?
        let displayMissions: Bool
        let flags: Flags
        let progress: Progress
        let selectedQuizIds: [String]
        let phase: String

        struct Flags: Decodable, Sendable {
            let isFinished: Bool
            let missionMoment: Bool
            let justCompleted: Bool
        }
        struct Progress: Decodable, Sendable {
            let completed: Int
            let total: Int
        }
    }
    let type: String
    let stepIndex: Int
    let data: Body

    func toDomain() -> LessonTurn { /* ... */ }
}

public nonisolated struct LessonTurn: Equatable, Sendable {
    public let botText: String
    public let situation: String?
    public let npcLines: [String]
    public let correction: String?
    public let hint: String?
    public let displayMissions: Bool
    public let isFinished: Bool
    public let missionMoment: Bool
    public let justCompleted: Bool
    public let progressCompleted: Int
    public let progressTotal: Int
    public let selectedQuizIds: [String]
    public let phase: String
    public init(/*…*/) { /* … */ }
}
```

**`tts_ready` / `tts_error` / `tts_timeout`**

```swift
nonisolated struct TTSReadyDTO: Decodable, Sendable {
    struct Body: Decodable, Sendable { let audioUrl: String }
    let data: Body
}

nonisolated struct TTSFailureDTO: Decodable, Sendable {
    struct Body: Decodable, Sendable {
        let code: String
        let reason: String
        let retryable: Bool
    }
    let data: Body
}
```

**`stream_end`**

```swift
nonisolated struct StreamEndDTO: Decodable, Sendable {
    struct Body: Decodable, Sendable {
        let text: String?
        let audioUrl: String?
        let isFinished: Bool
        let selectedQuizIds: [String]
    }
    let data: Body

    func toDomain() -> StreamEnd { /* … */ }
}

public nonisolated struct StreamEnd: Equatable, Sendable {
    public let text: String?
    public let audioRelativeKey: String?
    public let isFinished: Bool
    public let selectedQuizIds: [String]
}
```

**`error`**

```swift
nonisolated struct StreamFatalErrorDTO: Decodable, Sendable {
    struct Body: Decodable, Sendable { let message: String }
    let data: Body
}
```

**Streaming API contract** (Repository layer):

```swift
// Domain/Repositories/SessionRepository.swift
public protocol SessionRepository: Sendable {
    func openTurn(
        conversationId: String,
        message: String?,
        audioRelativeKey: String?
    ) -> AsyncThrowingStream<SessionEvent, Error>
}
```

> **Cảnh báo iOS-specific:** `URLSession` không có EventSource native. Phải:
> 1. Tạo `URLSession` riêng với `timeoutIntervalForRequest = .infinity`.
> 2. Dùng `session.bytes(for: request)` → đọc line-by-line.
> 3. Parse SSE frame (`event:`, `data:`, blank line = end of event).
> 4. Decode JSON từng frame và yield `SessionEvent`.
>
> Pseudocode trong doc API (`eventSource.onEvent`) là sai cú pháp cho iOS — đừng dùng làm template.

> **Audio URL:** `audioUrl` ở `tts_ready` / `stream_end` là **relative S3 key**. Đặt field tên `audioRelativeKey` trong Entity để code site biết phải prepend CDN base. Tạo helper:
>
> ```swift
> extension StreamEnd {
>     public func fullAudioURL(cdnBase: URL) -> URL? {
>         audioRelativeKey.flatMap { URL(string: $0, relativeTo: cdnBase) }
>     }
> }
> ```

---

### 5.3 POST `/learning/session/:convId/quiz-eval`

**Request — `user_answer` đa kiểu** (number cho MCQ, string cho 2 type còn lại). Dùng enum:

```swift
nonisolated struct QuizEvalRequestDTO: Encodable, Sendable {
    let quizId: String
    let userAnswer: UserAnswer

    enum CodingKeys: String, CodingKey {
        case quizId = "quiz_id"
        case userAnswer = "user_answer"
    }

    enum UserAnswer: Encodable, Sendable {
        case index(Int)
        case text(String)
        func encode(to encoder: Encoder) throws {
            var c = encoder.singleValueContainer()
            switch self {
            case .index(let i): try c.encode(i)
            case .text(let s): try c.encode(s)
            }
        }
    }
}
```

**Response**

```swift
nonisolated struct QuizEvalResponseDTO: Decodable, Sendable {
    let quizId: String
    let quizType: String
    let score: Double         // 0.0 - 1.0
    let feedback: String?

    enum CodingKeys: String, CodingKey {
        case quizId = "quiz_id"
        case quizType = "quiz_type"
        case score
        case feedback
    }

    func toDomain() -> QuizEvalResult { /* … */ }
}

public nonisolated struct QuizEvalResult: Equatable, Sendable {
    public let quizId: String
    public let quizKind: QuizKind
    public let score: Double
    public let feedback: String?
}
```

---

### 5.4 POST `/learning/session/:convId/score`

**Response** (no request body)

```swift
nonisolated struct LessonScoreResponseDTO: Decodable, Sendable {
    let lessonScore: LessonScoreDTO

    enum CodingKeys: String, CodingKey { case lessonScore = "lesson_score" }
}

nonisolated struct LessonScoreDTO: Decodable, Sendable {
    let scores: Scores
    let dims: [String: DimensionScore]    // "D1"..."D6"
    let vocabScores: [String: Double]
    let phraseScores: [String: Double]
    let missionScores: [String: Double]
    let weakestSubDim: String?
    let summary: [String]
    let toptip: String?

    enum CodingKeys: String, CodingKey {
        case scores
        case dims
        case vocabScores = "vocab_scores"
        case phraseScores = "phrase_scores"
        case missionScores = "mission_scores"
        case weakestSubDim = "weakest_sub_dim"
        case summary
        case toptip
    }

    struct Scores: Decodable, Sendable {
        let lScore: Int
        enum CodingKeys: String, CodingKey { case lScore = "L_score" }
    }

    struct DimensionScore: Decodable, Sendable {
        let score: Double
        let label: String
    }

    func toDomain() -> LessonScore { /* … */ }
}
```

**Domain**

```swift
public enum Dimension: String, CaseIterable, Sendable {
    case d1, d2, d3, d4, d5, d6   // store dưới dạng lowercase, format khi hiện
}

public nonisolated struct LessonScore: Equatable, Sendable {
    public let overallScore: Int         // 0-100
    public let dimensions: [Dimension: Double]   // 0.0-1.0
    public let dimensionLabels: [Dimension: String]
    public let vocabScores: [String: Double]
    public let phraseScores: [String: Double]
    public let missionScores: [String: Double]
    public let weakestSubDim: String?
    public let summary: [String]
    public let topTip: String?
}
```

---

### 5.5 POST `/learning/session/overall`

```swift
nonisolated struct OverallProfileResponseDTO: Decodable, Sendable {
    let overallProfile: OverallProfileDTO
    enum CodingKeys: String, CodingKey { case overallProfile = "overall_profile" }
}

nonisolated struct OverallProfileDTO: Decodable, Sendable {
    let estimatedCefr: String
    let d1, d2, d3, d4, d5, d6: Double
    let strengths: [String]
    let weaknesses: [String]

    enum CodingKeys: String, CodingKey {
        case estimatedCefr = "estimated_cefr"
        case d1 = "D1", d2 = "D2", d3 = "D3", d4 = "D4", d5 = "D5", d6 = "D6"
        case strengths, weaknesses
    }

    func toDomain() -> OverallProfile { /* ... */ }
}
```

---

### 5.6 POST `/learning/session/:convId/timeout`

```swift
nonisolated struct TimeoutRequestDTO: Encodable, Sendable {
    let type: String   // "lesson" | "quiz"
}

nonisolated struct TimeoutResponseDTO: Decodable, Sendable {
    let selectedQuizIds: [String]
    enum CodingKeys: String, CodingKey { case selectedQuizIds = "selected_quiz_ids" }
}
```

Domain: trả `[String]` quiz ID hoặc `TimeoutResult { selectedQuizIds: [String] }`.

---

## 6. Progress & Rolling Score

### 6.1 GET `/learning/progress`

```swift
nonisolated struct ProgressDTO: Decodable, Sendable {
    let totalLessons: Int
    let completedLessons: Int
    let availableLessons: Int
    let lockedLessons: Int
    let progressPercent: Int
    let currentLevel: LevelDTO

    func toDomain() -> Progress { /* … */ }
}

public nonisolated struct Progress: Equatable, Sendable {
    public let total: Int
    public let completed: Int
    public let available: Int
    public let locked: Int
    public let progressPercent: Int
    public let currentLevel: CEFRLevelInfo
}
```

### 6.2 GET `/learning/rolling-score`

**Tất cả score fields có thể `null`** khi `sessionCount < 3` — Entity phải để optional:

```swift
nonisolated struct RollingScoreDTO: Decodable, Sendable {
    let computedAt: Date
    let sessionCount: Int
    let overallScore: Int?
    let d1PronunciationScore: Int?
    let d2FluencyScore: Int?
    let d3GrammarScore: Int?
    let d4VocabularyScore: Int?
    let d5TaskScore: Int?
    let d6RegisterScore: Int?
    let d1PronunciationFocus: String?
    let d2FluencyFocus: String?
    let d3GrammarFocus: String?
    let d4VocabularyFocus: String?
    let d5TaskFocus: String?
    let d6RegisterFocus: String?

    func toDomain() -> RollingScore { /* … */ }
}

public nonisolated struct RollingScore: Equatable, Sendable {
    public let computedAt: Date
    public let sessionCount: Int
    public let hasEnoughData: Bool       // sessionCount >= 3
    public let overallScore: Int?
    public let dimensionScores: [Dimension: Int?]
    public let dimensionFocus: [Dimension: String?]
}
```

→ ViewModel kiểm tra `hasEnoughData` để hiển thị empty state, không phải check từng field `nil`.

---

## 7. Upload — GET `/upload/presigned-url`

```swift
nonisolated struct PresignedUrlResponseDTO: Decodable, Sendable {
    let url: String
    let key: String
    let expiresIn: Int

    func toDomain() -> PresignedUpload {
        PresignedUpload(
            uploadUrl: URL(string: url)!,
            relativeKey: key,
            expiresInSeconds: expiresIn
        )
    }
}

public nonisolated struct PresignedUpload: Equatable, Sendable {
    public let uploadUrl: URL
    public let relativeKey: String       // gửi lên trong session turn dưới field `audioUrl`
    public let expiresInSeconds: Int
}
```

**Repository signature:**

```swift
public protocol UploadRepository: Sendable {
    func presign(fileName: String, contentType: String, size: Int?) async throws -> PresignedUpload
    func uploadAudio(to url: URL, contentType: String, data: Data) async throws  // direct PUT to S3
}
```

---

## 8. Local Persistence — Token & User Cache

API doc không yêu cầu DB, nhưng app cần lưu:

| Loại                        | Lưu ở đâu                                              | Format                                                              |
| --------------------------- | ------------------------------------------------------ | ------------------------------------------------------------------- |
| `accessToken`, `refreshToken` | **Keychain** (`kSecClassGenericPassword`).            | Plain string. KHÔNG bao giờ ghi vào UserDefaults / file.            |
| `deviceId`                  | Keychain (sinh 1 lần bằng `UUID().uuidString`).        | String, persist qua reinstall? Nếu cần persist → Keychain accessibility `afterFirstUnlockThisDeviceOnly`. |
| `User` snapshot             | UserDefaults (`Codable`) — chỉ để bootstrap UI offline. | JSON. Refresh từ `/auth/me` mỗi launch.                            |
| `LessonSummary[]` cache     | Optional — file `Documents/lessons.json` nếu cần offline. | JSON encode Entity (Entity đã `Sendable`, conform `Codable` nếu cần). |
| SSE stream                  | KHÔNG cache.                                            | Real-time only.                                                     |

**Lưu ý quan trọng:**
- Entity hiện không conform `Codable` — chỉ conform khi thật sự cần cache. Tránh `Codable` everywhere để giữ Domain pure.
- Nếu chọn cache, dùng struct riêng `CachedLessonSummary` ở `Data/Local/` thay vì conform Entity, để cache schema không ràng buộc API schema.

---

## 9. Checklist khi thêm endpoint mới

Khi backend release endpoint mới, đi theo thứ tự:

1. **DTO Request** (`Encodable, Sendable, nonisolated struct`) — `CodingKeys` nếu naming khác camelCase Swift.
2. **DTO Response** (`Decodable, Sendable, nonisolated struct`) — tất cả field có thể null phải optional.
3. **Entity** trong `Domain/Entities/` (`public nonisolated struct, Sendable, Equatable`, public init). Dùng `URL`/`Date`/`UUID`/enum khi có thể.
4. **`toDomain()`** trong response DTO — fallback default ở đây.
5. **Repository protocol** trong `Domain/Repositories/` — `Sendable`, `async throws`, signature trả Entity, không DTO.
6. **DataSource protocol + impl** trong `Data/DataSources/Remote/` — build `APIEndpoint`, gọi `apiClient.request(_:)` với `ApiResponse<DTO>`, unwrap `data`.
7. **Repository impl** trong `Data/Repositories/` — gọi DataSource, map DTO → Entity.
8. **UseCase** trong `Domain/UseCases/` — wrap repository call.
9. **DI** — đăng ký Repository ở `RepositoryModule`, DataSource (nếu cần) ở module phù hợp, UseCase ở `UseCaseModule`.
10. **Verify**: invoke `ios-code-reviewer` subagent sau khi xong (rule trong CLAUDE.md).

**Smoke-test mỗi DTO mới:**
- ✅ Decode được response sample trong doc API.
- ✅ Decode được khi field optional bị omit hoặc `null`.
- ✅ Encode request → JSON khớp với example trong doc (test bằng `print(String(data: ..., encoding: .utf8))`).
- ✅ `toDomain()` không crash với input edge case (empty arrays, null fields).

---

## Phụ lục — Field còn mơ hồ cần hỏi backend trước khi code

Xếp theo độ ưu tiên (chặn implement):

1. **Conversation response** (§5.1): doc chỉ nói `data.id`. Có thêm field `createdAt`, `status`, `lessonId` không?
2. **Topic / persona / accent / feedback_style enum** (§3): danh sách giá trị hợp lệ?
3. **Signature headers**: thuật toán ký, secret key cấp ở đâu?
4. **CDN base URL** cho TTS audio: chính thức là gì?
5. **Refresh token TTL**: để biết có cần proactive refresh không.
6. **Quiz READ_ALOUD**: backend tự transcribe từ audio (cần upload trước) hay client tự dùng `SFSpeechRecognizer`?
7. **`/learning/lessons` pagination**: có offset/limit không, hay luôn trả full?
8. **`tts_ready` vs `stream_end.audioUrl`**: 2 audio này có thể KHÁC nhau không, hay luôn trùng?
