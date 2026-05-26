//
//  LanguageSettingViewModel.swift
//  IIP505
//
//  Created by MacMini0054 on 26/5/26.
//

import Foundation

@MainActor
@Observable
final class LanguageSettingViewModel: BaseViewModel {
    let languageType: LanguageType
    private(set) var selectedId: String
    var searchText: String = ""

    private var sourceLanguages: [LanguageItem] {
        languageType == .target ? LanguageItem.targetLanguages : LanguageItem.nativeLanguages
    }

    var filteredLanguages: [LanguageItem] {
        let trimmed = searchText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return sourceLanguages }
        return sourceLanguages.filter { $0.matches(query: trimmed) }
    }

    init(languageType: LanguageType, selectedId: String) {
        self.languageType = languageType
        self.selectedId = selectedId
    }

    func select(_ item: LanguageItem) {
        selectedId = item.id
    }
}
