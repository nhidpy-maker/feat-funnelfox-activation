//
//  Routable.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation

protocol Routable: Hashable, Identifiable where ID == Self{}

extension Routable {
    var id: Self { self }
}

enum PresentationStyle{
    case sheet
    case cover
}
