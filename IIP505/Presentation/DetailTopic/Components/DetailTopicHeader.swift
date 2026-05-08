//
//  Untitled.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import SwiftUI

struct HeaderDetailTopic: View {
    let topicName: String
    let onBack: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onBack) {
                Image(systemName: "arrow.left")
                    .resizable()
                    .frame(width: 20, height: 20)
                    .foregroundStyle(.primary)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Text(topicName)
                .font(.title2)

            Spacer()
        }
    }
}

#Preview{
    HeaderDetailTopic(topicName: "Animu", onBack: {})
}



