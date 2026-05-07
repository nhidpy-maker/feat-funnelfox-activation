import SwiftUI

enum AppColor {
    static let background    = Color("Background")
    static let surface       = Color("Surface")
    static let textPrimary   = Color("TextPrimary")
    static let textSecondary = Color("TextSecondary")
    static let textTertiary  = Color("TextTertiary")
    static let separator     = Color("Separator")
    static let border        = Color("Border")
    static let success       = Color("Success")
    static let warning       = Color("Warning")
    static let error         = Color("Error")
    static let info          = Color("Info")

    enum Brand {
        static let primary50   = Color("Primary50")
        static let primary100  = Color("Primary100")
        static let primary200  = Color("Primary200")
        static let primary300  = Color("Primary300")
        static let primary400  = Color("Primary400")
        static let primary     = Color("Primary500")
        static let primary600  = Color("Primary600")
        static let primaryDark = Color("Primary700")
        static let primary800  = Color("Primary800")
        static let primary900  = Color("Primary900")
    }

    enum Badge {
        static let streakBackground = Color(hex: "#FFEBE5")
        static let streakAccent     = Color(hex: "#FF6536")
        static let proBackground    = Color(hex: "#FFF8E5")
        static let proBorder        = Color(hex: "#FFC943")
        static let proAccent        = Color(hex: "#FFAA39")
    }

    enum LearningPath {
        static let completed = Color(hex: "#119D6A")
        static let upcoming  = Color(hex: "#D49115")
        static let locked    = Color(hex: "#7C8592")
    }
}
