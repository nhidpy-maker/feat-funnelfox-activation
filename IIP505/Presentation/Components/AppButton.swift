//
//  AppButton.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

import SwiftUI

struct AppButton: View {
    let action: () -> Void
    let title: String
    var backgroundColor: Color = AppColor.Brand.primary
    var foregroundColor: Color = AppColor.background

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.headline)
                .foregroundColor(foregroundColor)
                .padding()
                .background(backgroundColor)
                .cornerRadius(10)
        }
    }
}

#Preview {
    AppButton(action: {}, title: "GetData")
}
