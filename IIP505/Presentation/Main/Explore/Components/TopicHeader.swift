//
//  TopicHeader.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import SwiftUI

struct TopicHeader: View {
    let categoryName: String
    var categorySubtitle: String? = nil
    let onTabSeeAll: () -> Void

    var body: some View {
        HStack {

            VStack(alignment: .leading, spacing: 4) {
                Text(categoryName)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

               if let categorySubtitle {
                    Text(categorySubtitle)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                }
            }

            Spacer()

            Button { onTabSeeAll() } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 16, height: 16)
                    .padding(8)
            }
            .glassCircle(tint: Color(hex: "#748A9A").opacity(0.5))
        }
    }
}

extension View {
    @ViewBuilder
    func glassCircle(tint: Color) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.tint(tint).interactive(), in: .circle)
        } else {
            self
                .background(Circle().fill(tint))
                .background(Circle().fill(.ultraThinMaterial))
                .overlay(
                    Circle().stroke(
                        LinearGradient(
                            colors: [
                                Color.white,
                                Color.white.opacity(0),
                                Color.white.opacity(0.5)
                            ],
                            startPoint: .topTrailing,
                            endPoint: .bottomLeading
                        ),
                        lineWidth: 1
                    )
                )
        }
    }
}

#Preview {
    TopicHeader(categoryName: "Anime Wibiu", onTabSeeAll: {})
}
