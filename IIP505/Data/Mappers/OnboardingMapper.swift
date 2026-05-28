import Foundation
import AperoServiceKitSwift

nonisolated enum OnboardingMapper {

    static func toSDKRequest(_ submission: OnboardingSubmission) -> OnboardingRequest {
        OnboardingRequest(
            currentCEFR: AperoServiceKitSwift.CEFRLevel(rawValue: submission.currentCEFR.rawValue) ?? .A1,
            // SDK 0.1.3: `l1Language` đã siết thành enum `L1Language`. Domain
            // vẫn giữ `String` để không leak SDK type vào layer cao hơn —
            // parse ở mapper, fallback `.vi` nếu submission gửi value lạ.
            l1Language: AperoServiceKitSwift.L1Language(rawValue: submission.l1Language) ?? .vi,
            targetLanguage: submission.targetLanguage,
            userName: submission.userName,
            age: submission.age,
            targetCEFR: submission.targetCEFR.flatMap { AperoServiceKitSwift.CEFRLevel(rawValue: $0.rawValue) },
            specificTarget: submission.specificTarget,
            topics: submission.topics,
            deadlineWeeks: submission.deadlineWeeks,
            studyDaysPerWeek: submission.studyDaysPerWeek,
            lessonsPerWeek: submission.lessonsPerWeek,
            persona: submission.persona,
            accent: submission.accent,
            feedbackStyle: submission.feedbackStyle
        )
    }

    static func toDomain(_ dto: OnboardingResponse) -> LearningPath {
        LearningPath(
            user: toDomain(dto.user),
            totalLessonsToTarget: dto.totalLessonsToTarget,
            totalLessonsJourney: dto.totalLessonsJourney,
            lwRequired: dto.lwRequired,
            lessonsPerDay: dto.lessonsPerDay,
            selectedContexts: dto.selectedContexts,
            pace: dto.pace,
            levelDistribution: dto.levelDistribution,
            lessons: dto.lessons.map(toDomain(_:)),
            checkpoints: dto.checkpoints.map(toDomain(_:)),
            first3Details: dto.first3Details.map(toDomain(_:))
        )
    }

    private static func toDomain(_ dto: OnboardingUserSummary) -> LearningPathUser {
        LearningPathUser(
            name: dto.name,
            currentCefr: dto.currentCefr,
            targetCefr: dto.targetCefr,
            goal: dto.goal,
            deadline: dto.deadline,
            deadlineWeeks: dto.deadlineWeeks,
            l1Language: dto.l1Language,
            targetLanguage: dto.targetLanguage,
            studyDaysPerWeek: dto.studyDaysPerWeek,
            lwRequired: dto.lwRequired
        )
    }

    private static func toDomain(_ dto: OnboardingLessonItem) -> LearningPathLesson {
        LearningPathLesson(
            order: dto.order,
            lessonRef: dto.lessonRef,
            lessonId: dto.lessonId,
            level: dto.level,
            phase: dto.phase,
            context: dto.context,
            topic: dto.topic,
            scenarioTitle: dto.scenarioTitle,
            backgroundScenario: dto.backgroundScenario
        )
    }

    private static func toDomain(_ dto: OnboardingCheckpoint) -> LearningPathCheckpoint {
        LearningPathCheckpoint(atLesson: dto.atLesson, type: dto.type, message: dto.message)
    }

    private static func toDomain(_ dto: OnboardingFirst3Detail) -> LearningPathLessonDetail {
        LearningPathLessonDetail(
            order: dto.order,
            lessonRef: dto.lessonRef,
            setup: dto.setup,
            level: dto.level,
            scenarioTitle: dto.scenarioTitle,
            scenarioDescription: dto.scenarioDescription,
            timeTalk: dto.timeTalk,
            timeQuiz: dto.timeQuiz,
            contextName: dto.contextName,
            topicName: dto.topicName,
            introLesson: dto.introLesson,
            missions: dto.missions.map(toDomain(_:)),
            vocabularies: dto.vocabularies.map(toDomain(_:)),
            phrases: dto.phrases.map(toDomain(_:))
        )
    }

    private static func toDomain(_ dto: OnboardingMission) -> LearningPathMission {
        LearningPathMission(missionRef: dto.missionRef, title: dto.title, intro: dto.intro, order: dto.order)
    }

    private static func toDomain(_ dto: OnboardingVocabulary) -> LearningPathVocabulary {
        LearningPathVocabulary(
            vocabRef: dto.vocabRef,
            vocabularyDisplay: dto.vocabularyDisplay,
            wordType: dto.wordType,
            definitionTarget: dto.definitionTarget,
            phonetic: dto.phonetic,
            definitionNative: dto.definitionNative,
            vocabAudioUrl: dto.audioUrl
        )
    }

    private static func toDomain(_ dto: OnboardingPhrase) -> LearningPathPhrase {
        LearningPathPhrase(
            phraseRef: dto.phraseRef,
            text: dto.text,
            meaningTarget: dto.meaningTarget,
            meaningNative: dto.meaningNative,
            context: dto.context,
            phraseAudio: dto.phraseAudio
        )
    }
}
