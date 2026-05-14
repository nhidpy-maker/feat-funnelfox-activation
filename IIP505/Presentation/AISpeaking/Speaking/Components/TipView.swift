//
//  TipView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

// Khung gợi ý
struct TipView: View {
    @Binding var tipContent: String

    init(tipContent: Binding<String>) {
        self._tipContent = tipContent
    }

    private var content: String { tipContent }

    var body: some View {
        LiquidGlassContainer(primaryColor: Color(hex: "D9D9D9")) {
            HStack {
                Image("ic_hint")
                Text(content)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .truncationMode(.middle)
            }
            .padding(.horizontal, 20)
        }
    }
}

#Preview {
    TipView(
        tipContent: .constant(
            "Try: Nice to meet you too, Jamie. I'm…Try: Nice to meet you too, Jamie. I'm…Try: Nice to meet you too, Jamie. I'm…Try: Nice to meet you too, Jamie. I'm…"
        )
    )
}
