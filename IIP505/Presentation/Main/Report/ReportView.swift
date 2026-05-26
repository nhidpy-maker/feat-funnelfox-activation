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

                        ProfileSummary()

                        LearningCardView(card: .starter, onTap: {})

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
                                            .white,
                                            .white.opacity(0),
                                            .white.opacity(0.5),
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    lineWidth: 2
                                )
                            )
                    }
                }
            }.safeAreaPadding(.top)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ReportView(onSetting: {})
}
