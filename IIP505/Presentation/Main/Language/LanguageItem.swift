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
        LanguageItem(id: "US", name: "English",      englishName: "English",    countryCode: "US"),
    ]

    // V1: supported native (L1) languages — AC4.
    static let nativeLanguages: [LanguageItem] = [
        LanguageItem(id: "US", name: "English",      englishName: "English",    countryCode: "US"),
        LanguageItem(id: "VN", name: "Tiếng Việt",   englishName: "Vietnamese", countryCode: "VN"),
        LanguageItem(id: "DE", name: "Deutsch",      englishName: "German",     countryCode: "DE"),
        LanguageItem(id: "IN", name: "हिन्दी",        englishName: "Hindi",      countryCode: "IN"),
        LanguageItem(id: "FR", name: "Français",     englishName: "French",     countryCode: "FR"),
        LanguageItem(id: "ES", name: "Español",      englishName: "Spanish",    countryCode: "ES"),
        LanguageItem(id: "PT", name: "Português",    englishName: "Portuguese", countryCode: "PT"),
        LanguageItem(id: "TH", name: "ไทย",          englishName: "Thai",       countryCode: "TH"),
        LanguageItem(id: "JP", name: "日本語",        englishName: "Japanese",   countryCode: "JP"),
        LanguageItem(id: "KR", name: "한국어",        englishName: "Korean",     countryCode: "KR"),
    ]
}
