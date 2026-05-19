//
//  VocabHighlightedText.swift
//  IIP505
//
//  Created by MacMini0054 on 19/5/26.
//

import SwiftUI

// Hiển thị 1 câu, highlight các vocab match bằng màu #84CBFF và bọc trong dấu ""
struct VocabHighlightedText: View {
    let text: String
    let vocabs: [String]

    private static let highlightColor = Color(hex: "84CBFF")

    var body: some View {
        Text(attributedString)
            .font(.system(size: 18, weight: .regular))
    }

    private var attributedString: AttributedString {
        let ranges = matchedRanges()
        guard !ranges.isEmpty else { return AttributedString(text) }

        var result = AttributedString()
        var cursor = text.startIndex
        for range in ranges {
            if cursor < range.lowerBound {
                result += AttributedString(
                    String(text[cursor..<range.lowerBound])
                )
            }
            var match = AttributedString("\"\(text[range])\"")
            match.foregroundColor = Self.highlightColor
            result += match
            cursor = range.upperBound
        }
        if cursor < text.endIndex {
            result += AttributedString(String(text[cursor..<text.endIndex]))
        }
        return result
    }

    private func matchedRanges() -> [Range<String.Index>] {
        var found: [Range<String.Index>] = []
        for vocab in vocabs where !vocab.isEmpty {
            var start = text.startIndex
            while start < text.endIndex,
                let r = text.range(
                    of: vocab,
                    options: [.caseInsensitive],
                    range: start..<text.endIndex
                )
            {
                found.append(r)
                start = r.upperBound
            }
        }

        found.sort { $0.lowerBound < $1.lowerBound }
        var deduped: [Range<String.Index>] = []
        for r in found {
            if let last = deduped.last, r.lowerBound < last.upperBound {
                continue
            }
            deduped.append(r)
        }
        return deduped
    }
}

#Preview("Single match") {
    VocabHighlightedText(
        text: "Hello Jamie, nice to meet you.",
        vocabs: ["Jamie"]
    )
    .padding()
    .preferredColorScheme(.dark)
}

#Preview("Multiple vocabs") {
    VocabHighlightedText(
        text:
            "Oh hey — you must be the new dev! I'm Jamie, and I'm really excited to have you on board.",
        vocabs: ["dev", "Jamie", "excited"]
    )
    .padding()
}

#Preview("Case-insensitive + repeated") {
    VocabHighlightedText(
        text:
            "Welcome to the team. The team will support you, and the team is great.",
        vocabs: ["team"]
    )
    .padding()
}

#Preview("No match") {
    VocabHighlightedText(
        text: "This sentence has no highlighted words.",
        vocabs: ["xyz", "nothing"]
    )
    .padding()
}

#Preview("Empty vocab list") {
    VocabHighlightedText(
        text: "Plain text with no vocab provided.",
        vocabs: []
    )
    .padding()
}
