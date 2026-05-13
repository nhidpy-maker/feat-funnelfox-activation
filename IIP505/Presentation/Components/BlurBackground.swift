//
//  BlurBackground.swift
//  IIP505
//
//  Created by MacMini0054 on 13/5/26.
//

import SwiftUI

//struct EdgeBlurBackground<Content: View>: View {
//    let blurRadius: CGFloat
//    let darkOpacity: CGFloat
//    let edgeFraction: CGFloat
//    @ViewBuilder var content: () -> Content
//
//    init(
//        blurRadius: CGFloat = 30,
//        darkOpacity: CGFloat = 0.55,
//        edgeFraction: CGFloat = 0.35,
//        @ViewBuilder content: @escaping () -> Content
//    ) {
//        self.blurRadius = blurRadius
//        self.darkOpacity = darkOpacity
//        self.edgeFraction = edgeFraction
//        self.content = content
//    }
//
//    var body: some View {
//        let clearStart = edgeFraction
//        let clearEnd = 1 - edgeFraction
//
//        ZStack {
//            content()
//
//            content()
//                .blur(radius: blurRadius)
//                .mask(
//                    LinearGradient(
//                        stops: [
//                            .init(color: .black, location: 0),
//                            .init(color: .clear, location: clearStart),
//                            .init(color: .clear, location: clearEnd),
//                            .init(color: .black, location: 1),
//                        ],
//                        startPoint: .top,
//                        endPoint: .bottom
//                    )
//                )
//                .allowsHitTesting(false)
//
//            LinearGradient(
//                stops: [
//                    .init(color: .black.opacity(darkOpacity), location: 0),
//                    .init(color: .clear, location: clearStart),
//                    .init(color: .clear, location: clearEnd),
//                    .init(color: .black.opacity(darkOpacity), location: 1),
//                ],
//                startPoint: .top,
//                endPoint: .bottom
//            )
//            .allowsHitTesting(false)
//        }
//    }
//}
//
//#Preview {
//    EdgeBlurBackground(blurRadius: <#T##CGFloat#>, darkOpacity: <#T##CGFloat#>, edgeFraction: <#T##CGFloat#>, content: <#T##() -> Content#>)
//}
