//
//  TargetModifyBottomSheet.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

struct TargetModifyBottomSheet: View {
    private let initialTarget: String
    private let initialLevel: String
    private let initialDuration: Int
    let onConfirm: @MainActor (String, String, Int) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var targetText: String
    @State private var selectedLevel: CEFRLevel?
    @State private var selectedDuration: TargetDurationOption?
    @State private var showConfirm = false

    private let maxCharCount = 300

    init(
        target: String,
        targetLevel: String,
        learningDuration: Int,
        onConfirm: @escaping @MainActor (String, String, Int) -> Void
    ) {
        self.initialTarget = target
        self.initialLevel = targetLevel
        self.initialDuration = learningDuration
        self.onConfirm = onConfirm
        _targetText = State(initialValue: target)
        _selectedLevel = State(initialValue: CEFRLevel(rawValue: targetLevel))
        _selectedDuration = State(
            initialValue: TargetDurationOption.matching(
                months: learningDuration
            )
        )
    }

    /// AC2: disabled when text empty, level/duration unselected, or nothing changed.
    private var isConfirmEnabled: Bool {
        let trimmed = targetText.trimmingCharacters(in: .whitespaces)
        let trimmedInitial = initialTarget.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty,
            let level = selectedLevel,
            let duration = selectedDuration
        else { return false }
        return trimmed != trimmedInitial
            || level.rawValue != initialLevel
            || duration.months != initialDuration
    }

    var body: some View {
        VStack(spacing: 20) {
            TargetTextAreaSection(text: $targetText, maxCharCount: maxCharCount)
            TargetLevelSection(selectedLevel: $selectedLevel)
            TargetDurationSection(selectedDuration: $selectedDuration)
            TargetConfirmButton(isEnabled: isConfirmEnabled) {
                showConfirm = true
            }
        }
        .padding(.bottom, 4)
        .simultaneousGesture(
            TapGesture().onEnded {
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil, from: nil, for: nil
                )
            }
        )
        // AC3: confirmation sheet (sheet-on-sheet)
        .baseBottomSheet(
            isPresented: $showConfirm,
            title: "Change your Target?",
            showDragHandler: true,
            buttons: BottomSheetFunctionButtons(
                primary: BottomSheetButton(
                    title: "Change target",
                    role: nil,
                    action: {
                        guard let level = selectedLevel,
                            let duration = selectedDuration
                        else { return }
                        let trimmed = targetText.trimmingCharacters(
                            in: .whitespaces
                        )
                        showConfirm = false
                        onConfirm(trimmed, level.rawValue, duration.months)
                        dismiss()
                    }
                ),
                secondary: BottomSheetButton(
                    title: "Cancel",
                    role: .cancel,
                    action: {
                        showConfirm = false
                    }
                )
            )
        ) {
            TargetConfirmBottomSheet()
        }
    }
}

#Preview("Pre-filled B2 / 6 months") {
    Color.gray.opacity(0.3)
        .ignoresSafeArea()
        .baseBottomSheet(
            isPresented: .constant(true),
            title: "Your Target",
            showDragHandler: true
        ) {
            TargetModifyBottomSheet(
                target:
                    "I can join online discussions (Reddit, Discord, etc.) and express opinions clearly",
                targetLevel: "B2",
                learningDuration: 6,
                onConfirm: { _, _, _ in }
            )
        }
}

#Preview("Empty — all disabled") {
    Color.gray.opacity(0.3)
        .ignoresSafeArea()
        .baseBottomSheet(
            isPresented: .constant(true),
            title: "Your Target",
            showDragHandler: true
        ) {
            TargetModifyBottomSheet(
                target: "",
                targetLevel: "",
                learningDuration: 0,
                onConfirm: { _, _, _ in }
            )
        }
}
