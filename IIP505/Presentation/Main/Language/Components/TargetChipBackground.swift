//
//  TargetChipBackground.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

/// Shared chip background used by level and duration chips inside the target editor sheet.
struct TargetChipBackground: View {
    let isSelected: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color(hex: "3EA5EF").opacity(0.2) : Color.white.opacity(0.6))

            if isSelected {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color(hex: "3EA5EF"), lineWidth: 1)
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white, .white.opacity(0), .white.opacity(0.5)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            }
        }
    }
}
