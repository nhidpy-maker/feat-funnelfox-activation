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
    var onStartNextLesson: (String) -> Void
    var onBackToHome: () -> Void

    init(
    viewModel: SummaryViewModel,
    onClose: @escaping () -> Void = {},
    onStartNextLesson: @escaping (String) -> Void = { _ in },
    onBackToHome: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onClose = onClose
        self.onStartNextLesson = onStartNextLesson
        self.onBackToHome = onBackToHome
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

                // QUIZ-06: chỉ hiện nội dung Summary khi đã có điểm hợp lệ.
                if viewModel.hasScore {
                    summaryScrollContent
                } else {
                    Spacer()
                }
            }
            .safeAreaPadding(.top)

            // QUIZ-06: chưa có điểm → ở lại Loading (đang retry) hoặc màn lỗi có nút "Thử lại
            // đánh giá". KHÔNG bao giờ rơi xuống Summary điểm 0.
            if !viewModel.hasScore {
                if viewModel.scoringFailed {
                    scoringFailedOverlay
                } else {
                    LessonLoadingView(
                        title: "AI is checking your lesson…",
                        subtitle: viewModel.isReconnecting ? "Đang kết nối..." : ""
                    )
                    .transition(.opacity)
                }
            }

            if let toast = viewModel.errorToast {
                VStack {
                    Text(toast)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                        .fill(Color.black.opacity(0.75))
                    )
                    .padding(.top, 12)
                    .padding(.horizontal, 20)
                    Spacer()
                }
                .transition(.opacity)
                .task {
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    viewModel.dismissErrorToast()
                }
            }
        }
        .task { viewModel.load() }
        .onDisappear { viewModel.cancelScoring() }
    }

    private var summaryScrollContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                SummaryGlassCard(showHeader: false) {
                    LessonReportCardHeaderView(
                        title: viewModel.lessonTitle,
                        subCategory: viewModel.lessonSubCategory,
                        category: viewModel.lessonCategory,
                        overallScore: viewModel.overallScore
                    )
                }

                if !viewModel.skills.isEmpty {
                    SummaryGlassCard(showHeader: false) {
                        SkillProgressListView(skills: viewModel.skills)
                    }
                }

                if viewModel.vocabTotal > 0 {
                    SummaryReviewCard(
                        iconName: "ic_dictionary",
                        title: viewModel.wordsTitle,
                        layout: .grid(columns: 2),
                        items: viewModel.correctedWords,
                        isInitiallyExpanded: false
                    )
                }

                if viewModel.phraseTotal > 0 {
                    SummaryReviewCard(
                        iconName: "ic_speech_message",
                        title: viewModel.phrasesTitle,
                        layout: .list,
                        items: viewModel.correctedPhrases,
                        isInitiallyExpanded: false
                    )
                }

                if viewModel.missionTotal > 0 {
                    MissionChecklistCard(
                        iconName: "ic_target",
                        title: viewModel.missionsTitle,
                        items: viewModel.missions,
                        isInitiallyExpanded: false
                    )
                }

                if !viewModel.topMistakes.isEmpty {
                    TopMistakesCard(
                        iconName: "ic_mistake",
                        title: viewModel.topMistakesTitle,
                        items: viewModel.topMistakes,
                        isInitiallyExpanded: false
                    )
                }

                NextLessonCard(
                    title: viewModel.nextLessonTitle,
                    category: viewModel.nextLessonCategory,
                    subCategory: viewModel.nextLessonSubCategory,
                    label: viewModel.nextLessonLabel,
                    showsLessonInfo: !viewModel.isEndOfPath
                )

                MainButton {
                    if let id = viewModel.nextLessonId {
                        onStartNextLesson(id)
                    } else {
                        onBackToHome()
                    }
                } content: {
                    HStack(spacing: 8) {
                        Text(viewModel.nextLessonCtaTitle)
                        .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .title2))
                        .foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 34)
        }
        .scrollIndicators(.hidden)
    }

    /// QUIZ-06: chấm điểm fail sau khi hết retry — giữ nguyên màn Loading + nút "Thử lại đánh giá".
    private var scoringFailedOverlay: some View {
        ZStack {
            Image("bg_quiz")
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 44))
                    .foregroundStyle(.white.opacity(0.9))

                VStack(spacing: 8) {
                    Text("AI is checking your lesson…")
                        .font(AppFont.custom(size: 16, weight: .regular, relativeTo: .body))
                        .foregroundStyle(.white.opacity(0.85))
                    Text("Chưa chấm được điểm")
                        .font(AppFont.custom(size: 24, weight: .bold, relativeTo: .title))
                        .foregroundStyle(.white)
                }

                MainButton {
                    viewModel.retry()
                } content: {
                    Text("Thử lại đánh giá")
                        .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .title2))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 40)
            }
        }
        .transition(.opacity)
    }
}

#if DEBUG
//private struct PreviewSpeakingSessionUseCase: SpeakingSessionUseCase {
//    func createConversation(lessonId: String) async throws -> String { "" }
//    func streamOpeningTurn(
//    conversationId: String
//    ) -> AsyncThrowingStream<SpeakingSessionEvent, Error> {
//        AsyncThrowingStream { $0.finish() }
//    }
//    func streamUserTurn(
//    conversationId: String,
//    transcript: String,
//    audioFileURL: URL?
//    ) -> AsyncThrowingStream<SpeakingSessionEvent, Error> {
//        AsyncThrowingStream { $0.finish() }
//    }
//    func scoreLesson(conversationId: String) async throws -> SessionScore {
//        SessionScore(
//            lessonId:        "lesson.001",
//            overallScore:    96.0,
//            vScore:          70.0,
//            pScore:          33.33,
//            mScore:          66.67,
//            d1Pronunciation: 90.0,
//            d2Fluency:       80.0,
//            d3Grammar:       100.0,
//            d4Vocabulary:    70.0,
//            d5Task:          85.0,
//            d6Register:      75.0,
//            subDims: [
//                "D1": ["D1a": 90, "D1b": 90, "D1c": 90],
//                "D3": ["D3a": 100, "D3b": 100],
//            ],
//            vocabCompleted:   4,
//            vocabTotal:       5,
//            phraseCompleted:  1,
//            phraseTotal:      3,
//            missionCompleted: 2,
//            missionTotal:     3,
//            topMistakesTotal: 2,
//            vocabScores: [
//                "hello": 1, "name": 1, "job": 0.5, "good": 0, "thank": 1,
//            ],
//            phraseScores: [
//                "Hello, nice to meet you": 1,
//                "Thank you, goodbye": 0,
//            ],
//            missionScores: [
//                "Introduce yourself": 1,
//                "Ask the interviewer a question": 0,
//            ],
//            weakestDim:    "D5",
//            weakestSubDim: "D5a",
//            summary:       ["Good use of polite greetings.", "Try to vary your sentence starters."],
//            topTip:        "Use more connectors like 'however' and 'therefore' to sound more fluent.",
//            topMistakes: [
//                SessionScoreMistake(wrong: "I am work in accounting", correct: "I work in accounting"),
//                SessionScoreMistake(wrong: "She don't like coffee",   correct: "She doesn't like coffee"),
//            ],
//            lessonInfo: SessionScoreLessonInfo(
//                scenarioTitle: "First Day at the Office",
//                contextName:   "HR Phone Screen",
//                topicName:     "Introduction",
//                level:         "B1"
//            ),
//            nextLesson: SessionScoreNextLesson(
//                lessonId:      "lesson-42",
//                scenarioTitle: "Meeting the Team",
//                contextName:   "Team Standup",
//                topicName:     "Workplace",
//                level:         "B1"
//            )
//        )
//    }
//}

//#Preview {
//    SummaryView(
//        viewModel: SummaryViewModel(
//            conversationId: "preview",
//            speakingSessionUseCase: PreviewSpeakingSessionUseCase()
//        )
//    )
//}
#endif
