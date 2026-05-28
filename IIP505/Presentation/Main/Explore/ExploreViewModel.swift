//
//  ExporeViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import Foundation
import Observation
import os

extension ExploreView {
    @MainActor
    @Observable
    final class ExploreViewModel: BaseViewModel {
        private(set) var contextConversations: [ContextConversation] = []
        private(set) var isLoading: Bool = false
        private(set) var errorMessage: String? = nil

        private let listContextsUseCase: ListExploreContextsUseCase
        private let listTopicsUseCase:   ListExploreTopicsUseCase

        init(
            listContextsUseCase: ListExploreContextsUseCase,
            listTopicsUseCase: ListExploreTopicsUseCase
        ) {
            self.listContextsUseCase = listContextsUseCase
            self.listTopicsUseCase   = listTopicsUseCase
        }

        /// 1. `GET /v1/explore/contexts`
        /// 2. `GET /v1/explore/contexts/:id/topics` for each in parallel
        /// 3. Map into the existing `ContextConversation` shape so the carousel
        ///    + topic list render exactly like the mock-data version (same
        ///    branded image + brand hex color per context).
        func loadContextConversations() async {
            isLoading = true
            errorMessage = nil
            defer { isLoading = false }

            do {
                let contexts = try await listContextsUseCase.execute(())
                contextConversations = try await fetchTopicsForAll(contexts: contexts)
            } catch {
                AppLogger.app.error("Explore load failed: \(error.localizedDescription)")
                errorMessage = "Failed to load Explore. Please try again."
            }
        }

        // MARK: - Helpers

        private func fetchTopicsForAll(
            contexts: [ExploreContext]
        ) async throws -> [ContextConversation] {
            let listTopicsUseCase = self.listTopicsUseCase

            return try await withThrowingTaskGroup(
                of: (Int, ContextConversation).self
            ) { group in
                for (index, context) in contexts.enumerated() {
                    group.addTask {
                        let topics = try await listTopicsUseCase.execute(
                            .init(contextId: context.id)
                        )
                        let conv = Self.makeContextConversation(
                            context: context,
                            topics: topics
                        )
                        return (index, conv)
                    }
                }

                var indexed: [(Int, ContextConversation)] = []
                for try await pair in group { indexed.append(pair) }
                return indexed.sorted { $0.0 < $1.0 }.map { $0.1 }
            }
        }

        private nonisolated static func makeContextConversation(
            context: ExploreContext,
            topics: [ExploreTopic]
        ) -> ContextConversation {
            let convTopics: [ConversationTopic] = topics.map { topic in
                let scenarios = topic.scenarios.map { sc in
                    // Pick the recommended lesson if the API marked one,
                    // otherwise fall back to the first available lesson.
                    let lessonId =
                        sc.availableLessons.first(where: { $0.recommended })?.lessonId
                        ?? sc.availableLessons.first?.lessonId
                    return ConversationScenario(
                        id: sc.id,
                        title: sc.title,
                        levels: sc.availableLessons.map(\.cefr),
                        lessonId: lessonId
                    )
                }
                return ConversationTopic(
                    id: topic.id,
                    title: topic.name,
                    scenarios: scenarios
                )
            }

            // Look up the local brand asset + hex color for this context name.
            // Falls back to API thumbnail + neutral grey if a new context name
            // ships before the mapping is updated.
            let theme = contextTheme(for: context.name)

            return ContextConversation(
                id: context.id,
                name: context.name,
                imageURL: theme.assetName ?? context.thumbnailUrl,
                color: theme.colorHex,
                topics: convTopics
            )
        }

        /// Brand asset + hex per context name. Mirrors the original
        /// `ContextConversation.previewSamples` so the card stroke, gradient
        /// connector dots, and topic-row backgrounds keep the hand-tuned look.
        private nonisolated static func contextTheme(
            for name: String
        ) -> (assetName: String?, colorHex: String) {
            switch name {
            case "Work":          return ("img_context_work",          "E3994F")
            case "Finance":       return ("img_context_finance",       "6EAC80")
            case "Health":        return ("img_context_health",        "16AFC2")
            case "Hobby":         return ("img_context_hobby",         "B47FCD")
            case "Learning":      return ("img_context_learning",      "58A1DC")
            case "Travel":        return ("img_context_travel",        "6DB286")
            case "Social Media":  return ("img_context_social_media",  "D97E96")
            case "Daily Life":    return ("img_context_daily_life",    "DBAC7B")
            default:              return (nil,                          "8E8E93")
            }
        }
    }
}
