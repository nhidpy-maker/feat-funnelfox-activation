//
//  TTSRepository.swift
//  IIP505
//
//  Created by QuangDV1 on 21/5/26.
//

import Foundation

protocol TTSRepository: Sendable {
    func speak(_ text: String) async throws
    func stop()
}
