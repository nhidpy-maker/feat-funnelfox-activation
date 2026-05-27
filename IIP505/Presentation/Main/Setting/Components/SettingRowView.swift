//
//  SettingRowView.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

struct SettingRowView: View {
    let title: String
    var value: String? = nil
    var flagImage: String? = nil
    var showDivider: Bool = true
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                HStack {
                    Text(title)
                        .font(
                            AppFont.custom(
                                size: 14,
                                weight: .medium,
                                relativeTo: .subheadline
                            )
                        )
                        .foregroundStyle(Color(hex: "4F4F4F"))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 8) {
                        if let flag = flagImage {
                            Image(flag)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 20, height: 20)
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                        }

                        if let value {
                            Text(value)
                                .font(
                                    AppFont.custom(
                                        size: 14,
                                        weight: .medium,
                                        relativeTo: .subheadline
                                    )
                                )
                                .foregroundStyle(Color(hex: "666666"))
                        }

                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color(hex: "031030"))
                    }
                }
                .padding(.bottom, 20)

                if showDivider {
                    Divider()
                        .background(Color(hex: "D5DBE0"))
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }
}

#Preview {
    SettingRowView(title: "Target Language", value: "English", onTap: {})
}
