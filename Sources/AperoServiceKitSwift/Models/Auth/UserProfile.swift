import Foundation

// MARK: - Onboarding data (snapshot input người dùng ở màn onboarding)

/// Snapshot raw payload mà user nhập ở `POST /learning/onboarding`, được server
/// echo lại trong `/auth/me` (`data.onboardingData`).
///
/// Keys server trả là **snake_case** (giống `OnboardingRequest`), trừ `resolvedCefr`
/// và `targetLanguage` là camelCase — `CodingKeys` map đúng theo doc.
///
/// Mọi field optional vì server có thể bổ sung field mới hoặc bỏ qua tuỳ user.
public struct OnboardingData: Codable, Sendable, Equatable {
    public let userName: String?
    public let age: Int?
    public let currentCEFR: String?
    public let targetCEFR: String?
    /// CEFR sau khi backend resolve (có thể bằng `currentCEFR` nếu LLM assessment fail).
    public let resolvedCEFR: String?
    public let specificTarget: String?
    public let topics: [String]?
    public let deadlineWeeks: Int?
    public let studyDaysPerWeek: Int?
    public let lessonsPerWeek: Int?
    public let persona: String?
    public let accent: String?
    public let feedbackStyle: String?
    public let l1Language: String?
    public let targetLanguage: String?

    public init(
        userName: String? = nil,
        age: Int? = nil,
        currentCEFR: String? = nil,
        targetCEFR: String? = nil,
        resolvedCEFR: String? = nil,
        specificTarget: String? = nil,
        topics: [String]? = nil,
        deadlineWeeks: Int? = nil,
        studyDaysPerWeek: Int? = nil,
        lessonsPerWeek: Int? = nil,
        persona: String? = nil,
        accent: String? = nil,
        feedbackStyle: String? = nil,
        l1Language: String? = nil,
        targetLanguage: String? = nil
    ) {
        self.userName = userName
        self.age = age
        self.currentCEFR = currentCEFR
        self.targetCEFR = targetCEFR
        self.resolvedCEFR = resolvedCEFR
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
        case resolvedCEFR = "resolvedCefr"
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

// MARK: - Learning path block trong /auth/me

/// `data.learningPath` trả bởi `/auth/me` — snapshot full path đã sinh cho user.
///
/// Shape gần như giống `OnboardingResponse` (cùng AI engine sinh ra), khác ở chỗ:
/// - thêm field `target` (string mô tả mục tiêu),
/// - mọi field đều **optional** vì server có thể trả thiếu khi user chưa onboarding xong
///   hoặc path đang regenerate.
///
/// Reuse các DTO con từ `OnboardingResponse.swift`:
/// - `OnboardingUserSummary` cho `user`
/// - `OnboardingLessonItem` cho `lessons[]`
/// - `OnboardingCheckpoint` cho `checkpoints[]`
/// - `OnboardingFirst3Detail` cho `first3Details[]`
public struct UserLearningPath: Codable, Sendable, Equatable {
    public let pace: String?
    /// Free-text goal (ví dụ "Improve English for job interviews and remote meetings").
    public let target: String?
    public let lwRequired: Int?
    public let totalLessonsToTarget: Int?
    public let totalLessonsJourney: Int?
    public let lessonsPerDay: Int?
    public let selectedContexts: [String]?
    public let levelDistribution: [String: Int]?
    public let user: OnboardingUserSummary?
    public let lessons: [OnboardingLessonItem]?
    public let checkpoints: [OnboardingCheckpoint]?
    public let first3Details: [OnboardingFirst3Detail]?

    public init(
        pace: String? = nil,
        target: String? = nil,
        lwRequired: Int? = nil,
        totalLessonsToTarget: Int? = nil,
        totalLessonsJourney: Int? = nil,
        lessonsPerDay: Int? = nil,
        selectedContexts: [String]? = nil,
        levelDistribution: [String: Int]? = nil,
        user: OnboardingUserSummary? = nil,
        lessons: [OnboardingLessonItem]? = nil,
        checkpoints: [OnboardingCheckpoint]? = nil,
        first3Details: [OnboardingFirst3Detail]? = nil
    ) {
        self.pace = pace
        self.target = target
        self.lwRequired = lwRequired
        self.totalLessonsToTarget = totalLessonsToTarget
        self.totalLessonsJourney = totalLessonsJourney
        self.lessonsPerDay = lessonsPerDay
        self.selectedContexts = selectedContexts
        self.levelDistribution = levelDistribution
        self.user = user
        self.lessons = lessons
        self.checkpoints = checkpoints
        self.first3Details = first3Details
    }
}
