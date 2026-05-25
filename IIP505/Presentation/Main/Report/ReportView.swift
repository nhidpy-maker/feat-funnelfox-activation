//
//  ReportView.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import FactoryKit
import SwiftUI

struct ReportView: View {
    @State private var viewModel = Container.shared.reportViewModel()
    var body: some View {
        ZStack(alignment: .top) {
            Image("img_background_explore")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 10) {
                    BaseTopBar(
                        title: "Report",
                        leading: { SettingNavigationButton(onTap: {}) }
                    )
                    ProfileSummary()
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
            }
            .safeAreaPadding(.top)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
            
    }
}

#Preview {
    ReportView()
}
