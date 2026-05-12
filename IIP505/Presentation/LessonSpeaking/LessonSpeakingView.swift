//
//  LessonSpeakingView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

struct LessionSpeakingView: View {
//    @State private var viewModel = LessonSpeakingViewModel()

    var body: some View {
        ZStack {
            // Placeholder, sau thay bằng custom chatbot view
            Image("img_chatbot").resizable().scaledToFill().ignoresSafeArea()
            
            VStack {
                Text("Top text")
                Spacer()
                Text("Bottom text")
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    LessionSpeakingView()
}
