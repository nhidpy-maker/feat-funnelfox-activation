//
//  UseCaseModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import Foundation
import FactoryKit

extension Container {
    var getContextConversationUseCase: Factory<GetContextConversationUsecase> {
        self { GetContextConversationUsecase(repository: self.contextConversationRepository()) }
    }
    
    var getLessonsUseCase: Factory<GetLessonsUseCase> {
        self { GetLessonsUseCase(repository: self.lessonRepository()) }
    }
    
    var getLessonDetailUseCase: Factory<GetLessonDetailUseCase> {
        self { GetLessonDetailUseCase(repository: self.lessonRepository()) }
    }
    
    var loginUseCase: Factory<LoginUseCase> {
        self { LoginUseCase(repository: self.authRepository()) }
    }
    
    var getWeeklyTargetUseCase: Factory<GetWeeklyTargetUseCase> {
        self { GetWeeklyTargetUseCase(repository: self.authRepository()) }
    }
    
    var speakingSessionUseCase: Factory<any SpeakingSessionUseCase> {
        self { SpeakingSessionUseCaseImpl(repo: self.speakingSessionRepository()) }
    }
    
    var getQuizListUseCase: Factory<GetQuizListUseCase> {
        self { GetQuizListUseCase(repository: self.quizRepository()) }
    }
    
    var getQuizDetailUseCase: Factory<GetQuizDetailUseCase> {
        self { GetQuizDetailUseCase(repository: self.quizRepository()) }
    }
    
    var evaluateQuizUseCase: Factory<EvaluateQuizUseCase> {
        self { EvaluateQuizUseCase(repository: self.quizRepository()) }
    }
    
    var getDashboardUseCase: Factory<GetDashboardUseCase> {
        self { GetDashboardUseCase(repository: self.dashboardRepository()) }
    }
    
    var getCurrentUserUseCase: Factory<GetCurrentUserUseCase> {
        self { GetCurrentUserUseCase(repository: self.authRepository()) }
    }
    
    var reTargetUseCase: Factory<ReTargetUseCase> {
        self { ReTargetUseCase(repository: self.authRepository()) }
    }
    
    var updateProfileUseCase: Factory<UpdateProfileUseCase> {
        self { UpdateProfileUseCase(repository: self.authRepository()) }
    }

    var submitOnboardingUseCase: Factory<SubmitOnboardingUseCase> {
        self { SubmitOnboardingUseCase(repository: self.onboardingRepository()) }
    }

    var listExploreContextsUseCase: Factory<ListExploreContextsUseCase> {
        self { ListExploreContextsUseCase(repository: self.exploreRepository()) }
    }

    var listExploreTopicsUseCase: Factory<ListExploreTopicsUseCase> {
        self { ListExploreTopicsUseCase(repository: self.exploreRepository()) }
    }

    var resetExploreScenarioUseCase: Factory<ResetExploreScenarioUseCase> {
        self { ResetExploreScenarioUseCase(repository: self.exploreRepository()) }
    }

    var activateFunnelFoxUseCase: Factory<ActivateFunnelFoxUseCase> {
        self { ActivateFunnelFoxUseCase(repository: self.activationRepository()) }
    }
}

@MainActor
extension Container {
    var recordingUseCase: Factory<any RecordingUseCase> {
        self {
            RecordingUseCaseImpl(sttRepo: self.sttRepository(), ttsRepo: self.ttsRepository())
        }
    }
}

