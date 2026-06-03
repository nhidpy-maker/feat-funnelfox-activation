// EnglishTutor/Onboarding/Renderers/Question/SingleSelectListRenderer.swift
import SwiftUI
import Observation

/// Searchable single-select list — Figma q04/q05 ("mother tongue" /
/// "language to learn"). Each row is a white-glass card with a flag (or
/// emoji fallback derived from the option `value`), the label, and a
/// radio circle on the right. Tap a row = auto-commit with a brief
/// flash for visual feedback.
struct SingleSelectListRenderer: View {
    let input: SingleSelectListInput
    let onCommit: (AnswerValue) -> Void
    @State private var state = ListState()
    /// Stagger reveal — rows fade up one at a time on first appear.
    @State private var revealed: Bool = false
    /// Mochi overscroll deltas, fed by `onOnboardingScroll` and
    /// consumed via `OnboardingElastic.offsetY(...)`.
    @State private var overscrollTop: CGFloat = 0
    @State private var overscrollBottom: CGFloat = 0
    /// Selection pulse — bumps to 1.04 then springs back to 1.0
    /// whenever the user taps a row. Keyed by `state.selectedValue`
    /// so the pulse fires on every distinct selection.
    @State private var pulseScale: CGFloat = 1.0

    init(input: SingleSelectListInput,
         onCommit: @escaping (AnswerValue) -> Void,
         initialAnswer: AnswerValue? = nil) {
        self.input = input
        self.onCommit = onCommit
        // Seed selection from a previously committed answer so navigating
        // back to this screen restores the user's prior pick instead of
        // showing an empty radio list.
        let seeded = ListState()
        if case .single(let v) = initialAnswer { seeded.selectedValue = v }
        _state = State(initialValue: seeded)
    }

    var selectedValue: String? {
        get { state.selectedValue }
        nonmutating set { state.selectedValue = newValue }
    }

    var searchQuery: String {
        get { state.searchQuery }
        nonmutating set { state.searchQuery = newValue }
    }

    var visibleOptions: [ListOption] {
        guard input.searchable, !state.searchQuery.isEmpty else { return input.options }
        let q = state.searchQuery.lowercased()
        return input.options.filter { $0.label.lowercased().contains(q) }
    }

    var body: some View {
        VStack(spacing: 12) {
            if input.searchable {
                searchField
            }
            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(Array(visibleOptions.enumerated()), id: \.element.value) { idx, opt in
                        let isRevealed = revealed && idx < 24  // safety cap
                        row(opt)
                            .opacity(isRevealed ? 1 : 0)
                            .offset(y: (isRevealed ? 0 : 16)
                                    + OnboardingElastic.offsetY(
                                        index: idx,
                                        total: visibleOptions.count,
                                        overscrollTop: overscrollTop,
                                        overscrollBottom: overscrollBottom))
                            .animation(
                                OnboardingMotion.entrySpring
                                    .delay(OnboardingMotion.stagger(for: idx)),
                                value: revealed
                            )
                    }
                }
                // Inner horizontal padding so the 1.04× selection
                // scale on the tapped row doesn't clip against the
                // ScrollView edges.
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }
            .scrollBounceBehavior(.always)
            .onOnboardingScroll(top: $overscrollTop, bottom: $overscrollBottom)
            OnboardingCTAButton("Continue", isEnabled: state.selectedValue != nil) {
                submit()
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: 50_000_000)
            revealed = true
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(OnboardingPalette.bodyMuted)
            TextField("Search", text: Binding(
                get: { state.searchQuery },
                set: { state.searchQuery = $0 }))
            .font(AppTheme.Font.body(15))
            .foregroundStyle(OnboardingPalette.titleDark)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.6))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white, lineWidth: 1)
                )
        )
    }

    @ViewBuilder
    private func row(_ opt: ListOption) -> some View {
        let isSelected = state.selectedValue == opt.value
        HStack(spacing: 12) {
            iconView(for: opt)
            Text(opt.label)
                .font(AppTheme.Font.body(16, isSelected ? .semibold : .regular))
                .foregroundStyle(OnboardingPalette.titleDark)
            Spacer()
            radio(isSelected: isSelected)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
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
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
        )
        // Selected row gets a subtle pulse to read the tap. Other
        // rows stay at scale 1.0.
        .scaleEffect(isSelected ? pulseScale : 1.0)
        .contentShape(Rectangle())
        .onTapGesture { select(opt.value) }
    }

    @ViewBuilder
    private func iconView(for opt: ListOption) -> some View {
        if let urlString = opt.iconUrl,
           let url = URL(string: urlString),
           !urlString.isEmpty {
            AsyncImage(url: url) { img in
                img.resizable().scaledToFill()
            } placeholder: { Color.clear }
                .frame(width: 28, height: 28)
                .clipShape(Circle())
        } else {
            // Flag emoji fallback. We special-case ISO-style values that
            // can't be inferred from the country code (mother-tongue list
            // uses language codes, some of which map to multiple regions).
            let emoji = flagEmoji(for: opt.value)
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 28, height: 28)
                Text(emoji)
                    .font(.system(size: 22))
            }
            .clipShape(Circle())
        }
    }

    private func radio(isSelected: Bool) -> some View {
        ZStack {
            Circle()
                .stroke(isSelected
                        ? OnboardingPalette.accentBlue
                        : Color(hex: 0xCFD7EA), lineWidth: 1.5)
                .frame(width: 22, height: 22)
            if isSelected {
                Circle()
                    .fill(OnboardingPalette.accentBlue)
                    .frame(width: 12, height: 12)
            }
        }
    }

    /// Map known language codes used in q04/q05 to flag emoji.
    /// Falls back to the first letter of the label in a circle if unknown.
    private func flagEmoji(for value: String) -> String {
        switch value {
        case "ja":    return "🇯🇵"
        case "en":    return "🇬🇧"
        case "pt_pt": return "🇵🇹"
        case "pt_br": return "🇧🇷"
        case "zh":    return "🇨🇳"
        case "tr":    return "🇹🇷"
        case "ar":    return "🇸🇦"
        case "ms":    return "🇲🇾"
        case "hi":    return "🇮🇳"
        case "vi":    return "🇻🇳"
        case "ko":    return "🇰🇷"
        case "es":    return "🇪🇸"
        case "fr":    return "🇫🇷"
        case "de":    return "🇩🇪"
        case "it":    return "🇮🇹"
        case "ru":    return "🇷🇺"
        case "th":    return "🇹🇭"
        case "id":    return "🇮🇩"
        default:      return "🏳️"
        }
    }

    func select(_ value: String) {
        state.selectedValue = value
        // Fire-and-forget pulse: 1.0 → 1.04 → 1.0 with the bouncier
        // selection spring. The radio circle + border colour already
        // animate via .animation(... value: isSelected) above.
        withAnimation(OnboardingMotion.selectionPulse) {
            pulseScale = 1.04
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 140_000_000)
            withAnimation(OnboardingMotion.entrySpring) {
                pulseScale = 1.0
            }
        }
    }

    func submit() {
        guard let v = state.selectedValue else { return }
        onCommit(.single(v))
    }

    @Observable
    final class ListState {
        var selectedValue: String?
        var searchQuery: String = ""
    }
}
