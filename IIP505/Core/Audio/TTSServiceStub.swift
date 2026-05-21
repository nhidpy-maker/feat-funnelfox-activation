//
//  TTSServiceStub.swift
//  IIP505
//
//  Created by QuangDV1 on 21/5/26.
//

import Foundation

@MainActor
final class TTSServiceStub: TTSService {
    var isSpeaking: Bool { false }
    
    func speak(_ text: String) async throws {}
    
    func stops() {}
}
