import Foundation

/// CEFR level (A0 → C2). `A0` được v2 thêm cho người mới bắt đầu hoàn toàn.
public enum CEFRLevel: String, Codable, Sendable {
    case A0, A1, A2, B1, B2, C1, C2
}

/// Ngôn ngữ mẹ đẻ (`l1_language`) — v2 siết thành strict enum.
///
/// Không có `en`: tiếng Anh là target language, không phải native language.
/// Gửi `"en"` sẽ bị server trả `400 ERR16`.
public enum L1Language: String, Codable, Sendable {
    case vi, ja, ko, th, pt, es, fr, de, hi
}

/// Body của `POST /learning/onboarding`.
///
/// API v2 yêu cầu bắt buộc 4 field: `currentCEFR`, `l1Language`, `targetLanguage`.
/// Các field khác optional theo spec.
public struct OnboardingRequest: Codable, Sendable, Equatable {
    public let userName: String?
    public let age: Int?
    public let currentCEFR: CEFRLevel
    public let targetCEFR: CEFRLevel?
    public let specificTarget: String?
    public let topics: [String]?
    public let deadlineWeeks: Int?
    public let studyDaysPerWeek: Int?
    public let lessonsPerWeek: Int?
    public let persona: String?
    public let accent: String?
    public let feedbackStyle: String?
    public let l1Language: L1Language
    public let targetLanguage: String

    public init(
        currentCEFR: CEFRLevel,
        l1Language: L1Language,
        targetLanguage: String,
        userName: String? = nil,
        age: Int? = nil,
        targetCEFR: CEFRLevel? = nil,
        specificTarget: String? = nil,
        topics: [String]? = nil,
        deadlineWeeks: Int? = nil,
        studyDaysPerWeek: Int? = nil,
        lessonsPerWeek: Int? = nil,
        persona: String? = nil,
        accent: String? = nil,
        feedbackStyle: String? = nil
    ) {
        self.userName = userName
        self.age = age
        self.currentCEFR = currentCEFR
        self.targetCEFR = targetCEFR
        self.specificTarget = specificTarget
        self.topics = topics
        self.deadlineWeeks = deadlineWeeks
        self.studyDaysPerWeek = studyDaysPerWeek
        self.lessonsPerWeek = lessonsPerWeek
        self.persona = persona
        self.accent = accent
        self.feedbackStyle = feedbackStyle
        self.l1Language = l1Language
        self.targetLanguage = targetLanguage
    }

    private enum CodingKeys: String, CodingKey {
        case userName = "user_name"
        case age
        case currentCEFR = "current_cefr"
        case targetCEFR = "target_cefr"
        case specificTarget = "specific_target"
        case topics
        case deadlineWeeks = "deadline_weeks"
        case studyDaysPerWeek = "study_days_per_week"
        case lessonsPerWeek = "lessons_per_week"
        case persona
        case accent
        case feedbackStyle = "feedback_style"
        case l1Language = "l1_language"
        case targetLanguage
    }
}
