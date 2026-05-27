//
//  HoldToTalkText.swift
//  IIP505
//
//  Created by MacMini0054 on 14/5/26.
//

import SwiftUI

struct RecordView: View {
    @Environment(SpeakingViewModel.self) private var viewModel

    var body: some View {
        HoldToTalkMicButton(
            showHoldLabel: viewModel.showMicLabel,
            isDisabled: viewModel.isMascotSpeaking,
            onPress: { viewModel.userDidPressMic() },
            onRelease: { viewModel.userDidReleaseMic() }
        )
    }
}

//#Preview {
//    RecordView(
//        onClick: {},
//        onLongPress: {},
//        onLongPressRelease: {}
//    )
//}
