// EnglishTutor/Onboarding/OnboardingConfig.swift
import Foundation

// MARK: - Top level
struct OnboardingActiveConfig: Codable, Equatable {
    let schemaVersion: Int
    let publishedAt: String
    let publishedBy: String
    let flows: [FlowEntry]
    let fallbackFlowId: String

    enum CodingKeys: String, CodingKey {
        case schemaVersion = "schema_version"
        case publishedAt   = "published_at"
        case publishedBy   = "published_by"
        case flows
        case fallbackFlowId = "fallback_flow_id"
    }
}

struct FlowEntry: Codable, Equatable {
    let flowId: String
    let weight: Int
    let spec: FlowSpec

    enum CodingKeys: String, CodingKey {
        case flowId = "flow_id"
        case weight
        case spec
    }
}

struct FlowSpec: Codable, Equatable {
    let flowId: String
    let name: String
    let screens: [ScreenEntry]
    let sectionCount: Int

    enum CodingKeys: String, CodingKey {
        case flowId       = "flow_id"
        case name
        case screens
        case sectionCount = "section_count"
    }
}

// MARK: - Screens

struct ScreenEntry: Codable, Equatable {
    let id: String
    let enabled: Bool
    let spec: ScreenSpec

    enum CodingKeys: String, CodingKey { case type, id, enabled, spec }

    init(id: String, enabled: Bool, spec: ScreenSpec) {
        self.id = id; self.enabled = enabled; self.spec = spec
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.enabled = try c.decode(Bool.self, forKey: .enabled)
        let type = try c.decode(String.self, forKey: .type)
        switch type {
        case "story":         self.spec = .story(try c.decode(StorySpec.self, forKey: .spec))
        case "paywall":       self.spec = .paywall(try c.decode(PaywallSpec.self, forKey: .spec))
        case "question":      self.spec = .question(try c.decode(QuestionSpec.self, forKey: .spec))
        case "summary":       self.spec = .summary(try c.decode(SummarySpec.self, forKey: .spec))
        case "loading":       self.spec = .loading(try c.decode(LoadingSpec.self, forKey: .spec))
        case "learning_path": self.spec = .learningPath
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: c,
                debugDescription: "Unknown screen type: \(type)")
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(enabled, forKey: .enabled)
        switch spec {
        case .story(let s):     try c.encode("story", forKey: .type);         try c.encode(s, forKey: .spec)
        case .paywall(let s):   try c.encode("paywall", forKey: .type);       try c.encode(s, forKey: .spec)
        case .question(let s):  try c.encode("question", forKey: .type);      try c.encode(s, forKey: .spec)
        case .summary(let s):   try c.encode("summary", forKey: .type);       try c.encode(s, forKey: .spec)
        case .loading(let s):   try c.encode("loading", forKey: .type);       try c.encode(s, forKey: .spec)
        case .learningPath:
            try c.encode("learning_path", forKey: .type)
            try c.encode([String: String](), forKey: .spec)
        }
    }
}

enum ScreenSpec: Equatable {
    case story(StorySpec)
    case paywall(PaywallSpec)
    case question(QuestionSpec)
    case summary(SummarySpec)
    case loading(LoadingSpec)
    case learningPath
}

// MARK: - Per-type specs

struct StorySpec: Codable, Equatable {
    let imageUrl: String
    let title: String
    let subtitle: String
    let ctaText: String
    let showBackButton: Bool

    enum CodingKeys: String, CodingKey {
        case imageUrl        = "image_url"
        case title
        case subtitle
        case ctaText         = "cta_text"
        case showBackButton  = "show_back_button"
    }
}

struct PaywallSpec: Codable, Equatable {
    let offeringId: String
    enum CodingKeys: String, CodingKey { case offeringId = "offering_id" }
}

struct SummarySpec: Codable, Equatable {
    let title: String
    let ctaText: String
    let rows: [SummaryRow]
    enum CodingKeys: String, CodingKey { case title; case ctaText = "cta_text"; case rows }
}

struct SummaryRow: Codable, Equatable {
    let label: String
    let fieldKey: String
    let style: SummaryRowStyle
    enum CodingKeys: String, CodingKey { case label; case fieldKey = "field_key"; case style }
}

enum SummaryRowStyle: String, Codable, Equatable {
    case `default`, highlight
    case halfLeft  = "half_left"
    case halfRight = "half_right"
}

struct LoadingSpec: Codable, Equatable {
    let title: String
    let subtitle: String
    let lottieUrl: String?
    /// Drives both the loading screen's minimum visible time *and* the
    /// submission request timeout (see `OnboardingFinalizeViewModel`).
    let minDurationMs: Int

    enum CodingKeys: String, CodingKey {
        case title, subtitle
        case lottieUrl     = "lottie_url"
        case minDurationMs = "min_duration_ms"
    }
}

// MARK: - Question + inputs

struct QuestionSpec: Codable, Equatable {
    let fieldKey: String
    let section: Int
    let sectionPosition: Int
    let title: String
    let subtitle: String?
    let input: QuestionInput
    let ctaText: String
    let skippable: Bool
    /// Optional hero image — currently only consumed by the info-screen
    /// branch of SingleSelectCardsRenderer (q07 "Let's find your
    /// perfect starting point!"). Bare names resolve to bundled
    /// assets, URLs are fetched remotely.
    let heroImageUrl: String?

    enum CodingKeys: String, CodingKey {
        case fieldKey        = "field_key"
        case section
        case sectionPosition = "section_position"
        case title, subtitle, input
        case ctaText         = "cta_text"
        case skippable
        case heroImageUrl    = "hero_image_url"
    }
}

enum QuestionInput: Equatable {
    case text(TextInput)
    case singleSelectList(SingleSelectListInput)
    case singleSelectCards(SingleSelectCardsInput)
    case gridTiles(GridTilesInput)
}

extension QuestionInput: Codable {
    private enum K: String, CodingKey { case type }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: K.self)
        let type = try c.decode(String.self, forKey: .type)
        let single = try decoder.singleValueContainer()
        switch type {
        case "text":                 self = .text(try single.decode(TextInput.self))
        case "single_select_list":   self = .singleSelectList(try single.decode(SingleSelectListInput.self))
        case "single_select_cards":  self = .singleSelectCards(try single.decode(SingleSelectCardsInput.self))
        case "grid_tiles":           self = .gridTiles(try single.decode(GridTilesInput.self))
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: c,
                debugDescription: "Unknown input type: \(type)")
        }
    }
    func encode(to encoder: Encoder) throws {
        var s = encoder.singleValueContainer()
        switch self {
        case .text(let v):                try s.encode(v)
        case .singleSelectList(let v):    try s.encode(v)
        case .singleSelectCards(let v):   try s.encode(v)
        case .gridTiles(let v):           try s.encode(v)
        }
    }
}

struct TextInput: Codable, Equatable {
    let type: String
    let placeholder: String
    let maxLength: Int
    let hint: String?
    /// Optional list of hints to cycle through under the field. When
    /// present (and non-empty) the renderer slide-fades between them
    /// every few seconds; `hint` is only used as a fallback for older
    /// configs that only ship a single string.
    let hintOptions: [String]?
    let keyboard: KeyboardKind
    enum CodingKeys: String, CodingKey {
        case type, placeholder
        case maxLength = "max_length"
        case hint
        case hintOptions = "hint_options"
        case keyboard
    }
}

enum KeyboardKind: String, Codable, Equatable {
    case `default`, email, number
}

struct SingleSelectListInput: Codable, Equatable {
    let type: String
    let searchable: Bool
    let options: [ListOption]
}

struct ListOption: Codable, Equatable {
    let value: String
    let label: String
    let iconUrl: String?
    enum CodingKeys: String, CodingKey { case value, label; case iconUrl = "icon_url" }
}

struct SingleSelectCardsInput: Codable, Equatable {
    let type: String
    let options: [CardOption]
}

struct CardOption: Codable, Equatable {
    let value: String
    let label: String
    let rows: [CardRow]
}

struct CardRow: Codable, Equatable {
    let left: String
    let right: String
}

struct GridTilesInput: Codable, Equatable {
    let type: String
    let columns: Int
    let options: [TileOption]
    /// Optional cap on multi-select grids (e.g. q06 "pick 3 topics"
    /// uses max_selections=3). When nil, the grid is single-select
    /// and behaves like every other gridTiles question — tap commits
    /// the value and advances on Continue.
    let maxSelections: Int?
    enum CodingKeys: String, CodingKey {
        case type, columns, options
        case maxSelections = "max_selections"
    }
}

struct TileOption: Codable, Equatable {
    let value: String
    let label: String
    let iconUrl: String?
    enum CodingKeys: String, CodingKey { case value, label; case iconUrl = "icon_url" }
}

// MARK: - Answer value (used by OnboardingUserProfile)

enum AnswerValue: Codable, Equatable {
    case text(String)
    case single(String)        // option value
    case multi([String])       // reserved for future multi-select

    enum CodingKeys: String, CodingKey { case kind, value, values }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try c.decode(String.self, forKey: .kind)
        switch kind {
        case "text":   self = .text(try c.decode(String.self, forKey: .value))
        case "single": self = .single(try c.decode(String.self, forKey: .value))
        case "multi":  self = .multi(try c.decode([String].self, forKey: .values))
        default:
            throw DecodingError.dataCorruptedError(forKey: .kind, in: c,
                debugDescription: "Unknown answer kind: \(kind)")
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .text(let v):   try c.encode("text",   forKey: .kind); try c.encode(v, forKey: .value)
        case .single(let v): try c.encode("single", forKey: .kind); try c.encode(v, forKey: .value)
        case .multi(let v):  try c.encode("multi",  forKey: .kind); try c.encode(v, forKey: .values)
        }
    }

    var analyticsKind: String {
        switch self {
        case .text:   return "text"
        case .single: return "single"
        case .multi:  return "grid"
        }
    }

    var displayString: String {
        switch self {
        case .text(let s):   return s
        case .single(let s): return s
        case .multi(let v):  return v.joined(separator: ", ")
        }
    }
}
