//
//  TTSService.swift
//  IIP505
//
//  Created by QuangDV1 on 21/5/26.
//

import Foundation

enum TTSError: Error {
    case notAvailable
    case cancelled
    case engineFailed(Error)
}

@MainActor
protocol TTSService: AnyObject {
    var isSpeaking: Bool { get }
    func speak(_ text: String) async throws
    func stops()
}
