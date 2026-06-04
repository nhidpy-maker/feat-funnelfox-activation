// EnglishTutor/Onboarding/Renderers/Question/GridTilesRenderer.swift
import SwiftUI
import Observation

/// 2×N grid of tappable tiles — covers q02 (gender), q03 (age), q12-15
/// (yes/no), q17 (speaking confidence), q18 (AI feeling), q19 (feedback
/// style), q20 (practice time), and the many other "pick one of a few
/// labelled options" screens in the bundled flow.
///
/// Each tile is a square-ish white-glass card with a large emoji at the
/// top + a label below. Tap = auto-commit. Tiles that don't pair up evenly
/// (e.g. q03 has 5 age options) just leave a gap at the end of the grid.
///
/// Multi-select is enabled when the spec includes `max_selections > 1`
/// (q06 "pick 3 topics"). In that mode tapping toggles membership in
/// `state.multiSelected` up to the cap, the Continue pill is enabled
/// when at least one tile is selected, and `submit()` ships an
/// `.multi([String])` answer. Single-select tiles auto-commit nothing;
/// the user still taps Continue to advance.
struct GridTilesRenderer: View {
    let input: GridTilesInput
    let onCommit: (AnswerValue) -> Void
    @State private var state = TilesState()
    @State private var revealed: Bool = false
    @State private var overscrollTop: CGFloat = 0
    @State private var overscrollBottom: CGFloat = 0
    @State private var pulseScale: CGFloat = 1.0
    /// Last-tapped value — used to scope the 1.04× pulse to just the
    /// freshly-tapped tile so the entire selection set doesn't
    /// re-pulse on every toggle in multi-select mode.
    @State private var lastTappedValue: String?

    /// True when the spec opted into multi-select via `max_selections`.
    private var isMultiSelect: Bool { (input.maxSelections ?? 1) > 1 }
    private var maxSelections: Int { max(1, input.maxSelections ?? 1) }

    init(input: GridTilesInput,
         onCommit: @escaping (AnswerValue) -> Void,
         initialAnswer: AnswerValue? = nil) {
        self.input = input
        self.onCommit = onCommit
        // Seed selection from a previously committed answer so navigating
        // back to this screen restores the user's prior pick(s) — both
        // single-tile and multi-pill modes.
        let seeded = TilesState()
        switch initialAnswer {
        case .single(let v):  seeded.selectedValue = v
        case .multi(let arr): seeded.multiSelected = Set(arr)
        default: break
        }
        _state = State(initialValue: seeded)
    }

    var selectedValue: String? {
        get { state.selectedValue }
        nonmutating set { state.selectedValue = newValue }
    }

    /// Group options into rows of `input.columns`. A partial last row
    /// is rendered as a single full-row-width tile so a lone option
    /// (e.g. "Prefer not to say" on q02) doesn't dangle in the left
    /// column.
    private var rowsGroups: [[TileOption]] {
        let cols = max(1, input.columns)
        return stride(from: 0, to: input.options.count, by: cols).map { start in
            Array(input.options[start..<min(start + cols, input.options.count)])
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            ScrollView(showsIndicators: false) {
                if isMultiSelect {
                    pillFlow
                        .opacity(revealed ? 1 : 0)
                        .offset(y: revealed ? 0 : 18)
                        .animation(OnboardingMotion.entrySpring, value: revealed)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                } else {
                    tileGrid
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                }
            }
            .scrollBounceBehavior(.always)
            .onOnboardingScroll(top: $overscrollTop, bottom: $overscrollBottom)
            OnboardingCTAButton("Continue", isEnabled: ctaEnabled) {
                submit()
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: 50_000_000)
            revealed = true
        }
    }

    /// Single-select grid (q02 gender, q03 age, q12-15 yes/no, q17-20).
    /// Manual VStack of HStack rows so the orphan tile on partial last
    /// rows can claim the full row width via .frame(maxWidth: .infinity).
    /// Avoids containerRelativeFrame (which breaks SwiftUI view mounting
    /// on iOS 18.6 — memory note swiftui-containerrelativeframe-gotcha).
    private var tileGrid: some View {
        VStack(spacing: 12) {
            ForEach(Array(rowsGroups.enumerated()), id: \.offset) { rowIdx, rowOpts in
                let isRevealed = revealed && rowIdx < 8
                HStack(spacing: 12) {
                    ForEach(rowOpts, id: \.value) { opt in
                        tile(opt).frame(maxWidth: .infinity)
                    }
                }
                .opacity(isRevealed ? 1 : 0)
                .offset(y: (isRevealed ? 0 : 18)
                        + OnboardingElastic.offsetY(
                            index: rowIdx,
                            total: max(1, rowsGroups.count),
                            overscrollTop: overscrollTop,
                            overscrollBottom: overscrollBottom))
                .animation(
                    OnboardingMotion.entrySpring
                        .delay(OnboardingMotion.stagger(for: rowIdx)),
                    value: revealed
                )
            }
        }
    }

    /// Multi-select pill flow (q06 "pick 3 topics"). Pills size to
    /// their intrinsic content width and wrap automatically — short
    /// labels like "Work" sit next to long ones like "Social Media"
    /// without being forced into a rigid grid.
    private var pillFlow: some View {
        PillFlowLayout(hSpacing: 8, vSpacing: 10) {
            ForEach(input.options, id: \.value) { opt in
                pill(opt)
            }
        }
    }

    @ViewBuilder
    private func pill(_ opt: TileOption) -> some View {
        let isSelected = state.multiSelected.contains(opt.value)
        let isPulsing  = isSelected && lastTappedValue == opt.value
        HStack(spacing: 6) {
            Text(emojiFor(opt.value))
                .font(.system(size: 16))
            Text(opt.label)
                .font(AppTheme.Font.body(14, isSelected ? .semibold : .medium))
                .foregroundStyle(OnboardingPalette.titleDark)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            Capsule(style: .continuous)
                .fill(isSelected
                      ? OnboardingPalette.accentBlue.opacity(0.12)
                      : Color.white.opacity(0.7))
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(isSelected
                                ? OnboardingPalette.accentBlue
                                : Color.white, lineWidth: 1.5)
                        .animation(OnboardingMotion.selectionPulse, value: isSelected)
                )
                .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 1)
        )
        .scaleEffect(isPulsing ? pulseScale : 1.0)
        .contentShape(Capsule())
        .onTapGesture { select(opt.value) }
    }

    @ViewBuilder
    private func tile(_ opt: TileOption) -> some View {
        let isSelected = isMultiSelect
            ? state.multiSelected.contains(opt.value)
            : state.selectedValue == opt.value
        let isPulsing = isSelected && lastTappedValue == opt.value
        VStack(spacing: 10) {
            iconView(for: opt)
            labelView(opt.label, isSelected: isSelected)
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 152)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.6))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isSelected
                                ? OnboardingPalette.accentBlue
                                : Color.white, lineWidth: 1)
                        .animation(OnboardingMotion.selectionPulse, value: isSelected)
                )
                .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
        )
        .scaleEffect(isPulsing ? pulseScale : 1.0)
        .contentShape(Rectangle())
        .onTapGesture { select(opt.value) }
    }

    @ViewBuilder
    private func iconView(for opt: TileOption) -> some View {
        if let urlString = opt.iconUrl,
           let url = URL(string: urlString),
           !urlString.isEmpty {
            AsyncImage(url: url) { img in
                img.resizable().scaledToFit()
            } placeholder: { Color.clear }
                .frame(width: 64, height: 64)
        } else {
            Text(emojiFor(opt.value))
                .font(.system(size: 48))
                .frame(height: 64)
        }
    }

    /// Labels in q08/q09 contain a newline ("A1\nSimple greetings"). The
    /// first line is rendered larger & bolder so it lines up with the
    /// Figma layout (CEFR code in big text + descriptor below).
    @ViewBuilder
    private func labelView(_ label: String, isSelected: Bool) -> some View {
        let parts = label.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
        if parts.count == 2 {
            VStack(spacing: 2) {
                Text(String(parts[0]))
                    .font(AppTheme.Font.display(16, .bold))
                    .foregroundStyle(OnboardingPalette.titleDark)
                Text(String(parts[1]))
                    .font(AppTheme.Font.body(11))
                    .foregroundStyle(OnboardingPalette.bodyMuted)
                    .multilineTextAlignment(.center)
            }
        } else {
            Text(label)
                .font(AppTheme.Font.body(15, isSelected ? .semibold : .medium))
                .foregroundStyle(OnboardingPalette.titleDark)
                .multilineTextAlignment(.center)
        }
    }

    /// Best-effort emoji fallback for v1 (icon_url is empty in the bundled
    /// JSON). Maps the canonical option `value` (snake_case) to an emoji
    /// taken from the corresponding Figma asset (3D liquid-glass icons in
    /// the source file, swapped for emoji here).
    private func emojiFor(_ value: String) -> String {
        switch value {
        // q02 gender
        case "male": return "🧑"
        case "female": return "👩"
        case "other": return "🥷"

        // q03 age
        case "under_18": return "👧"
        case "18_24":    return "🧑‍🎓"
        case "25_34":    return "👩‍💼"
        case "35_44":    return "🧔"
        case "45_plus":  return "👨‍🦳"

        // q06 topics
        case "work":         return "💼"
        case "daily_life":   return "🏠"
        case "hobby":        return "🎨"
        case "learning":     return "📚"
        case "cooking":      return "🍳"
        case "social_media": return "📱"
        case "travel":       return "✈️"
        case "shopping":     return "🛍️"
        case "cinema":       return "🎬"
        case "gaming":       return "🎮"
        case "technology":   return "💻"
        case "sports":       return "⚽️"
        case "music":        return "🎵"
        case "health":       return "🏥"
        case "fashion":      return "👗"
        case "culture":      return "🏛️"
        case "history":      return "📜"
        case "arts":         return "🎭"
        case "finance":      return "💰"

        // q08/q09 level
        case "a0": return "🌱"
        case "a1": return "🌿"
        case "a2": return "🌳"
        case "b1": return "🌲"
        case "b2": return "⛰️"
        case "c1": return "🚀"
        case "c2": return "🏆"

        // q11 timeline
        case "1_month":  return "📅"
        case "3_months": return "🗓️"
        case "6_months": return "📆"
        case "1_year":   return "🎯"
        case "help":     return "🤔"

        // q12/13/14/15 yes/no
        case "yes": return "👍"
        case "no":  return "👎"

        // q17 speaking confidence
        case "not_at_all":         return "😭"
        case "very_nervous":       return "🤯"
        case "nervous":            return "😰"
        case "somewhat_confident": return "😊"
        case "very_confident":     return "😎"

        // q18 AI feeling
        case "excited":  return "🤩"
        case "curious":  return "🤨"
        case "cautious": return "😟"

        // q19 feedback style
        case "gentle": return "😇"
        case "direct": return "🙂"
        case "strict": return "😠"

        // q20 practice time
        case "morning":   return "🌅"
        case "afternoon": return "☁️"
        case "evening":   return "🌙"
        case "flexible":  return "😎"

        default: return "✨"
        }
    }

    private var ctaEnabled: Bool {
        isMultiSelect ? !state.multiSelected.isEmpty : state.selectedValue != nil
    }

    func select(_ value: String) {
        if isMultiSelect {
            // Toggle membership. Re-tapping a selected tile
            // deselects it. New tiles are added up to the
            // `maxSelections` cap; once full, taps on unselected
            // tiles are no-ops (the user must deselect first).
            if state.multiSelected.contains(value) {
                state.multiSelected.remove(value)
            } else if state.multiSelected.count < maxSelections {
                state.multiSelected.insert(value)
            } else {
                // Cap hit — ignore the tap rather than silently
                // swapping out an arbitrary previous selection.
                return
            }
        } else {
            state.selectedValue = value
        }
        lastTappedValue = value
        withAnimation(OnboardingMotion.selectionPulse) { pulseScale = 1.04 }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 140_000_000)
            withAnimation(OnboardingMotion.entrySpring) { pulseScale = 1.0 }
            try? await Task.sleep(nanoseconds: 200_000_000)
            // Clear the focused-tile marker so subsequent re-renders
            // don't keep one tile scaled past the pulse.
            await MainActor.run {
                if lastTappedValue == value { lastTappedValue = nil }
            }
        }
    }

    func submit() {
        if isMultiSelect {
            let values = Array(state.multiSelected)
            guard !values.isEmpty else { return }
            onCommit(.multi(values))
        } else {
            guard let v = state.selectedValue else { return }
            onCommit(.single(v))
        }
    }

    @Observable
    final class TilesState {
        var selectedValue: String?
        var multiSelected: Set<String> = []
    }
}
