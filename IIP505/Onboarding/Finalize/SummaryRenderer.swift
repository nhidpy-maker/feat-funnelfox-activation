// EnglishTutor/Onboarding/Renderers/SummaryRenderer.swift
import SwiftUI
import FactoryKit

/// Recap screen — Figma "Summarized" node 1600:10433. A vertical stack of
/// labelled cards summarising the user's answers, ending in the brand
/// Continue pill. The first row (typically the name) is rendered as a
/// highlighted blue card; half_left / half_right pairs (current level +
/// target level) render side-by-side.
struct SummaryRenderer: View {
    let spec: SummarySpec
    let profile: OnboardingUserProfile
    let onAdvance: () -> Void

    @Injected(\.networkMonitor) private var networkMonitor

    /// Stagger entry — title pops in first, then each row fades up
    /// in cascade. Same recipe as ReportView.section().
    @State private var revealed: Bool = false

    enum RowGroup { case single(SummaryRow); case pair(SummaryRow, SummaryRow) }

    /// Pair adjacent `.halfLeft` + `.halfRight` rows into one `pair`; everything
    /// else becomes a `single`. An orphan `.halfLeft` becomes a `single`.
    static func group(rows: [SummaryRow]) -> [RowGroup] {
        var out: [RowGroup] = []
        var i = 0
        while i < rows.count {
            let row = rows[i]
            if row.style == .halfLeft, i + 1 < rows.count, rows[i + 1].style == .halfRight {
                out.append(.pair(row, rows[i + 1]))
                i += 2
            } else {
                out.append(.single(row))
                i += 1
            }
        }
        return out
    }

    var body: some View {
        ZStack {
            OnboardingBackground().ignoresSafeArea()
            VStack(spacing: 16) {
                Text(spec.title)
                    .font(AppTheme.Font.display(24, .bold))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)
                    .padding(.top, 24)
                    .padding(.horizontal, 24)
                    .opacity(revealed ? 1 : 0)
                    .offset(y: revealed ? 0 : 18)
                    .animation(OnboardingMotion.entrySpring, value: revealed)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        ForEach(Array(Self.group(rows: spec.rows).enumerated()), id: \.offset) { idx, group in
                            // Each row springs in 40ms after the
                            // previous one — same stagger as the
                            // Home learning path / Report sections.
                            // Title above counts as index 0, so rows
                            // start at index 1.
                            Group {
                                switch group {
                                case .single(let row):
                                    singleRow(row)
                                case .pair(let l, let r):
                                    HStack(spacing: 10) {
                                        singleRow(l)
                                        singleRow(r)
                                    }
                                }
                            }
                            .opacity(revealed ? 1 : 0)
                            .offset(y: revealed ? 0 : 18)
                            .animation(
                                OnboardingMotion.entrySpring
                                    .delay(OnboardingMotion.stagger(for: idx + 1)),
                                value: revealed
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                }
                VStack(spacing: 8) {
                    if !networkMonitor.isConnected {
                        Text("Connect to the internet to continue")
                            .font(AppTheme.Font.body(13, .medium))
                            .foregroundStyle(OnboardingPalette.bodyMuted)
                            .transition(.opacity)
                    }
                    OnboardingCTAButton(spec.ctaText, isEnabled: networkMonitor.isConnected) {
                        onAdvance()
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: networkMonitor.isConnected)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: 50_000_000)
            revealed = true
        }
    }

    /// Test hook — drives the `onAdvance` callback without needing to host
    /// the view in a simulator.
    func advance() { onAdvance() }

    @ViewBuilder
    private func singleRow(_ row: SummaryRow) -> some View {
        let raw = profile.displayString(for: row.fieldKey)
        let value = humanize(raw, fieldKey: row.fieldKey)
        let isHighlight = row.style == .highlight
        VStack(alignment: .leading, spacing: 6) {
            Text(row.label)
                .font(AppTheme.Font.body(13, .medium))
                .foregroundStyle(OnboardingPalette.bodyMuted)
            HStack(spacing: 8) {
                if let flag = flagEmoji(for: row.fieldKey, raw: raw) {
                    Text(flag)
                        .font(.system(size: 16))
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Color.white))
                        .overlay(Circle().stroke(Color.white, lineWidth: 1))
                }
                Text(value.isEmpty ? "—" : value)
                    .font(AppTheme.Font.body(16, .bold))
                    .foregroundStyle(OnboardingPalette.titleDark)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isHighlight
                      ? LinearGradient(
                        stops: [
                            .init(
                                color: Color(hex: "9DD0F5"),
                                location: 0.25
                            ),
                            .init(
                                color: Color(hex: "EAF3F9"),
                                location: 0.69
                            ),
                            .init(
                                color: Color(hex: "8ED0FF"),
                                location: 1.0
                            ),
                        ],
                        startPoint: UnitPoint(x: 0.2, y: 0),
                        endPoint: UnitPoint(x: 0.8, y: 1)
                    )
                    : LinearGradient(
                        colors: [.white.opacity(0.4)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(isHighlight
                                      ? LinearGradient(
                                        stops: [
                                            .init(
                                                color: Color(hex: "3EA5EF"),
                                                location: 0
                                            ),
                                            .init(
                                                color: Color(hex: "3EA5EF"),
                                                location: 0.5
                                            ),
                                            .init(
                                                color: Color(hex: "3EA5EF"),
                                                location: 1.0
                                            ),
                                        ],
                                        startPoint: UnitPoint(x: 0.2, y: 0),
                                        endPoint: UnitPoint(x: 0.8, y: 1)
                                    )
                                      : LinearGradient(
                                        colors: [.white],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                lineWidth: 1)
                )
        )
    }

    /// Best-effort "make the answer values readable" pass — turns
    /// raw option `value` (snake_case) into the original Figma labels
    /// before they hit the summary card. Falls back to a Title Case
    /// transformation when we don't have a hard-coded mapping.
    private func humanize(_ raw: String, fieldKey: String) -> String {
        guard !raw.isEmpty else { return raw }
        switch fieldKey {
        case "mother_tongue", "learning_language":
            return languageLabel(for: raw)
        case "current_level", "target_level", "cert_result":
            return raw.uppercased()
        case "gender":
            switch raw {
            case "male":   return "Male"
            case "female": return "Female"
            case "other":  return "Prefer not to say"
            default:       return raw.capitalized
            }
        case "age_range":
            switch raw {
            case "under_18": return "Under 18"
            case "18_24":    return "18-24"
            case "25_34":    return "25-34"
            case "35_44":    return "35-44"
            case "45_plus":  return "45+"
            default:         return raw
            }
        case "goal_timeline":
            switch raw {
            case "1_month":  return "1 month"
            case "3_months": return "3 months"
            case "6_months": return "6 months"
            case "1_year":   return "1 year"
            case "help":     return "Help me decide"
            default:         return raw
            }
        case "practice_time":
            switch raw {
            case "flexible": return "I am flexible"
            default:         return raw.capitalized
            }
        default:
            // Multi-value (comma-joined) or arbitrary text — just pretty
            // up snake_case → spaces and capitalize.
            return raw
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "_", with: " ").capitalized }
                .joined(separator: ", ")
        }
    }

    private func flagEmoji(for fieldKey: String, raw: String) -> String? {
        guard fieldKey == "mother_tongue" || fieldKey == "learning_language",
              !raw.isEmpty else { return nil }
        switch raw {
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
        default:      return nil
        }
    }

    private func languageLabel(for code: String) -> String {
        switch code {
        case "ja":    return "Japanese"
        case "en":    return "English"
        case "pt_pt": return "Portuguese (Portugal)"
        case "pt_br": return "Portuguese (Brazil)"
        case "zh":    return "Chinese"
        case "tr":    return "Turkish"
        case "ar":    return "Arabic"
        case "ms":    return "Malay"
        case "hi":    return "Hindi"
        case "vi":    return "Vietnamese"
        case "ko":    return "Korean"
        case "es":    return "Spanish"
        case "fr":    return "French"
        case "de":    return "German"
        case "it":    return "Italian"
        case "ru":    return "Russian"
        case "th":    return "Thai"
        case "id":    return "Indonesian"
        default:      return code
        }
    }
}
