//
//  LanguageSearchBar.swift
//  IIP505
//
//  Created by MacMini0054 on 26/5/26.
//

import SwiftUI

struct LanguageSearchBar: View {
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Color(hex: "A7A7A7"))
                .frame(width: 24, height: 24)

            TextField(
                "",
                text: $text,
                prompt: Text("Search")
                    .foregroundColor(Color(hex: "A7A7A7"))
                    .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .subheadline))
            )
            .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .subheadline))
            .foregroundStyle(Color(hex: "4F4F4F"))
            .focused(isFocused)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color(hex: "A7A7A7"))
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.white.opacity(0.4))
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white, .white.opacity(0), .white.opacity(0.5)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }
}

#Preview {
    // FocusState must live inside a View, so wrap in a helper for the preview.
    struct PreviewWrapper: View {
        @State private var text = ""
        @FocusState private var focused: Bool
        var body: some View {
            ZStack {
                Color.blue.opacity(0.3).ignoresSafeArea()
                LanguageSearchBar(text: $text, isFocused: $focused)
                    .padding()
            }
        }
    }
    return PreviewWrapper()
}
