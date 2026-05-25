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

                        NextLessonCard(
                            title: viewModel.lessonTitle,
                            category: viewModel.lessonCategory,
                            subCategory: viewModel.lessonSubCategory,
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
                    .padding(.horizontal, 16)
                    .padding(.bottom, 34)
                }
                .scrollIndicators(.hidden)
            }
            .safeAreaPadding(.top)
        }
    }
}

#Preview {
    SummaryView(viewModel: SummaryViewModel())
}
