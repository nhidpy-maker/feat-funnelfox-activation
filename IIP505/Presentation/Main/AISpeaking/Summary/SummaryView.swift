//
//  SummaryView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 18-05-2026.
//

import SwiftUI

struct SummaryView: View {
    @State private var viewModel: SummaryViewModel
    var onClose: () -> Void

    init(viewModel: SummaryViewModel, onClose: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onClose = onClose
    }

    var body: some View {
        ZStack {
            Image("home_bg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack(spacing: 12) {
                HStack {
                    GlassBackButton(action: {
                        onClose()
                    }, tint: Color.gray.opacity(0.5), iconName: "xmark")
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                ScrollView {
                    VStack(spacing: 16) {
                        if viewModel.isLoadingScore {
                            ProgressView()
                                .padding(.vertical, 8)
                        }

                        SummaryGlassCard(showHeader: false) {
                            LessonReportCardHeaderView(
                                title: viewModel.lessonTitle,
                                subCategory: viewModel.lessonSubCategory,
                                category: viewModel.lessonCategory,
                                overallScore: viewModel.overallScore
                            )
                        }

                        SummaryGlassCard(showHeader: false) {
                            SkillProgressListView(skills: viewModel.skills)
                        }

                        SummaryReviewCard(
                            iconName: "ic_dictionary",
                            title: viewModel.wordsTitle,
                            layout: .grid(columns: 2),
                            items: viewModel.correctedWords,
                            isInitiallyExpanded: false
                        )

                        SummaryReviewCard(
                            iconName: "ic_speech_message",
                            title: viewModel.phrasesTitle,
                            layout: .list,
                            items: viewModel.correctedPhrases,
                            isInitiallyExpanded: false
                        )

                        MissionChecklistCard(
                            iconName: "ic_target",
                            title: viewModel.missionsTitle,
                            items: viewModel.missions,
                            isInitiallyExpanded: false
                        )

                        TopMistakesCard(
                            title: "Top Mistakes",
                            items: viewModel.topMistakes,
                            isInitiallyExpanded: false
                        )

                        if viewModel.nextLessonId != nil {
                            NextLessonCard(
                                title: viewModel.nextLessonTitle,
                                category: viewModel.nextLessonCategory,
                                subCategory: viewModel.nextLessonSubCategory,
                            )

                            MainButton() {
                                print("Continue tapped")
                            } content: {
                                HStack(spacing: 8) {
                                    Text("Start next lesson")
                                        .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .title2))
                                        .foregroundStyle(.white)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 34)
                }
                .scrollIndicators(.hidden)
            }
            .safeAreaPadding(.top)
        }
        .task { await viewModel.load() }
    }
}

#if DEBUG
private struct PreviewSpeakingSessionUseCase: SpeakingSessionUseCase {
    func createConversation(lessonId: String) async throws -> String { "" }
    func streamOpeningTurn(
        conversationId: String
    ) -> AsyncThrowingStream<SpeakingSessionEvent, Error> {
        AsyncThrowingStream { $0.finish() }
    }
    func streamUserTurn(
        conversationId: String,
        transcript: String,
        audioFileURL: URL?
    ) -> AsyncThrowingStream<SpeakingSessionEvent, Error> {
        AsyncThrowingStream { $0.finish() }
    }
    func scoreLesson(conversationId: String) async throws -> SessionScore {
        SessionScore(
            overallScore:    96,
            d1Pronunciation: 90,
            d2Fluency:       80,
            d3Grammar:       100,
            d4Vocabulary:    70,
            d5Task:          85,
            d6Register:      75,
            summary:         ["Good use of polite greetings.", "Try to vary your sentence starters."],
            topTip:          "Use more connectors like 'however' and 'therefore' to sound more fluent.",
            wordCorrect:     8,
            wordTotal:       10,
            phraseCorrect:   3,
            phraseTotal:     5,
            missionCompleted: 2,
            missionTotal:    3,
            mistakes: [
                SessionScoreMistake(wrong: "I am work in accounting", correct: "I work in accounting"),
                SessionScoreMistake(wrong: "She don't like coffee",   correct: "She doesn't like coffee"),
            ],
            lessonInfo: SessionScoreLessonInfo(
                scenarioTitle: "First Day at the Office",
                contextName:   "HR Phone Screen",
                topicName:     "Introduction",
                level:         "B1"
            ),
            nextLesson: SessionScoreNextLesson(
                lessonId:      "lesson-42",
                scenarioTitle: "Meeting the Team",
                contextName:   "Team Standup",
                topicName:     "Workplace",
                level:         "B1"
            )
        )
    }
}

#Preview {
    SummaryView(
        viewModel: SummaryViewModel(
            conversationId: "preview",
            speakingSessionUseCase: PreviewSpeakingSessionUseCase()
        )
    )
}
#endif
