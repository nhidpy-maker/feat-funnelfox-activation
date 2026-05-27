//
//  TargetDurationSection.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

// MARK: - TargetDurationOption

enum TargetDurationOption: CaseIterable, Identifiable {
    case one, three, six, twelve, helpMeDecide

    var id: Self { self }

    var months: Int {
        switch self {
        case .one:          1
        case .three:        3
        case .six:          6
        case .twelve:       12
        case .helpMeDecide: 0
        }
    }

    var displayName: String {
        switch self {
        case .one:          "1 month"
        case .three:        "3 months"
        case .six:          "6 months"
        case .twelve:       "1 year"
        case .helpMeDecide: "Help me decide"
        }
    }

    static func matching(months: Int) -> Self {
        allCases.first { $0.months == months } ?? .helpMeDecide
    }
}

// MARK: - TargetDurationSection

/// Duration chip grid (2+2+1 layout) for the target editor sheet.
struct TargetDurationSection: View {
    @Binding var selectedDuration: TargetDurationOption?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Learning Duration")
                .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .callout))
                .foregroundStyle(Color(hex: "454545"))

            VStack(spacing: 8) {
                HStack(spacing: 8) { chip(.one); chip(.three) }
                HStack(spacing: 8) { chip(.six); chip(.twelve) }
                chip(.helpMeDecide) // full width — single item in last row
            }
        }
    }

    private func chip(_ option: TargetDurationOption) -> some View {
        let isSelected = selectedDuration == option
        return Button { selectedDuration = option } label: {
            Text(option.displayName)
                .font(AppFont.custom(
                    size: 14,
                    weight: isSelected ? .bold : .medium,
                    relativeTo: .subheadline
                ))
                .foregroundStyle(isSelected ? Color(hex: "3EA5EF") : Color(hex: "4D4D4D"))
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(TargetChipBackground(isSelected: isSelected))
        }
        .buttonStyle(.plain)
    }
}
