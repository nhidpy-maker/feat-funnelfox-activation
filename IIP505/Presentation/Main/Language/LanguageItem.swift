//
//  LanguageItem.swift
//  IIP505
//
//  Created by MacMini0054 on 26/5/26.
//

import Foundation

struct LanguageItem: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let englishName: String
    let countryCode: String
    /// ISO code sent to `PATCH /auth/me` (`vi`, `en`, `ja`, ...). See API doc §12.3.
    let localeCode: String

    var flagEmoji: String {
        let base: UInt32 = 0x1F1E6 - 0x41  // Regional Indicator A − ASCII 'A'
        let scalars = countryCode.uppercased().unicodeScalars.compactMap { char -> Unicode.Scalar? in
            Unicode.Scalar(char.value + base)
        }
        guard scalars.count == 2 else { return "🌐" }
        return String(String.UnicodeScalarView(scalars))
    }

    func matches(query: String) -> Bool {
        guard !query.isEmpty else { return true }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return name.range(of: query, options: options) != nil
            || englishName.range(of: query, options: options) != nil
    }
}

extension LanguageItem {
    // V1: only English is available as a target language at launch.
    static let targetLanguages: [LanguageItem] = [
        LanguageItem(id: "US", name: "English",      englishName: "English",    countryCode: "US", localeCode: "en"),
    ]

    // V1: supported native (L1) languages — AC4.
    static let nativeLanguages: [LanguageItem] = [
        LanguageItem(id: "US", name: "English",      englishName: "English",    countryCode: "US", localeCode: "en"),
        LanguageItem(id: "VN", name: "Tiếng Việt",   englishName: "Vietnamese", countryCode: "VN", localeCode: "vi"),
        LanguageItem(id: "DE", name: "Deutsch",      englishName: "German",     countryCode: "DE", localeCode: "de"),
        LanguageItem(id: "IN", name: "हिन्दी",        englishName: "Hindi",      countryCode: "IN", localeCode: "hi"),
        LanguageItem(id: "FR", name: "Français",     englishName: "French",     countryCode: "FR", localeCode: "fr"),
        LanguageItem(id: "ES", name: "Español",      englishName: "Spanish",    countryCode: "ES", localeCode: "es"),
        LanguageItem(id: "PT", name: "Português",    englishName: "Portuguese", countryCode: "PT", localeCode: "pt"),
        LanguageItem(id: "TH", name: "ไทย",          englishName: "Thai",       countryCode: "TH", localeCode: "th"),
        LanguageItem(id: "JP", name: "日本語",        englishName: "Japanese",   countryCode: "JP", localeCode: "ja"),
        LanguageItem(id: "KR", name: "한국어",        englishName: "Korean",     countryCode: "KR", localeCode: "ko"),
    ]
}
