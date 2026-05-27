//
//  ReportView.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import FactoryKit
import SwiftUI

struct ReportView: View {
    @State private var viewModel = Container.shared.reportViewModel()
    let onSetting: () -> Void
    @Environment(ToastManager.self) private var toast
    
    private let screenHeight = windowHeight()

    var body: some View {
        ZStack(alignment: .top) {
            Image("img_background_explore")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack {
                BaseTopBar(
                    title: "Report",
                    leading: { SettingNavigationButton(onTap: onSetting) }
                )

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 20) {

                        ProfileSummary(
                            user: viewModel.user,
                            lScore: viewModel.lScore,
                            onTargetUpdate: { goal, cefr, weeks in
                                Task {
                                    await viewModel.updateTarget(
                                        goal: goal,
                                        targetCEFR: cefr,
                                        deadlineWeeks: weeks
                                    )
                                }
                            }
                        )

                        LearningCardView(card: viewModel.cardType, onTap: {})

                        SkillProgressListView(skills: viewModel.skills)
                            .padding(20)
                            .background(
                                RoundedRectangle(cornerRadius: 30)
                                    .fill(Color(hex: "EFEFEF").opacity(0.5))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 30).stroke(
                                    LinearGradient(
                                        colors: [
                                            .white, .white.opacity(0),
                                            .white.opacity(0.5),
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    lineWidth: 2
                                )
                            )

                        QualityScoreChart(data: viewModel.qualityChartData)

                        weeklyActivityCard

                        Spacer().frame(height: screenHeight * 0.2)
                    }
                }
            }
            .safeAreaPadding(.top)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await viewModel.loadReport() }
        .onChange(of: viewModel.updateTargetError) { _, msg in
            guard let msg else { return }
            toast.show(.init(message: msg, type: .error))
            viewModel.clearUpdateTargetError()
        }
        .overlay {
            if viewModel.isUpdatingTarget {
                RetargetLoadingOverlay()
                    .transition(.opacity)
            }
        }
        .animation(
            .easeInOut(duration: 0.25),
            value: viewModel.isUpdatingTarget
        )
    }

    private var weeklyActivityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weekly Activity")
                    .font(
                        AppFont.custom(
                            size: 16,
                            weight: .bold,
                            relativeTo: .headline
                        )
                    )
                    .foregroundStyle(Color(hex: "#202020"))
                    .kerning(-0.4)
                Spacer(minLength: 8)
                Text("This week")
                    .font(
                        AppFont.custom(
                            size: 12,
                            weight: .regular,
                            relativeTo: .caption
                        )
                    )
                    .foregroundStyle(Color(hex: "#878787"))
                    .kerning(-0.4)
            }
            WeeklyBarChart(data: viewModel.weeklyChartData)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.4))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                stops: [
                                    .init(color: .white, location: 0.0),
                                    .init(
                                        color: .white.opacity(0.0),
                                        location: 0.5
                                    ),
                                    .init(color: .white, location: 1.0),
                                ],
                                startPoint: .topTrailing,
                                endPoint: .bottomLeading
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(
                    color: Color.black.opacity(0.05),
                    radius: 14,
                    x: 0,
                    y: 4
                )
        )
    }
}

#Preview {
    ReportView(onSetting: {})
}
