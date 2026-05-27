import Foundation

public nonisolated struct LearningPath: Sendable, Hashable {
    public let user: LearningPathUser
    public let totalLessonsToTarget: Int
    public let totalLessonsJourney: Int
    public let lwRequired: Int
    public let lessonsPerDay: Int
    public let selectedContexts: [String]
    public let pace: String
    public let levelDistribution: [String: Int]
    public let lessons: [LearningPathLesson]
    public let checkpoints: [LearningPathCheckpoint]
    public let first3Details: [LearningPathLessonDetail]

    public init(
        user: LearningPathUser,
        totalLessonsToTarget: Int,
        totalLessonsJourney: Int,
        lwRequired: Int,
        lessonsPerDay: Int,
        selectedContexts: [String],
        pace: String,
        levelDistribution: [String: Int],
        lessons: [LearningPathLesson],
        checkpoints: [LearningPathCheckpoint],
        first3Details: [LearningPathLessonDetail]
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

public nonisolated struct LearningPathUser: Sendable, Hashable {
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

public nonisolated struct LearningPathLesson: Sendable, Hashable {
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

public nonisolated struct LearningPathCheckpoint: Sendable, Hashable {
    public let atLesson: Int
    public let type: String
    public let message: String

    public init(atLesson: Int, type: String, message: String) {
        self.atLesson = atLesson
        self.type = type
        self.message = message
    }
}

public nonisolated struct LearningPathLessonDetail: Sendable, Hashable {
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
    public let missions: [LearningPathMission]
    public let vocabularies: [LearningPathVocabulary]
    public let phrases: [LearningPathPhrase]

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
        missions: [LearningPathMission],
        vocabularies: [LearningPathVocabulary],
        phrases: [LearningPathPhrase]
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

public nonisolated struct LearningPathMission: Sendable, Hashable {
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

public nonisolated struct LearningPathVocabulary: Sendable, Hashable {
    public let vocabRef: String
    public let vocabularyDisplay: String
    public let wordType: String?
    public let definitionTarget: String?
    public let phonetic: String?
    public let definitionNative: String?
    public let vocabAudioUrl: String?

    public init(
        vocabRef: String,
        vocabularyDisplay: String,
        wordType: String?,
        definitionTarget: String?,
        phonetic: String?,
        definitionNative: String?,
        vocabAudioUrl: String?
    ) {
        self.vocabRef = vocabRef
        self.vocabularyDisplay = vocabularyDisplay
        self.wordType = wordType
        self.definitionTarget = definitionTarget
        self.phonetic = phonetic
        self.definitionNative = definitionNative
        self.vocabAudioUrl = vocabAudioUrl
    }
}

public nonisolated struct LearningPathPhrase: Sendable, Hashable {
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
