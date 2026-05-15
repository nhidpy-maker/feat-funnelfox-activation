import CoreText
import OSLog
import SwiftUI

enum AppFont {
    static func registerCustomFonts() {
        for weight in Weight.allCases {
            let name = weight.postScriptName
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else {
                AppLogger.app.error("Font file missing in bundle: \(name).ttf")
                continue
            }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                let message = error?.takeRetainedValue().localizedDescription ?? "unknown"
                AppLogger.app.error("Failed to register font \(name): \(message)")
            }
        }
    }

    static let largeTitle  = custom(size: 34, weight: .bold,     relativeTo: .largeTitle)
    static let title1      = custom(size: 28, weight: .bold,     relativeTo: .title)
    static let title2      = custom(size: 22, weight: .semibold, relativeTo: .title2)
    static let title3      = custom(size: 20, weight: .semibold, relativeTo: .title3)

    static let headline    = custom(size: 17, weight: .semibold, relativeTo: .headline)
    static let body        = custom(size: 17, weight: .regular,  relativeTo: .body)
    static let callout     = custom(size: 16, weight: .regular,  relativeTo: .callout)
    static let subheadline = custom(size: 15, weight: .regular,  relativeTo: .subheadline)
    static let footnote    = custom(size: 13, weight: .regular,  relativeTo: .footnote)
    static let caption1    = custom(size: 12, weight: .regular,  relativeTo: .caption)
    static let caption2    = custom(size: 11, weight: .regular,  relativeTo: .caption2)

    static func custom(size: CGFloat, weight: Weight, relativeTo style: Font.TextStyle) -> Font {
        .custom(weight.postScriptName, size: size, relativeTo: style)
    }

    enum Weight: CaseIterable {
        case regular, medium, semibold, bold

        var postScriptName: String {
            switch self {
            case .regular:  return "BricolageGrotesque-Regular"
            case .medium:   return "BricolageGrotesque-Medium"
            case .semibold: return "BricolageGrotesque-SemiBold"
            case .bold:     return "BricolageGrotesque-Bold"
            }
        }
    }
}
