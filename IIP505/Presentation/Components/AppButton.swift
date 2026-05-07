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
    var backgroundColor: Color = .blue
    var foregroundColor: Color = .white
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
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
