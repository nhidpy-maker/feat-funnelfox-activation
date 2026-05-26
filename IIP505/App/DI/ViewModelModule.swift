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
        self { ReportViewModel() }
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
            ScenarioDetailViewModel(id: id, getLessonDetailUseCase: self.getLessonDetailUseCase())
        }
    }

    // todo 
    var quizViewModel: ParameterFactory<AudioSource?, QuizViewModel> {
        self { introAudio in
            QuizViewModel(
                questions: Quiz.previewSamples,
                introAudio: introAudio,
                audioPlayer: self.audioPlayer()
            )
        }
    }

    var summaryViewModel: Factory<SummaryViewModel> {
        self { SummaryViewModel() }
    }

    var settingViewModel: Factory<SettingViewModel> {
        self { SettingViewModel() }.shared
    }

    var languageSettingViewModel: ParameterFactory<(LanguageType, String), LanguageSettingViewModel> {
        self { (type, selectedId) in
            LanguageSettingViewModel(languageType: type, selectedId: selectedId)
        }
    }
}
