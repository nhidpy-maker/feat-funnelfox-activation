//
//  TargetCard.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import SwiftUI

struct TargetCardView: View {
    let target: String
    let levelTarget: String
    let duration: Int
    let onTargetModification: () -> Void

    var body: some View {
        VStack(spacing: 15) {
            HStack {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image("ic_target")
                        Text("Target")
                            .font(
                                AppFont.custom(
                                    size: 20,
                                    weight: .semibold,
                                    relativeTo: .caption
                                )
                            )
                            .foregroundStyle(.black)
                    }

                    Text(target)
                        .font(
                            AppFont.custom(
                                size: 15,
                                weight: .regular,
                                relativeTo: .subheadline
                            )
                        )
                        .foregroundStyle(Color(hex: "666666"))
                        .truncationMode(.tail)
                        .lineLimit(2)
                }

                Spacer()

                Button(action: onTargetModification) {
                    Image("ic_edit")
                        .renderingMode(.template)
                        .resizable()
                        .foregroundStyle(Color(hex: "8496A7"))
                }.frame(width: 20, height: 20)
            }

            Divider()
                .overlay(.black.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Target Level")
                        .font(
                            AppFont.custom(
                                size: 14,
                                weight: .medium,
                                relativeTo: .subheadline
                            )
                        )
                        .foregroundStyle(Color(hex: "777676"))

                    Text(levelTarget)
                        .font(
                            AppFont.custom(
                                size: 16,
                                weight: .semibold,
                                relativeTo: .subheadline
                            )
                        )
                        .foregroundStyle(Color(hex: "454545"))
                }.frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 5) {
                    Text("Learning Duration")
                        .font(
                            AppFont.custom(
                                size: 14,
                                weight: .medium,
                                relativeTo: .subheadline
                            )
                        )
                        .foregroundStyle(Color(hex: "777676"))

                    Text("\(duration) months")
                        .font(
                            AppFont.custom(
                                size: 16,
                                weight: .semibold,
                                relativeTo: .subheadline
                            )
                        )
                        .foregroundStyle(Color(hex: "454545"))
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.white.opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(
                    LinearGradient(
                        colors: [
                            .white,
                            .white.opacity(0),
                            .white.opacity(0.5),
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    lineWidth: 2
                )
        )
    }
}

#Preview {
    TargetCardView(
        target: "Pass an English-speaking job interview",
        levelTarget: "B2",
        duration: 6,
        onTargetModification: {}
    )
}
