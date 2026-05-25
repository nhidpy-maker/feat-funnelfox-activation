//
//  BlurBackground.swift
//  IIP505
//
//  Created by MacMini0054 on 13/5/26.
//

import SwiftUI

extension View {
    func edgeBlurBackground(
        darkness: CGFloat = 0.3
    ) -> some View {
        self.overlay(
            ZStack {
                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [
                            .black.opacity(darkness),
                            .clear,
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    
                    LinearGradient(
                        colors: [
                            .black.opacity(darkness),
                            .clear,
                        ],
                        startPoint: .bottom,
                        endPoint: .top
                    )
                }
            }
            .ignoresSafeArea()
        )
    }
}

#Preview {
    Color.white.frame(
        maxWidth: .infinity,
        maxHeight: .infinity
    )
    .ignoresSafeArea()
    .edgeBlurBackground(darkness: 0.5)
}
