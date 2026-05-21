import SwiftUI

struct TargetLevelSheetContent: View {
    let onConfirm: (CEFRLevel) -> Void

    @State private var selected: CEFRLevel

    init(initialSelection: CEFRLevel = .b2, onConfirm: @escaping (CEFRLevel) -> Void) {
        _selected = State(initialValue: initialSelection)
        self.onConfirm = onConfirm
    }

    var body: some View {
        VStack(spacing: 0) {

            Text("Change Target Level")
                .font(AppFont.custom(size: 20, weight: .bold, relativeTo: .title3))
                .foregroundStyle(Color(hex: "0A0A0A"))
                .padding(.bottom, 20)

            VStack(spacing: 10) {
                ForEach(CEFRLevel.allCases, id: \.self) { level in
                    LevelRow(
                        level: level,
                        isSelected: selected == level
                    ) {
                        selected = level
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

private struct LevelRow: View {
    let level: CEFRLevel
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(level.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(level.rawValue)
                        .font(AppFont.custom(size: 14, weight: isSelected ? .bold : .medium, relativeTo: .body))
                        .foregroundStyle(isSelected ? Color(hex: "3EA5EF") : Color(hex: "4D4D4D"))

                    Text(level.subtitle)
                        .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .subheadline))
                        .foregroundStyle(Color(hex: "777777"))
                }

                Spacer()

                if level.isRecommended {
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
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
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
            TargetLevelSheetContent(initialSelection: .b2) { selected in
                print("Selected: \(selected.rawValue)")
            }
            .background(Color(red: 0.93, green: 0.95, blue: 0.97))
            .presentationCornerRadius(33.5)
        }
    }
}
