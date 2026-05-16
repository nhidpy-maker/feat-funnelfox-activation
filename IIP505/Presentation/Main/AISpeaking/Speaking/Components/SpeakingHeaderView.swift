//
//  SpeakingHeaderView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

// Nút close + next mission + counter
struct SpeakingHeaderView: View {
    let onBack: () -> Void
    @Binding var missionContent: String

    var body: some View {
        VStack(alignment: .center) {
            HStack {
                LiquidGlassContainer {
                    Button(action: onBack) {
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .light))
                            .foregroundStyle(Color(hex: "E9E9E9"))
                    }
                }
                Spacer()
                NextMission(missionContent: missionContent)
                Spacer()
                Counter()
            }
        }.frame(maxWidth: .infinity)
    }
}

private struct NextMission: View {
    let missionContent: String

    var body: some View {
        VStack(alignment: .center) {
            Text("Next mission")
                .font(
                    Font.system(size: 16, weight: .semibold, design: .rounded)
                )
                .foregroundColor(Color.white)
                .multilineTextAlignment(.center)
            Text(missionContent)
                .font(Font.system(size: 13, weight: .light, design: .rounded))
                .foregroundColor(Color(hex: "EAEAEA"))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .truncationMode(.tail)
        }.padding(.horizontal, 20)
    }
}

private struct Counter: View {
    @State private var count: String = ""

    @ViewBuilder var body: some View {
        LiquidGlassContainer {
            Text("\(count)")
                .onAppear {
                    withAnimation(.easeInOut(duration: 1)) {
                        count = "02:00"
                    }
                }
        }

    }
}

#Preview() {
    SpeakingHeaderView(
        onBack: {},
        missionContent: .constant(
            "Say one thing about where you're from or your background"
        )
    )
}
