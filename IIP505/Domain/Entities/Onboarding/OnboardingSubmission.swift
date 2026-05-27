import Foundation

public nonisolated struct OnboardingSubmission: Sendable, Hashable {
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
    public let l1Language: String
    public let targetLanguage: String

    public init(
        currentCEFR: CEFRLevel,
        l1Language: String,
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
        self.currentCEFR = currentCEFR
        self.l1Language = l1Language
        self.targetLanguage = targetLanguage
        self.userName = userName
        self.age = age
        self.targetCEFR = targetCEFR
        self.specificTarget = specificTarget
        self.topics = topics
        self.deadlineWeeks = deadlineWeeks
        self.studyDaysPerWeek = studyDaysPerWeek
        self.lessonsPerWeek = lessonsPerWeek
        self.persona = persona
        self.accent = accent
        self.feedbackStyle = feedbackStyle
    }
}
