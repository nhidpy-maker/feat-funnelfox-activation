//
//  InnerShadowConfig.swift
//  IIP505
//
//  Created by MacMini0054 on 14/5/26.
//

import SwiftUI

struct ShadowConfig {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat

    init(color: Color, radius: CGFloat, x: CGFloat, y: CGFloat) {
        self.color = color
        self.radius = radius
        self.x = x
        self.y = y
    }
}

extension Color {
    func setInnerShadow(_ shadows: [ShadowConfig]) -> AnyShapeStyle {
        switch shadows.count {
        case 1:
            AnyShapeStyle(
                self
                    .shadow(
                        .inner(
                            color: shadows[0].color,
                            radius: shadows[0].radius,
                            x: shadows[0].x,
                            y: shadows[0].y
                        )
                    )
            )
        case 2:
            AnyShapeStyle(
                self
                    .shadow(
                        .inner(
                            color: shadows[0].color,
                            radius: shadows[0].radius,
                            x: shadows[0].x,
                            y: shadows[0].y
                        )
                    )
                    .shadow(
                        .inner(
                            color: shadows[1].color,
                            radius: shadows[1].radius,
                            x: shadows[1].x,
                            y: shadows[1].y
                        )
                    )
            )
        case 3:
            AnyShapeStyle(
                self
                    .shadow(
                        .inner(
                            color: shadows[0].color,
                            radius: shadows[0].radius,
                            x: shadows[0].x,
                            y: shadows[0].y
                        )
                    )
                    .shadow(
                        .inner(
                            color: shadows[1].color,
                            radius: shadows[1].radius,
                            x: shadows[1].x,
                            y: shadows[1].y
                        )
                    )
                    .shadow(
                        .inner(
                            color: shadows[2].color,
                            radius: shadows[2].radius,
                            x: shadows[2].x,
                            y: shadows[2].y
                        )
                    )
            )
        case 4:
            AnyShapeStyle(
                self
                    .shadow(
                        .inner(
                            color: shadows[0].color,
                            radius: shadows[0].radius,
                            x: shadows[0].x,
                            y: shadows[0].y
                        )
                    )
                    .shadow(
                        .inner(
                            color: shadows[1].color,
                            radius: shadows[1].radius,
                            x: shadows[1].x,
                            y: shadows[1].y
                        )
                    )
                    .shadow(
                        .inner(
                            color: shadows[2].color,
                            radius: shadows[2].radius,
                            x: shadows[2].x,
                            y: shadows[2].y
                        )
                    )
                    .shadow(
                        .inner(
                            color: shadows[3].color,
                            radius: shadows[3].radius,
                            x: shadows[3].x,
                            y: shadows[3].y
                        )
                    )
            )
        default:
            AnyShapeStyle(self)
        }
    }
}
