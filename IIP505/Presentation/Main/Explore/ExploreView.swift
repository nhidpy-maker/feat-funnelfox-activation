//
//  ExporeView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import FactoryKit
import SwiftUI

struct ExploreView: View {
    @State private var viewModel = Container.shared.exploreViewModel()
    @State private var selectedContext: ContextConversation?
    let onStartLesson: (_ lessonId: String) -> Void

    init(onStartLesson: @escaping (_ lessonId: String) -> Void = { _ in }) {
        self.onStartLesson = onStartLesson
    }

    var body: some View {
        ZStack {
            Image("img_background_explore")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Explore")
                        .font(
                            AppFont.custom(
                                size: 28,
                                weight: .bold,
                                relativeTo: .largeTitle
                            )
                        )
                        .foregroundStyle(AppColor.textPrimary)
                        .padding(.horizontal)

                    if viewModel.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .frame(height: 230)
                    } else if let error = viewModel.errorMessage {
                        Text(error)
                            .foregroundStyle(AppColor.error)
                            .padding(.horizontal)
                    } else {
                        ContextConversationCarousel(
                            contexts: viewModel.contextConversations,
                            onSelectionChange: { selectedContext = $0 }
                        )

                        if let context = selectedContext {
                            ConversationTopicList(
                                context: context,
                                onScenarioTap: { scenario in
                                    guard let lessonId = scenario.lessonId else { return }
                                    onStartLesson(lessonId)
                                }
                            )
                            .animation(
                                .easeInOut(duration: 0.2),
                                value: context.id
                            )
                        }
                    }
                }
                .padding(.top, 80)
            }
            .task {
                await viewModel.loadContextConversations()
                selectedContext = viewModel.contextConversations.first
            }
        }
    }
}

#Preview {
    ExploreView()
}
