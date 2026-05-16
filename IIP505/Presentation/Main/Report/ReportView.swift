//
//  ReportView.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import SwiftUI
import FactoryKit

struct ReportView: View {
    @State private var viewModel = Container.shared.reportViewModel()
    var body: some View {
        ZStack {
            Text("Report View")
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
