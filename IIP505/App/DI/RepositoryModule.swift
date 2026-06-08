//
//  RepositoryModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import FactoryKit
import Foundation

extension Container {
    var contextConversationRepository:
        Factory<any ContextConversationRepository>
    {
        self { FakeContextConversationRepository() }
    }

    var lessonRepository: Factory<any LessonRepository> {
        self {
            LessonRepositoryImpl(sdk: self.apeClient())
        }
    }
    
    var authRepository: Factory<any AuthRepository> {
        self { AuthRepositoryImpl(sdk: self.apeClient(), tokenStore: self.tokenStore()) }
    }

    var speakingSessionRepository: Factory<any SpeakingSessionRepository> {
        self { SpeakingSessionRepositoryImpl(sdk: self.apeClient()) }
    }

    var quizRepository: Factory<any QuizRepository> {
        self { QuizRepositoryImpl(sdk: self.apeClient()) }
    }

    var dashboardRepository: Factory<any DashboardRepository> {
        self { DashboardRepositoryImpl(sdk: self.apeClient()) }
    }

    var onboardingRepository: Factory<any OnboardingRepository> {
        self { OnboardingRepositoryImpl(sdk: self.apeClient()) }
    }

    var exploreRepository: Factory<any ExploreRepository> {
        self { ExploreRepositoryImpl(sdk: self.apeClient()) }
    }

    var activationRepository: Factory<any ActivationRepository> {
        self { ActivationRepositoryImpl(tokenStore: self.tokenStore()) }
    }
}

@MainActor
extension Container {
    var sttRepository: Factory<any STTRepository> {
        self {
            STTRepositoryImpl(sttService: self.sttService())
        }
    }
    
    var ttsRepository: Factory<any TTSRepository> {
        self { TTSRepositoryImpl(ttsService: self.ttsService()) }
    }
}
