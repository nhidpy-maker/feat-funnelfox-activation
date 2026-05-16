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

    var exploreViewModel: Factory<ExporeViewModel> {
        self { ExporeViewModel() }
    }

    var speakingViewModel: Factory<SpeakingViewModel> {
        self { SpeakingViewModel() }
    }

    var scenarioDetailViewModel: Factory<ScenarioDetailViewModel> {
        self { ScenarioDetailViewModel() }
    }

    var quizViewModel: ParameterFactory<AudioSource?, QuizViewModel> {
        self { introAudio in
            QuizViewModel(
                questions: Quiz.previewSamples,
                introAudio: introAudio,
                audioPlayer: self.audioPlayer()
            )
        }
    }
}
