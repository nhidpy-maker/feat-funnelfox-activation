//
//  BottomSheetModifier.swift
//  IIP505
//
//  Created by Dux Nham on 14/5/26.
//
import SwiftUI

extension View {
   @ViewBuilder
    func ios26BottomSheet(fraction: CGFloat) -> some View {
        if #available(iOS 26.0, *) {
            self
                .presentationDetents([.fraction(fraction)])
        } else {
            self
                .presentationDetents([.fraction(fraction - 0.02)])
                .presentationCornerRadius(33.5)
        }
    }
}
