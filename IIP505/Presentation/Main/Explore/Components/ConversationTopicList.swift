//
//  ConversationTopicList.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//

import SwiftUI

struct ConversationTopicList: View {
    let context: ContextConversation
    /// Optional tap handler for individual scenario rows. When `nil`, rows
    /// stay non-interactive (matches the previous mock-data behaviour).
    var onScenarioTap: ((ConversationScenario) -> Void)? = nil

    @State private var expandedTopicIds: Set<String> = []

    var body: some View {
        VStack(spacing: 8) {
            ForEach(context.topics) { topic in
                ConversationTopicRow(
                    topic: topic,
                    color: Color(hex: context.color),
                    isExpanded: expandedTopicIds.contains(topic.id),
                    onTap: {
                        withAnimation(.spring(duration: 0.2)) {
                            if expandedTopicIds.contains(topic.id) {
                                expandedTopicIds.remove(topic.id)
                            } else {
                                expandedTopicIds.insert(topic.id)
                            }
                        }
                    },
                    onScenarioTap: onScenarioTap
                )
            }
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - Topic Row

private struct ConversationTopicRow: View {
    let topic: ConversationTopic
    let color: Color
    let isExpanded: Bool
    let onTap: () -> Void
    let onScenarioTap: ((ConversationScenario) -> Void)?

    var body: some View {
        VStack(spacing: 4) {
            Button(action: onTap) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(topic.title)
                            .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .headline))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        Text("\(topic.scenarios.count) scenarios")
                            .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .body))
                            .foregroundStyle(Color(hex: "F7F7F7"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .animation(.spring(duration: 0.2), value: isExpanded)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    color
                        .shadow(.inner(color: .white, radius: 5, x: -4, y: 4))
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            LinearGradient(
                                colors: [.white, .white.opacity(0), .white],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(spacing: 4) {
                    ForEach(Array(topic.scenarios.enumerated()), id: \.element.id) { index, scenario in
                        HStack(spacing: 0) {
                            LShapeConnector(
                                color: color,
                                isLast: index == topic.scenarios.count - 1
                            )
                            .frame(width: 24)

                            ConversationScenarioRow(
                                scenario: scenario,
                                color: color,
                                index: index,
                                onTap: onScenarioTap.map { handler in
                                    { handler(scenario) }
                                }
                            )
                        }
                    }
                }
                .padding(.leading, 16)
            }
        }
    }
}

// MARK: - Scenario Row

private struct ConversationScenarioRow: View {
    let scenario: ConversationScenario
    let color: Color
    let index: Int
    /// Optional. When provided, the row becomes tappable (no visual change).
    let onTap: (() -> Void)?

    @State private var isVisible = false

    var body: some View {
        Button {
            onTap?()
        } label: {
            HStack {
                Text(scenario.title)
                    .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(color)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Image("ic_explore_chat")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 15, height: 15)
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(Circle().fill(color))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.white.opacity(0.6))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        LinearGradient(
                            colors: [.white, .white.opacity(0), .white.opacity(0.5)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        lineWidth: 1
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isVisible ? 1 : 0)
        .offset(y: isVisible ? 0 : -8)
        .onAppear {
            withAnimation(.spring(duration: 0.4).delay(Double(index) * 0.15)) {
                isVisible = true
            }
        }
        .onDisappear { isVisible = false }
    }
}

// MARK: - L-Shape Connector

private struct LShapeConnector: View {
    let color: Color
    let isLast: Bool

    var body: some View {
        GeometryReader { geo in
            let midY = geo.size.height / 2
            let dash: [CGFloat] = [4, 3]

            Path { path in
                // Vertical segment: top → midY (last item) or full height (middle items)
                path.move(to: CGPoint(x: geo.size.width / 2, y: 0))
                path.addLine(to: CGPoint(x: geo.size.width / 2, y: isLast ? midY : geo.size.height))

                // Horizontal segment: left → right at midY
                path.move(to: CGPoint(x: geo.size.width / 2, y: midY))
                path.addLine(to: CGPoint(x: geo.size.width, y: midY))
            }
            .stroke(
                color.opacity(0.5),
                style: StrokeStyle(lineWidth: 1.5, dash: dash)
            )
        }
    }
}

#Preview {
    ZStack {
        Color(hex: "F2F4F7").ignoresSafeArea()
        ScrollView {
            ConversationTopicList(context: ContextConversation.previewSamples[0])
                .padding(.top, 24)
        }
    }
}
