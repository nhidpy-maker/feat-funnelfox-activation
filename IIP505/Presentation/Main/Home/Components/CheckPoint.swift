//
//  CheckPoint.swift
//  IIP505
//
//  Created by Dux Nham on 27/5/26.
//
import SwiftUI

struct CheckPoint: View {
    let isLeftAligned: Bool
    let message: String
    let type: LessonCheckpointType

    private let pinSize: CGFloat = 32
    private let pinOverlap: CGFloat = 6

    var body: some View {
        HStack(alignment: .top, spacing: pinOverlap) {
            if isLeftAligned {
                pin
                bubble
            } else {
                bubble
                pin
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var bubble: some View {
        Text(message)
            .font(AppFont.custom(size: 11, weight: .medium, relativeTo: .caption))
            .foregroundStyle(accentColor)
            .multilineTextAlignment(isLeftAligned ? .leading : .trailing)
            // Overrides the outer HStack's `.fixedSize(horizontal: true)` for
            // just this Text so it can wrap to the 139-pt cap below. Without
            // this, the parent's fixedSize forces Text to use its single-line
            // ideal width and the `.frame(maxWidth: 139)` cap is bypassed.
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: 128)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(backgroundFill)
                    .shadow(color: accentColor.opacity(0.5), radius: 4, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(strokeGradient, lineWidth: 1)
            )
    }

    private var pin: some View {
        Image("ic_location")
            .resizable()
            .scaledToFit()
            .frame(width: pinSize, height: pinSize)
    }

    // MARK: - Per-type palette
    // Drives text color, border stroke, and bubble fill from the checkpoint
    // type so milestone categories read distinctly at a glance.

    private var accentColor: Color {
        switch type {
        case .perDim:       return Color(hex: "8140F0")
        case .quality:      return Color(hex: "09B426")
        case .pathProgress: return Color(hex: "F93A86")
        }
    }

    private var backgroundFill: Color {
        switch type {
        case .perDim:       return Color(hex: "E5D6FF").opacity(0.8)
        case .quality:      return Color(hex: "C2FFCC").opacity(0.8)
        case .pathProgress: return Color(hex: "FFD6E7").opacity(0.8)
        }
    }

    
    private var strokeGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: accentColor,              location: 0.0),
                .init(color: accentColor.opacity(0),   location: 0.5),
                .init(color: accentColor.opacity(0.5), location: 1.0),
            ],
            startPoint: UnitPoint(x: 0.2, y: 0),
            endPoint:   UnitPoint(x: 0.8, y: 1)
        )
    }
}

#Preview {
    VStack(spacing: 24) {
        CheckPoint(
            isLeftAligned: false,
            message: "Fast track: 2x fluency\nspeed starts here",
            type: .pathProgress
        )
        CheckPoint(
            isLeftAligned: true,
            message: "Strong pronunciation\nthis week",
            type: .quality
        )
        CheckPoint(
            isLeftAligned: false,
            message: "Grammar climbed to 80\nacross last 5 lessons",
            type: .perDim
        )
    }
    .padding()
}
