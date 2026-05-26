import Foundation

/// Response của `POST /learning/onboarding` (API v2).
///
/// Backend trả full learning path do AI engine sinh ra: user profile đã resolve,
/// danh sách lessons (3 lesson đầu pre-load đầy đủ trong `first3Details`),
/// checkpoints và level distribution.
public struct OnboardingResponse: Codable, Sendable, Equatable {
    public let user: OnboardingUserSummary
    public let totalLessonsToTarget: Int
    public let totalLessonsJourney: Int
    public let lwRequired: Int
    public let lessonsPerDay: Int
    public let selectedContexts: [String]
    public let pace: String
    public let levelDistribution: [String: Int]
    public let lessons: [OnboardingLessonItem]
    public let checkpoints: [OnboardingCheckpoint]
    public let first3Details: [OnboardingFirst3Detail]

    public init(
        user: OnboardingUserSummary,
        totalLessonsToTarget: Int,
        totalLessonsJourney: Int,
        lwRequired: Int,
        lessonsPerDay: Int,
        selectedContexts: [String],
        pace: String,
        levelDistribution: [String: Int],
        lessons: [OnboardingLessonItem],
        checkpoints: [OnboardingCheckpoint],
        first3Details: [OnboardingFirst3Detail]
    ) {
        self.user = user
        self.totalLessonsToTarget = totalLessonsToTarget
        self.totalLessonsJourney = totalLessonsJourney
        self.lwRequired = lwRequired
        self.lessonsPerDay = lessonsPerDay
        self.selectedContexts = selectedContexts
        self.pace = pace
        self.levelDistribution = levelDistribution
        self.lessons = lessons
        self.checkpoints = checkpoints
        self.first3Details = first3Details
    }
}

/// User profile resolved sau onboarding.
public struct OnboardingUserSummary: Codable, Sendable, Equatable {
    public let name: String?
    public let currentCefr: String
    public let targetCefr: String?
    public let goal: String?
    public let deadline: String?
    public let deadlineWeeks: Int?
    public let l1Language: String
    public let targetLanguage: String
    public let studyDaysPerWeek: Int?
    public let lwRequired: Int

    public init(
        name: String?,
        currentCefr: String,
        targetCefr: String?,
        goal: String?,
        deadline: String?,
        deadlineWeeks: Int?,
        l1Language: String,
        targetLanguage: String,
        studyDaysPerWeek: Int?,
        lwRequired: Int
    ) {
        self.name = name
        self.currentCefr = currentCefr
        self.targetCefr = targetCefr
        self.goal = goal
        self.deadline = deadline
        self.deadlineWeeks = deadlineWeeks
        self.l1Language = l1Language
        self.targetLanguage = targetLanguage
        self.studyDaysPerWeek = studyDaysPerWeek
        self.lwRequired = lwRequired
    }
}

/// Item lesson trong `lessons[]` (overview của full path).
public struct OnboardingLessonItem: Codable, Sendable, Equatable {
    public let order: Int
    public let lessonRef: String
    public let lessonId: String
    public let level: String
    public let phase: String?
    public let context: String?
    public let topic: String?
    public let scenarioTitle: String?
    public let backgroundScenario: String?

    public init(
        order: Int,
        lessonRef: String,
        lessonId: String,
        level: String,
        phase: String?,
        context: String?,
        topic: String?,
        scenarioTitle: String?,
        backgroundScenario: String?
    ) {
        self.order = order
        self.lessonRef = lessonRef
        self.lessonId = lessonId
        self.level = level
        self.phase = phase
        self.context = context
        self.topic = topic
        self.scenarioTitle = scenarioTitle
        self.backgroundScenario = backgroundScenario
    }
}

/// Checkpoint trong learning path.
public struct OnboardingCheckpoint: Codable, Sendable, Equatable {
    public let atLesson: Int
    public let type: String
    public let message: String

    public init(atLesson: Int, type: String, message: String) {
        self.atLesson = atLesson
        self.type = type
        self.message = message
    }
}

/// Detail đầy đủ cho 3 lesson đầu (pre-load để render màn intro / first session).
public struct OnboardingFirst3Detail: Codable, Sendable, Equatable {
    public let order: Int
    public let lessonRef: String
    public let setup: String?
    public let level: String
    public let scenarioTitle: String?
    public let scenarioDescription: String?
    public let timeTalk: Int?
    public let timeQuiz: Int?
    public let contextName: String?
    public let topicName: String?
    public let introLesson: String?
    public let missions: [OnboardingMission]
    public let vocabularies: [OnboardingVocabulary]
    public let phrases: [OnboardingPhrase]

    public init(
        order: Int,
        lessonRef: String,
        setup: String?,
        level: String,
        scenarioTitle: String?,
        scenarioDescription: String?,
        timeTalk: Int?,
        timeQuiz: Int?,
        contextName: String?,
        topicName: String?,
        introLesson: String?,
        missions: [OnboardingMission],
        vocabularies: [OnboardingVocabulary],
        phrases: [OnboardingPhrase]
    ) {
        self.order = order
        self.lessonRef = lessonRef
        self.setup = setup
        self.level = level
        self.scenarioTitle = scenarioTitle
        self.scenarioDescription = scenarioDescription
        self.timeTalk = timeTalk
        self.timeQuiz = timeQuiz
        self.contextName = contextName
        self.topicName = topicName
        self.introLesson = introLesson
        self.missions = missions
        self.vocabularies = vocabularies
        self.phrases = phrases
    }
}

/// Mission ref + title trong onboarding (shape khác `Mission` ở lesson detail).
public struct OnboardingMission: Codable, Sendable, Equatable {
    public let missionRef: String
    public let title: String
    public let intro: String?
    public let order: Int

    public init(missionRef: String, title: String, intro: String?, order: Int) {
        self.missionRef = missionRef
        self.title = title
        self.intro = intro
        self.order = order
    }
}

/// Vocabulary trong onboarding response.
/// Shape khác `Vocabulary` ở lesson detail: dùng `vocabRef` thay `id`,
/// kèm `definitionNative`.
public struct OnboardingVocabulary: Codable, Sendable, Equatable {
    public let vocabRef: String
    public let vocabularyDisplay: String
    public let wordType: String?
    public let definitionTarget: String?
    public let phonetic: String?
    public let definitionNative: String?
    public let audioUrl: String?

    public init(
        vocabRef: String,
        vocabularyDisplay: String,
        wordType: String?,
        definitionTarget: String?,
        phonetic: String?,
        definitionNative: String?,
        audioUrl: String?
    ) {
        self.vocabRef = vocabRef
        self.vocabularyDisplay = vocabularyDisplay
        self.wordType = wordType
        self.definitionTarget = definitionTarget
        self.phonetic = phonetic
        self.definitionNative = definitionNative
        self.audioUrl = audioUrl
    }
}

/// Phrase trong onboarding response.
/// Shape khác `Phrase` ở lesson detail: dùng `phraseRef`, kèm `meaningTarget`/`meaningNative`,
/// audio nằm ở `phraseAudio`.
public struct OnboardingPhrase: Codable, Sendable, Equatable {
    public let phraseRef: String
    public let text: String
    public let meaningTarget: String?
    public let meaningNative: String?
    public let context: String?
    public let phraseAudio: String?

    public init(
        phraseRef: String,
        text: String,
        meaningTarget: String?,
        meaningNative: String?,
        context: String?,
        phraseAudio: String?
    ) {
        self.phraseRef = phraseRef
        self.text = text
        self.meaningTarget = meaningTarget
        self.meaningNative = meaningNative
        self.context = context
        self.phraseAudio = phraseAudio
    }
}
