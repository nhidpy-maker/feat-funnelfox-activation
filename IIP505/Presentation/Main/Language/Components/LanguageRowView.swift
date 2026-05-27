//
//  LanguageRowView.swift
//  IIP505
//
//  Created by MacMini0054 on 26/5/26.
//

import SwiftUI

struct LanguageRowView: View {
    let item: LanguageItem
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Text(item.flagEmoji)
                    .font(.system(size: 17))
                    .frame(width: 26, height: 26)
                    .clipShape(Circle())

                Text(item.name)
                    .font(
                        AppFont.custom(
                            size: 16,
                            weight: .medium,
                            relativeTo: .callout
                        )
                    )
                    .foregroundStyle(Color(hex: "626262"))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(1)

                ZStack {
                    Circle()
                        .strokeBorder(
                            isSelected
                                ? Color(hex: "007AFF") : Color(hex: "7B7B7B"),
                            lineWidth: 2
                        )
                        .frame(width: 22, height: 22)

                    if isSelected {
                        Circle()
                            .fill(Color(hex: "007AFF"))
                            .frame(width: 12, height: 12)
                    }
                }
                .frame(width: 22, height: 22)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.white.opacity(0.4))
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                .white, .white.opacity(0), .white.opacity(0.5),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

//#Preview {
//    ZStack {
//        Color.blue.opacity(0.3).ignoresSafeArea()
//        VStack(spacing: 8) {
//            LanguageRowView(
//                item: LanguageItem(
//                    id: "US",
//                    name: "English",
//                    englishName: "English",
//                    countryCode: "US"
//                ),
//                isSelected: true,
//                onTap: {}
//            )
//            LanguageRowView(
//                item: LanguageItem(
//                    id: "VN",
//                    name: "Vietnamese",
//                    englishName: "Vietnamese",
//                    countryCode: "VN"
//                ),
//                isSelected: false,
//                onTap: {}
//            )
//            LanguageRowView(
//                item: LanguageItem(
//                    id: "JP",
//                    name: "日本語",
//                    englishName: "Japanese",
//                    countryCode: "JP"
//                ),
//                isSelected: false,
//                onTap: {}
//            )
//        }
//        .padding()
//    }
//}
