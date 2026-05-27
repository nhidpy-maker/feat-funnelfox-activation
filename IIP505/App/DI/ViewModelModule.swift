//
//  ViewModelModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import Foundation
import FactoryKit

@MainActor
extension Container {
    var homeViewModel: Factory<HomeViewModel> {
        self { HomeViewModel() }
    }

    var exploreViewModel: Factory<ExploreView.ExploreViewModel> {
        self { ExploreView.ExploreViewModel(getContextConversationsUseCase: self.getContextConversationUseCase()) }
    }
    
    var reportViewModel: Factory<ReportViewModel> {
        self {
            ReportViewModel(
                getDashboardUseCase:   self.getDashboardUseCase(),
                getCurrentUserUseCase: self.getCurrentUserUseCase(),
                reTargetUseCase:       self.reTargetUseCase()
            )
        }.shared
    }

    var speakingViewModel: ParameterFactory<String, SpeakingViewModel> {
        self { lessonId in
            SpeakingViewModel(
                lessionId: lessonId,
                recordingUseCase: self.recordingUseCase(),
                speakingSessionUseCase: self.speakingSessionUseCase(),
                lessionDetailUseCase: self.getLessonDetailUseCase(),
                audioPLayer: self.audioPlayer()
            )
        }
    }

    var scenarioDetailViewModel: ParameterFactory<String, ScenarioDetailViewModel> {
        self { id in
            ScenarioDetailViewModel(
                id: id,
                getLessonDetailUseCase: self.getLessonDetailUseCase(),
                audioPlayer: self.audioPlayer()
            )
        }
    }

    var quizViewModel: ParameterFactory<String, QuizViewModel> {
        self { conversationId in
            QuizViewModel(
                conversationId: conversationId,
                getQuizListUseCase: self.getQuizListUseCase(),
                getQuizDetailUseCase: self.getQuizDetailUseCase(),
                evaluateQuizUseCase: self.evaluateQuizUseCase(),
                audioPlayer: self.audioPlayer(),
                recordingUseCase: self.recordingUseCase()
            )
        }
    }

    var summaryViewModel: ParameterFactory<String, SummaryViewModel> {
        self { conversationId in
            SummaryViewModel(
                conversationId: conversationId,
                speakingSessionUseCase: self.speakingSessionUseCase()
            )
        }
    }

    var settingViewModel: Factory<SettingViewModel> {
        self { SettingViewModel() }.shared
    }

    var languageSettingViewModel: ParameterFactory<(LanguageType, String), LanguageSettingViewModel> {
        self { (type, selectedId) in
            LanguageSettingViewModel(
                languageType: type,
                selectedId: selectedId,
                updateProfileUseCase: self.updateProfileUseCase()
            )
        }
    }
}
