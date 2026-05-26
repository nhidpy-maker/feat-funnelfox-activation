//
//  SummaryGlassCard.swift
//  IIP505
//
//  Created by Tran Anh Quan on 18-05-2026.
//

import SwiftUI

struct SummaryGlassCard<Content: View>: View {
    let iconName: String?
    let title: String
    var isInitiallyExpanded: Bool = true
    var showHeader: Bool = true
    @ViewBuilder var content: () -> Content

    @State private var isExpanded: Bool

    init(
        iconName: String? = nil,
        title: String = "",
        isInitiallyExpanded: Bool = true,
        showHeader: Bool = true,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.iconName = iconName
        self.title = title
        self.isInitiallyExpanded = isInitiallyExpanded
        self.showHeader = showHeader
        self.content = content
        _isExpanded = State(initialValue: isInitiallyExpanded)
    }

    private let cornerRadius: CGFloat = 16
    private let containerFill = AppColor.Summary.cardBackground
    private let titleColor    = AppColor.Summary.headerTitle
    private let chevronColor  = AppColor.Summary.chevron

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if showHeader {
                header
            }
            if isExpanded || !showHeader {
                content()
            }
        }
        .padding(16)
        .background {
            ZStack {
                BackdropBlurView(radius: 17.5)
                RoundedRectangle(cornerRadius: cornerRadius).fill(containerFill)
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        }
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(containerBorder, lineWidth: 2)
        }
    }

    private var header: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                isExpanded.toggle()
            }
        } label: {
            HStack(spacing: 8) {
                if let iconName {
                    Image(iconName)
                        .resizable()
                        .renderingMode(.original)
                        .frame(width: 24, height: 24)
                }

                Text(title)
                    .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .callout))
                    .foregroundStyle(titleColor)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.down")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(chevronColor)
                    .rotationEffect(.degrees(isExpanded ? 0 : -90))
                    .frame(width: 24, height: 24)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var containerBorder: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: .white,            location: 0),
                .init(color: .white.opacity(0), location: 0.5),
                .init(color: .white.opacity(0.5), location: 1),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

#Preview("Summary glass card") {
    ZStack {
        LinearGradient(
            colors: [
                AppColor.Summary.backgroundGradientStart,
                AppColor.Summary.backgroundGradientEnd,
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()

        VStack(spacing: 16) {
            SummaryGlassCard(iconName: "ic_target", title: "With icon") {
                Text("Body content")
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            SummaryGlassCard(title: "Without icon") {
                Text("Body content")
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(20)
    }
}
