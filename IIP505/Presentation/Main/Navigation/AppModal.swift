//
//  AppModal.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation

enum AppModal: Hashable, Identifiable {
    case paywall(PaywallPlacement)

    var id: Self { self }
}
