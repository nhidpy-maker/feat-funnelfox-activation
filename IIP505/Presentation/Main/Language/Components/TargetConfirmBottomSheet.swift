//
//  TargetConfirmBottomSheet.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

struct TargetConfirmBottomSheet: View {
    var body: some View {
        Text(
            "Your learning path will be rebuilt to match your new goal. Progress and streak stay — but upcoming lessons will change."
        )
        .font(
            AppFont.custom(size: 14, weight: .medium, relativeTo: .subheadline)
        )
        .foregroundStyle(Color(hex: "4A5565"))
        .multilineTextAlignment(.center)
        .padding(.horizontal, 4)
        .padding(.vertical, 8)
    }
}

#Preview {
    Color(hex: "EDF2F8")
        .ignoresSafeArea()
        .baseBottomSheet(
            isPresented: .constant(true),
            title: "Change your Target?",
            showDragHandler: true,
            buttons: BottomSheetFunctionButtons(
                primary: BottomSheetButton(
                    title: "Change target",
                    role: nil,
                    action: {}
                ),
                secondary: BottomSheetButton(
                    title: "Cancel",
                    role: .cancel,
                    action: {}
                )
            )
        ) {
            TargetConfirmBottomSheet()
        }
}
