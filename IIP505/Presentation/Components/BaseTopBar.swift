//
//  BaseTopBar.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import SwiftUI

struct BaseTopBar<Leading: View, Trailing: View>: View {
    let title: String
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing

    init(
        title: String,
        @ViewBuilder leading: @escaping () -> Leading = { EmptyView() },
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() },
    ) {
        self.title = title
        self.leading = leading
        self.trailing = trailing
    }

    var body: some View {
        HStack {
            leading()
            Spacer().frame(width: 20)
            Text(title).font(
                AppFont.custom(
                    size: 24,
                    weight: .bold,
                    relativeTo: .largeTitle
                )
            ).foregroundStyle(.black)
            Spacer()
            trailing()
        }
        .frame(height: 50)
    }
}

#Preview("Title only") {
    BaseTopBar(title: "Explore")
        .padding(.top)
}

#Preview("With back button") {
    BaseTopBar(
        title: "Lesson Detail",
        leading: {
            Button {
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppColor.textPrimary)
            }
        }
    )
    .padding(.top)
}

#Preview("With leading and trailing") {
    BaseTopBar(
        title: "Report",
        leading: {
            Button {
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppColor.textPrimary)
            }
        },
        trailing: {
            Button {
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColor.textPrimary)
            }
        }
    )
    .padding(.top)
}
