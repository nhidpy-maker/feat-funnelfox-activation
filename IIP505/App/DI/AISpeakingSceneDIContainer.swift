//
//  AISpeakingSceneDIContainer.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation
import SwiftUI

/// Navigation actions a learning step can perform on the hosting tab's
/// router. Construct one per step in the tab's DI container and inject it
/// into the step view through the factory.
struct LearningNavigation {
    /// Pop the current step off the tab's NavigationStack (back one screen).
    let goBack: () -> Void
    /// Pop everything and return to the tab root.
    let goBackToRoot: () -> Void
    /// Push the next step in the active flow (or pop to root if at the end).
    let advance: () -> Void
    /// Jump directly to a specific step. Replaces the navigation path so the
    /// chosen step becomes the only one pushed above the tab root.
    let jumpTo: (AISpeakingRoute) -> Void
}

/// Shared factory for AI-speaking learning steps.
/// Both Home and Explore tabs delegate to this when they need to render a
/// `.learning(AISpeakingRoute)` destination, so the same screens are reused
/// regardless of entry point.
@MainActor
final class AISpeakingSceneDIContainer {
    private let apiClient: any APIClientProtocol
    private let audioPlayer: any AudioPlayer

    init(apiClient: any APIClientProtocol, audioPlayer: any AudioPlayer) {
        self.apiClient = apiClient
        self.audioPlayer = audioPlayer
    }

    // MARK: - ViewModel factories

    private func makeSpeakingViewModel() -> SpeakingViewModel {
        SpeakingViewModel()
    }

    private func makeScenarioDetailViewModel() -> ScenarioDetailViewModel {
        ScenarioDetailViewModel()
    }

    private func makeQuizViewModel() -> QuizViewModel {
        QuizViewModel(
            questions: Quiz.previewSamples,
            introAudio: nil,
            audioPlayer: audioPlayer
        )
    }

    // MARK: - View factory

    /// Renders the view for a single step in the AI-speaking flow.
    /// The caller (a tab's DI container) injects `navigation`, which knows
    /// how to operate on that tab's typed router.
    func makeView(
        for route: AISpeakingRoute,
        navigation: LearningNavigation
    ) -> AnyView {
        let view: AnyView = {
            switch route {
            case .toScenario:
                return AnyView(
                    ScenarioDetailView(
                        viewModel: makeScenarioDetailViewModel(),
                        onStartConversation: navigation.advance
                    )
                )
            case .toSpeaking:
                return AnyView(
                    SpeakingView(
                        viewModel: makeSpeakingViewModel(),
                        onBack: navigation.goBack,
                        onNavigateToQuiz: { navigation.jumpTo(.toQuiz) }
                    )
                )
            case .toQuiz:
                return AnyView(
                    QuizView(viewModel: makeQuizViewModel())
                )
            case .toSummary:
                return AnyView(SummaryViewStub(onContinue: navigation.advance))
            case .toStreak:
                return AnyView(StreakViewStub(onContinue: navigation.goBackToRoot))
            }
        }()
        // Every learning step is immersive — hide the system navigation bar
        // (the tab bar is already hidden at RouterView's navigationDestination).
        return AnyView(view.toolbar(.hidden, for: .navigationBar))
    }
}

// MARK: - Stub screens until real implementations land

private struct SummaryViewStub: View {
    let onContinue: () -> Void
    var body: some View {
        VStack(spacing: 20) {
            Text("Summary").font(.largeTitle)
            Button("Continue", action: onContinue)
        }
        .padding()
    }
}

private struct StreakViewStub: View {
    let onContinue: () -> Void
    var body: some View {
        VStack(spacing: 20) {
            Text("Streak").font(.largeTitle)
            Button("Done", action: onContinue)
        }
        .padding()
    }
}
