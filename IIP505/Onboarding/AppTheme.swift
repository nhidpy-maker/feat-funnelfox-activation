import SwiftUI

/// Centralised design tokens taken from the Figma `iOS-English-App`
/// file. Anything visual in the Explore / Brief / Lesson / Report
/// screens should reference these — never hardcode a hex.
///
/// Bricolage Grotesque is the canonical display font but isn't bundled
/// yet; `AppFont` falls back to SF Pro / SF Pro Rounded. When the .otf
/// files land, swap `Self.uiFont` to load the embedded family.
enum AppTheme {

    // MARK: - Colors

    enum Color {
        static let appBg          = SwiftUI.Color(hex: 0xF1F5FD)
        static let brandBlue      = SwiftUI.Color(hex: 0x56AAEF) // active card / mic idle
        static let brandBlueActive = SwiftUI.Color(hex: 0x3EA5EF) // active tab label
        static let inactiveGray   = SwiftUI.Color(hex: 0x9DB2CE)
        static let bodyText       = SwiftUI.Color(hex: 0x3D3D3D)
        static let titleDark      = SwiftUI.Color(hex: 0x252525)
        static let subduedText    = SwiftUI.Color(hex: 0x777777)

        // Badges
        static let streakRed      = SwiftUI.Color(hex: 0xFF6536)
        static let streakBg       = SwiftUI.Color(hex: 0xFFEBE5)
        static let proGold        = SwiftUI.Color(hex: 0xFFAA39)
        static let proBorder      = SwiftUI.Color(hex: 0xFFC943)
        static let proBg          = SwiftUI.Color(hex: 0xFFF8E5)

        // Pastel category tints (behind the blue inner card)
        static let tintPurple     = SwiftUI.Color(hex: 0xE9DFFA)
        static let tintBlue       = SwiftUI.Color(hex: 0xD5E2F8)
        static let tintPink       = SwiftUI.Color(hex: 0xF8E7E8)
        static let tintGreen      = SwiftUI.Color(hex: 0xDDF3E1)
        static let tintYellow     = SwiftUI.Color(hex: 0xFCF1D6)

        // Recording state
        static let recordingGreen = SwiftUI.Color(hex: 0x42C46A)
    }

    // MARK: - Font

    /// Bricolage Grotesque is the canonical Figma font; .ttf files
    /// live in EnglishTutor/Resources/Fonts and are registered in
    /// project.yml's UIAppFonts. If the family fails to load at
    /// runtime (e.g. .ttf wasn't copied into the bundle), the helpers
    /// fall back to the system font silently.
    enum Font {
        private static let family = "BricolageGrotesque"

        private static func name(for weight: SwiftUI.Font.Weight) -> String {
            switch weight {
            case .heavy, .black, .bold: return "\(family)-Bold"
            case .semibold:             return "\(family)-SemiBold"
            case .medium:               return "\(family)-Medium"
            default:                    return "\(family)-Regular"
            }
        }

        static func display(_ size: CGFloat, _ weight: SwiftUI.Font.Weight = .bold) -> SwiftUI.Font {
            .custom(name(for: weight), size: size)
        }
        static func body(_ size: CGFloat, _ weight: SwiftUI.Font.Weight = .regular) -> SwiftUI.Font {
            .custom(name(for: weight), size: size)
        }
    }

    // MARK: - Geometry

    enum Radius {
        static let card: CGFloat = 20
        static let row: CGFloat = 16
        static let level: CGFloat = 12
        static let pill: CGFloat = 100
        static let bigPill: CGFloat = 32
    }

    enum Shadow {
        static let card: (color: SwiftUI.Color, radius: CGFloat, x: CGFloat, y: CGFloat) =
            (SwiftUI.Color.black.opacity(0.05), 16, 0, 4)
    }

    // MARK: - Per-context theming

    /// Theme triple for one `LessonContext`. Picked up from the Figma
    /// design (context cards have a coloured stroke; the topic list
    /// below tints accent + pastel backplate to match).
    struct ContextTheme {
        let primary: SwiftUI.Color   // topic-card inner accent
        let tint: SwiftUI.Color      // pastel backplate behind topic card
        let card: SwiftUI.Color      // context-card border + gradient base
    }

    /// Bundled per-context cover image (extracted from Figma node
    /// 1476:32180 — the canonical context strip). Returns the asset
    /// name to feed `Image(...)`, or `nil` if no image is available
    /// for that context (callers fall back to the tinted gradient).
    static func imageName(forContext name: String) -> String? {
        switch name.lowercased() {
        case "work":         return "ContextWork"
        case "daily life":   return "ContextDailyLife"
        case "travel":       return "ContextTravel"
        case "hobby":        return "ContextHobby"
        case "health":       return "ContextHealth"
        case "finance":      return "ContextFinance"
        case "learning":     return "ContextLearning"
        case "social media": return "ContextSocialMedia"
        default:             return nil
        }
    }

    /// Resolve a `ContextTheme` from a context's display name.
    /// Colours pulled from the Figma `Explore` variants (file
    /// `FSbG2FIBhHsCxSv7wmGnwh`, node 1414:20158 — each context has
    /// its own coloured variant of the topic card). Falls back to
    /// brand blue for anything unknown so the UI never blows up if
    /// the sheet adds a new context name.
    static func theme(forContext name: String) -> ContextTheme {
        switch name.lowercased() {
        case "work":
            // Warm orange
            return .init(primary: SwiftUI.Color(hex: 0xE3994F),
                         tint:    SwiftUI.Color(hex: 0xFCE8D2),
                         card:    SwiftUI.Color(hex: 0xE3994F))
        case "daily life":
            // Fresh leafy green (was brown by mistake)
            return .init(primary: SwiftUI.Color(hex: 0x4FB372),
                         tint:    SwiftUI.Color(hex: 0xD7F0DE),
                         card:    SwiftUI.Color(hex: 0x4FB372))
        case "travel":
            // Sky blue / cyan
            return .init(primary: SwiftUI.Color(hex: 0x4FA3E0),
                         tint:    SwiftUI.Color(hex: 0xD4E8F7),
                         card:    SwiftUI.Color(hex: 0x4FA3E0))
        case "hobby":
            // Vibrant purple
            return .init(primary: SwiftUI.Color(hex: 0x9B5FE0),
                         tint:    SwiftUI.Color(hex: 0xE9DFFA),
                         card:    SwiftUI.Color(hex: 0x9B5FE0))
        case "health":
            // Teal (distinct from Daily Life green)
            return .init(primary: SwiftUI.Color(hex: 0x2EB8AE),
                         tint:    SwiftUI.Color(hex: 0xCFEEEC),
                         card:    SwiftUI.Color(hex: 0x2EB8AE))
        case "finance":
            // Honey yellow
            return .init(primary: SwiftUI.Color(hex: 0xE0B23B),
                         tint:    SwiftUI.Color(hex: 0xFAEFC9),
                         card:    SwiftUI.Color(hex: 0xE0B23B))
        case "learning":
            // Deep indigo
            return .init(primary: SwiftUI.Color(hex: 0x4E5EC8),
                         tint:    SwiftUI.Color(hex: 0xDADFF5),
                         card:    SwiftUI.Color(hex: 0x4E5EC8))
        case "social media":
            // Hot pink
            return .init(primary: SwiftUI.Color(hex: 0xE45D9C),
                         tint:    SwiftUI.Color(hex: 0xFAD9E7),
                         card:    SwiftUI.Color(hex: 0xE45D9C))
        default:
            return .init(primary: AppTheme.Color.brandBlue,
                         tint:    AppTheme.Color.tintBlue,
                         card:    AppTheme.Color.brandBlue)
        }
    }
}

// MARK: - SwiftUI helpers

extension Color {
    /// Build a `Color` from a 24-bit hex literal (e.g. `0x56AAEF`).
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

extension View {
    /// White-glass card recipe used across Explore / Brief / Report:
    /// translucent fill, white hairline border, soft drop shadow.
    func glassCard(
        cornerRadius: CGFloat = AppTheme.Radius.row,
        fill: Color = .white.opacity(0.6),
        borderColor: Color = .white
    ) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(fill)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
            .shadow(
                color: AppTheme.Shadow.card.color,
                radius: AppTheme.Shadow.card.radius,
                x: AppTheme.Shadow.card.x,
                y: AppTheme.Shadow.card.y
            )
    }
}
