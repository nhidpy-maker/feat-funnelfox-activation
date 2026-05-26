//
//  TargetTextAreaSection.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

/// Text editor with placeholder and character counter for the target editor sheet.
struct TargetTextAreaSection: View {
    @Binding var text: String
    let maxCharCount: Int

    var body: some View {
        VStack(alignment: .trailing, spacing: 6) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white)
                    .frame(height: 106)

                // Placeholder
                if text.isEmpty {
                    Text("What do you want to achieve in English?")
                        .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .subheadline))
                        .foregroundStyle(Color(hex: "A7A7A7"))
                        .padding(12)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $text)
                    .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .subheadline))
                    .foregroundStyle(Color(hex: "4A5565"))
                    .scrollContentBackground(.hidden)
                    .background(.clear)
                    .padding(8)
                    .frame(height: 106)
                    .onChange(of: text) { _, newValue in
                        if newValue.count > maxCharCount {
                            text = String(newValue.prefix(maxCharCount))
                        }
                    }
            }

            // Show counter when approaching / at limit
            if text.count > maxCharCount - 50 {
                Text("\(text.count)/\(maxCharCount)")
                    .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption))
                    .foregroundStyle(
                        text.count >= maxCharCount
                            ? Color(hex: "FF5555")
                            : Color(hex: "A7A7A7")
                    )
            }
        }
    }
}
