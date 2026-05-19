//
//  ContextConversationCarousel.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//

import SwiftUI

struct ContextConversationCarousel: View {
    let contexts: [ContextConversation]
    var onSelect: (ContextConversation) -> Void = { _ in }
    var onSelectionChange: (ContextConversation) -> Void = { _ in }

    @State private var selectedId: String?

    private var selectedContext: ContextConversation? {
        contexts.first(where: { $0.id == selectedId }) ?? contexts.first
    }

    private var selectedIndex: Int {
        contexts.firstIndex(where: { $0.id == selectedId }) ?? 0
    }

    var body: some View {
        VStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(contexts) { context in
                        ContextConversationCard(context: context, isSelected: context.id == selectedId)
                            .scrollTransition(axis: .horizontal) { content, phase in
                                content
                                    .scaleEffect(phase.isIdentity ? 1.0 : 0.8)
                                    .opacity(phase.isIdentity ? 1.0 : 0.8)
                            }
                            .onTapGesture { onSelect(context) }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, (UIScreen.main.bounds.width - 180) / 2)
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $selectedId, anchor: .center)
            .frame(width: .infinity, height: 220)

            if let selected = selectedContext {
                PageIndicator(count: contexts.count, selectedIndex: selectedIndex, selectedColor: selected.color)
            }
        }
        .onAppear {
            if selectedId == nil { selectedId = contexts.first?.id }
        }
        .onChange(of: selectedId) {
            if let context = selectedContext { onSelectionChange(context) }
        }
    }
}

// MARK: - Page Indicator

private struct PageIndicator: View {
    let count: Int
    let selectedIndex: Int
    let selectedColor: String

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == selectedIndex ? LinearGradient(colors: [Color(hex: selectedColor), Color(hex: selectedColor).opacity(0.3)], startPoint: .leading, endPoint: .trailing) : LinearGradient(colors: [Color(hex: "B7C8D4")], startPoint: .leading, endPoint: .trailing))
                    .frame(width: index == selectedIndex ? 16 : 6, height: 6)
                    .animation(.spring(duration: 0.3), value: selectedIndex)
            }
        }
    }
}

#Preview {
    ZStack {
        Color(hex: "4ECDC4").ignoresSafeArea()
        ContextConversationCarousel(contexts: ContextConversation.previewSamples)
    }
}
