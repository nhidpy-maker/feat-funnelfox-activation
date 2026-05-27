//
//  LanguageSettingViewModel.swift
//  IIP505
//
//  Created by MacMini0054 on 26/5/26.
//

import Foundation
import os

@MainActor
@Observable
final class LanguageSettingViewModel: BaseViewModel {
    let languageType: LanguageType
    private let initialSelectedId: String
    private(set) var selectedId: String
    var searchText: String = ""

    private(set) var isUpdating: Bool = false
    private(set) var updateError: String?

    private let updateProfileUseCase: UpdateProfileUseCase

    private var sourceLanguages: [LanguageItem] {
        languageType == .target ? LanguageItem.targetLanguages : LanguageItem.nativeLanguages
    }

    var filteredLanguages: [LanguageItem] {
        let trimmed = searchText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return sourceLanguages }
        return sourceLanguages.filter { $0.matches(query: trimmed) }
    }

    init(
        languageType: LanguageType,
        selectedId: String,
        updateProfileUseCase: UpdateProfileUseCase
    ) {
        self.languageType         = languageType
        self.initialSelectedId    = selectedId
        self.selectedId           = selectedId
        self.updateProfileUseCase = updateProfileUseCase
    }

    func select(_ item: LanguageItem) {
        selectedId = item.id
    }

    func clearError() { updateError = nil }

    /// Persists the selected language via `PATCH /auth/me` when it changed.
    /// Returns the saved item on success (or no-op when unchanged / target-side)
    /// so the view can propagate it to the shared `SettingViewModel` and pop.
    /// Returns `nil` when the API call failed — the view stays on screen with
    /// `updateError` populated so an alert can be shown.
    func confirmSelection() async -> LanguageItem? {
        guard let item = sourceLanguages.first(where: { $0.id == selectedId }) else {
            return nil
        }

        // No change — skip API, just propagate so caller can pop.
        guard selectedId != initialSelectedId else { return item }

        // Target language is fixed to English in v1 — no API call needed.
        guard languageType == .native else { return item }

        isUpdating = true
        defer { isUpdating = false }

        do {
            _ = try await updateProfileUseCase.execute(
                .init(nativeLocale: item.localeCode)
            )
            return item
        } catch {
            AppLogger.app.error("Update native locale failed: \(error)")
            updateError = "Failed to update language. Please try again."
            return nil
        }
    }
}
