//
//  SettingViewModel.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import Foundation

@MainActor
@Observable
final class SettingViewModel: BaseViewModel {
    private(set) var targetLanguageId: String = "US"
    private(set) var nativeLanguageId: String = "US"
    private(set) var isPro: Bool = false

    var targetLanguage: String {
        LanguageItem.targetLanguages.first { $0.id == targetLanguageId }?.name ?? "English"
    }

    var nativeLanguage: String {
        LanguageItem.nativeLanguages.first { $0.id == nativeLanguageId }?.name ?? "English"
    }

    func selectLanguage(_ item: LanguageItem, type: LanguageType) {
        switch type {
        case .target: targetLanguageId = item.id
        case .native: nativeLanguageId = item.id
        }
    }
    
    func openPrivacyPolicy() {
        
    }
    
    func openTermOfUse() {
        
    }
}
