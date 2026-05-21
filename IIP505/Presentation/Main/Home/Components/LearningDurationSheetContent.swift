import SwiftUI

struct LearningDurationSheetContent: View {
    enum Duration: String, CaseIterable, Identifiable {
        case oneMonth = "1 month"
        case threeMonths = "3 months"
        case sixMonths = "6 months"
        case oneYear = "1 year"
        case helpMeDecide = "Help me decide"

        var id: String { rawValue }
        var isRecommended: Bool { self == .sixMonths }
    }

    let onConfirm: (Duration) -> Void

    @State private var selected: Duration

    init(initialSelection: Duration = .oneMonth, onConfirm: @escaping (Duration) -> Void) {
        _selected = State(initialValue: initialSelection)
        self.onConfirm = onConfirm
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Change Learning Duration")
                .font(AppFont.custom(size: 20, weight: .bold, relativeTo: .title3))
                .foregroundStyle(Color(hex: "0A0A0A"))
                .padding(.bottom, 20)

            VStack(spacing: 10) {
                ForEach(Duration.allCases) { duration in
                    DurationRow(
                        duration: duration,
                        isSelected: selected == duration
                    ) {
                        selected = duration
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
            
            MainButton(action: { onConfirm(selected) }) {
                Text("Confirm")
                    .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
    }
}

private struct DurationRow: View {
    let duration: LearningDurationSheetContent.Duration
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                Text(duration.rawValue)
                    .font(AppFont.custom(size: 14, weight: isSelected ? .bold : .medium, relativeTo: .body))
                    .foregroundStyle(isSelected ? Color(hex: "3EA5EF") : Color(hex: "4D4D4D"))

                Spacer()

                if duration.isRecommended {
                    HStack(spacing: 4) {
                        Text("Recommended")
                            .font(AppFont.custom(size: 12, weight: .semibold, relativeTo: .subheadline))
                            .foregroundStyle(Color(hex: "ECB80B"))
                        
                        Image("ic_home_star")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 12, height: 12)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(isSelected ? Color(hex: "3EA5EF").opacity(0.2) : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isSelected ? Color(hex: "3EA5EF") : .white,
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.1), value: isSelected)
    }
}

#Preview {
    ZStack {
        Color(red: 0.93, green: 0.95, blue: 0.97).ignoresSafeArea()
        VStack {
            Spacer()
            LearningDurationSheetContent(initialSelection: .oneMonth) { selected in
                print("Selected: \(selected.rawValue)")
            }
            .background(Color(red: 0.93, green: 0.95, blue: 0.97))
            .presentationCornerRadius(33.5)
        }
    }
}
