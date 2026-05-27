import SwiftUI

/// Frosted-glass dropdown popover for picking a `ChartPeriod`.
/// Matches the report chart filter design (147pt wide, gradient border, soft shadow).
struct ChartPeriodDropdown: View {
    let selected: ChartPeriod
    let onSelect: (ChartPeriod) -> Void

    private let highlightColor = Color(hex: "#1b96ed")
    private let textColor      = Color(hex: "#202020")
    private let shadowColor    = Color(hex: "#c9ddeb")

    private let rowFont = AppFont.custom(
        size: 13,
        weight: .medium,
        relativeTo: .footnote
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(ChartPeriod.allCases.enumerated()), id: \.element.id) { idx, period in
                Button {
                    onSelect(period)
                } label: {
                    HStack(spacing: 8) {
                        Text(period.rawValue)
                            .font(rowFont)
                            .foregroundStyle(period == selected ? highlightColor : textColor)
                            .kerning(-0.2)
                        Spacer(minLength: 8)
                        if period == selected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(highlightColor)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if idx < ChartPeriod.allCases.count - 1 {
                    Divider().opacity(0.25)
                }
            }
        }
        .frame(width: 147)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(0.75))
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .white,              location: 0.0),
                            .init(color: .white.opacity(0.0), location: 0.5),
                            .init(color: .white.opacity(0.5), location: 1.0),
                        ],
                        startPoint: .topTrailing,
                        endPoint: .bottomLeading
                    ),
                    lineWidth: 2
                )
        )
        .shadow(color: shadowColor.opacity(0.6), radius: 14, x: 0, y: 4)
    }
}

#Preview {
    ZStack {
        Color(hex: "#f5f5f7").ignoresSafeArea()
        ChartPeriodDropdown(selected: .month, onSelect: { _ in })
    }
}
