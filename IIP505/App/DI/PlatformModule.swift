//
//  PlatformModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import Foundation
import FactoryKit

@MainActor
extension Container {
    var audioPlayer: Factory<any AudioPlayer> {
        self { AVAudioPlayerService() }.singleton
    }
}
