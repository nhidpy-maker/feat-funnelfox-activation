//
//  PlatformModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import FactoryKit
import Foundation

@MainActor
extension Container {
    var audioPlayer: Factory<any AudioPlayer> {
        self { AVAudioPlayerService() }.singleton
    }

    var sttService: Factory<any STTService> {
        self {
            if #available(iOS 26.0, *) {
                SpeechAnalyzerService()
            } else {
                SFSpeechRecognizerService()
            }
            //            SFSpeechRecognizerService()
        }.singleton
    }
    
    var ttsService: Factory<any TTSService> {
        self { AVSpeechSynthesizerService() }.singleton
    }

    var networkMonitor: Factory<NetworkMonitor> {
        self { NetworkMonitor.shared }.singleton
    }
    
    var mascotController: Factory<MascotGLBController> {
        self { MascotGLBController() }.singleton
    }
}
