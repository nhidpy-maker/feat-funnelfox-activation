//
//  PersonalTargetCardView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI

struct PersonalTargetCardView: View {
    let target: String
    let targetLessons: Int
    let completedLessons: Int
    let moreInfo: String = "Your weekly target adjusts based on your path and recent progress."

    @State private var showMoreInfo = false

    var body: some View {
        VStack(alignment: .center, spacing: 6) {
            HStack(alignment: .center, spacing: 10) {
                Image("ic_target")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(AppColor.Badge.streakAccent)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Target:")
                        .font(
                            AppFont.custom(
                                size: 16,
                                weight: .bold,
                                relativeTo: .callout
                            )
                        )
                        .foregroundStyle(AppColor.textPrimary)

                    Text(target)
                        .font(
                            AppFont.custom(
                                size: 14,
                                weight: .regular,
                                relativeTo: .subheadline
                            )
                        )
                        .foregroundStyle(AppColor.textSecondary)
                        .lineSpacing(3)
                }
            }

            Divider()
                .frame(height: 1)
                .foregroundStyle(.black.opacity(0.08))
                .padding(.vertical, 8)

            HStack(spacing: 8) {
                Text("This week target")
                    .font(
                        AppFont.custom(
                            size: 12,
                            weight: .medium,
                            relativeTo: .subheadline
                        )
                    )
                    .foregroundStyle(Color(hex: "777676"))
                    .lineLimit(1)
                    .lineSpacing(3)

                Spacer()

                Group {
                    Text("\(completedLessons)/\(targetLessons) lessons")
                        .font(
                            AppFont.custom(
                                size: 14,
                                weight: .semibold,
                                relativeTo: .subheadline
                            )
                        )
                        .foregroundStyle(Color(hex: "454545"))
                        .lineLimit(1)
                        .lineSpacing(3)

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showMoreInfo.toggle()
                        }
                    } label: {
                        Image("ic_home_more_info")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 12, height: 12)
                    }
                }
            }

        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    LinearGradient(
                        stops: [
                            .init(
                                color: .white,
                                location: 0.0
                            ),
                            .init(
                                color: .white.opacity(0.0),
                                location: 0.5
                            ),
                            .init(
                                color: .white,
                                location: 1.0
                            ),
                        ],
                        startPoint: UnitPoint(x: 0.2, y: 0),
                        endPoint: UnitPoint(x: 0.8, y: 1)
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        .overlay(alignment: .bottomTrailing) {
            if showMoreInfo {
                VStack(spacing: 0) {
                    Image("img_textbox_tail")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 8, height: 4)
                        .offset(x: 80)

                    Text(moreInfo)
                        .font(
                            AppFont.custom(
                                size: 12,
                                weight: .regular,
                                relativeTo: .caption
                            )
                        )
                        .foregroundStyle(AppColor.textSecondary)
                        .multilineTextAlignment(.leading)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 200, alignment: .leading)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 3)
                }
                .offset(y: 50)
                .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topTrailing)))
            }
        }
    }
}

struct LiquidGlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat
    var opacity: Double

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.clear, in: .rect(cornerRadius: cornerRadius))
        } else {
            content
                .background(Color.white.opacity(opacity))
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(
                            LinearGradient(
                                stops: [
                                    .init(
                                        color: .white,
                                        location: 0.0
                                    ),
                                    .init(
                                        color: .white.opacity(0.0),
                                        location: 0.5
                                    ),
                                    .init(
                                        color: .white,
                                        location: 1.0
                                    ),
                                ],
                                startPoint: UnitPoint(x: 0.2, y: 0),
                                endPoint: UnitPoint(x: 0.8, y: 1)
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        }
    }
}

extension View {
    func liquidGlassCardModifier(cornerRadius: CGFloat, opacity: Double) -> some View {
        self.modifier(LiquidGlassCardModifier(cornerRadius: cornerRadius, opacity: opacity))
    }
}

#Preview {
    PersonalTargetCardView(
        target:
            "I can join online discussions (Reddit, Discord, etc.) and express opinions clearly",
        targetLessons: 3,
        completedLessons: 2
    )
    .padding(12)
    .background(AppColor.Brand.primary50)
}
