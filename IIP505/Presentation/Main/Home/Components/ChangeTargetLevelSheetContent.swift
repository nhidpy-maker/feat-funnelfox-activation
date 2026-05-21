import SwiftUI

struct ChangeTargetLevelSheetContent: View {
    let onConfirm: (CEFRLevel) -> Void

    @State private var selected: CEFRLevel

    init(initialSelection: CEFRLevel = .b2, onConfirm: @escaping (CEFRLevel) -> Void) {
        _selected = State(initialValue: initialSelection)
        self.onConfirm = onConfirm
    }

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color(red: 0.84, green: 0.84, blue: 0.84))
                .frame(width: 36, height: 4)
                .padding(.top, 10)
                .padding(.bottom, 20)

            Text("Change Target Level")
                .font(AppFont.custom(size: 18, weight: .bold, relativeTo: .title3))
                .foregroundStyle(AppColor.textPrimary)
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

            Spacer(minLength: 20)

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
                Text(level.icon)
                    .font(.system(size: 28))
                    .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(level.rawValue)
                        .font(AppFont.custom(size: 15, weight: isSelected ? .semibold : .medium, relativeTo: .body))
                        .foregroundStyle(isSelected ? AppColor.Brand.primary : AppColor.textPrimary)

                    Text(level.subtitle)
                        .font(AppFont.custom(size: 13, weight: .regular, relativeTo: .subheadline))
                        .foregroundStyle(AppColor.textSecondary)
                }

                Spacer()

                if level.isRecommended {
                    HStack(spacing: 4) {
                        Text("Recommended")
                            .font(AppFont.custom(size: 13, weight: .medium, relativeTo: .subheadline))
                            .foregroundStyle(AppColor.Badge.proAccent)
                        Text("⭐️")
                            .font(.system(size: 13))
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(isSelected ? AppColor.Brand.primary50 : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isSelected ? AppColor.Brand.primary : Color.black.opacity(0.07),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }
}

#Preview {
    ZStack {
        Color(red: 0.93, green: 0.95, blue: 0.97).ignoresSafeArea()
        VStack {
            Spacer()
            ChangeTargetLevelSheetContent(initialSelection: .b2) { selected in
                print("Selected: \(selected.rawValue)")
            }
            .background(Color(red: 0.93, green: 0.95, blue: 0.97))
            .presentationCornerRadius(33.5)
        }
    }
}
