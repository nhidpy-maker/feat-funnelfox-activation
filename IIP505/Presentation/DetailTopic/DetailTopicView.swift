//
//  DetailTopicView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import SwiftUI

struct DetailTopicView: View {
    @State private var viewModel: DetailTopicViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: DetailTopicViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            HeaderDetailTopic(topicName: viewModel.topicName) {
                dismiss()
            }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

            ScrollView(showsIndicators: false) {
                switch viewModel.state {
                case .idle, .loading:
                    ProgressView()
                        .padding(.top, 40)

                case .loaded(let topics):
                    loadedContent(topics: topics)

                case .error(let message):
                    ErrorRetryView(message: message) {
                        viewModel.fetchTopic()
                    }
                    .padding(.top, 40)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            if case .idle = viewModel.state {
                viewModel.fetchTopic()
            }
        }
    }

    @ViewBuilder
    private func loadedContent(topics: [Topic]) -> some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16)
            ],
            spacing: 16
        ) {
            ForEach(topics) { topic in
                TopicItem(
                    imageUrl: topic.imageUrl,
                    title: topic.title
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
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

            Button("Retry", action: onRetry)
                .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 16)
    }
}
