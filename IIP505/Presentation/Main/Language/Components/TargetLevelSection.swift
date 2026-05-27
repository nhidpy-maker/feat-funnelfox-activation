//
//  TargetLevelSection.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

/// 2×3 level chip grid for the target editor sheet.
struct TargetLevelSection: View {
    @Binding var selectedLevel: CEFRLevel?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Target level")
                .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .callout))
                .foregroundStyle(Color(hex: "454545"))

            VStack(spacing: 8) {
                HStack(spacing: 8) { chip(.a1); chip(.a2) }
                HStack(spacing: 8) { chip(.b1); chip(.b2) }
                HStack(spacing: 8) { chip(.c1); chip(.c2) }
            }
        }
    }

    private func chip(_ level: CEFRLevel) -> some View {
        let isSelected = selectedLevel == level
        return Button { selectedLevel = level } label: {
            HStack(spacing: 8) {
                Image(level.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(level.rawValue)
                        .font(AppFont.custom(
                            size: 14,
                            weight: isSelected ? .bold : .semibold,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(isSelected ? Color(hex: "3EA5EF") : Color(hex: "252525"))

                    Text(level.subtitle)
                        .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption))
                        .foregroundStyle(Color(hex: "777777"))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(TargetChipBackground(isSelected: isSelected))
        }
        .buttonStyle(.plain)
    }
}
