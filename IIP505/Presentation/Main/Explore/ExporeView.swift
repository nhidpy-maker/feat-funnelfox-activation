//
//  ExporeView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import SwiftUI

struct ExporeView: View {
    @State private var viewModel: ExporeViewModel
    @Environment(Router<ExploreRoute>.self) private var router

    init(viewModel: ExporeViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
//        ScrollView {
//            VStack(spacing: 16) {
//                content
//            }
//        }.safeAreaInset(edge: .top, spacing: 0) {
//            VStack(spacing: 16) {
//                HomeHeaderView(
//                    streak: 12,
//                    isPro: true,
//                    title: "Expore"
//                )
//            }
//            .padding(.bottom, 8)
//            .background(.ultraThinMaterial)
//        }
//        .background(
//            Image(
//                "home_bg"
//            )
//                .resizable()
//                .scaledToFill()
//                .ignoresSafeArea()
//        )
//        .ignoresSafeArea(edges: .bottom)
//        .task {
//            guard case .idle = viewModel.state else { return }
//            viewModel.fetchTopics()
//        }
        ZStack {
            Text("Explore View")
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
        
    }

   
}

// MARK: - Subviews

private struct TopicSectionView<Card: View>: View {
    let title: String
    let subTitle: String?
    let topics: [Topic]
    let onTabSeeAll: () -> Void
    @ViewBuilder let card: (Topic) -> Card

    var body: some View {
        VStack(spacing: 12) {
            TopicHeader(categoryName: title, categorySubtitle: subTitle, onTabSeeAll: onTabSeeAll)
                .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(topics) { topic in
                        card(topic)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }
}

private struct ErrorRetryView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Thử lại", action: onRetry)
        }
        .padding(.horizontal, 16)
        .padding(.top, 40)
    }
}

// MARK: - Mapping

private extension TopicStatus {
    var toBadge: TypeBade? {
        switch self {
        case .completed: return .success
        case .premium:   return .premium
        case .none:      return nil
        }
    }
}
