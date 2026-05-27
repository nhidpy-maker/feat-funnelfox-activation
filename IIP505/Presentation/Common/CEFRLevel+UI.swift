import Foundation

extension CEFRLevel {
    var subtitle: String {
        switch self {
        case .a0: return "Starting from zero"
        case .a1: return "Simple greetings"
        case .a2: return "Short conversation"
        case .b1: return "Detailed speaking"
        case .b2: return "Fluent & Natural"
        case .c1: return "Expert in any topic"
        case .c2: return "Native-like"
        }
    }

    // Asset name pattern: ic_a1_level, ic_b2_level, etc.
    var icon: String { "ic_\(rawValue.lowercased())_level" }

    var isRecommended: Bool { self == .b1 }
}
