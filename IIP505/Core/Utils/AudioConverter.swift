//
//  AudioConverter.swift
//  IIP505
//
//  Created by QuangDV1 on 21/5/26.
//

import Foundation
import AVFoundation
import os

func convertToM4A(from cafUrl: URL) async -> URL? {
    let m4aUrl = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".m4a")
    let asset = AVAsset(url: cafUrl)
    guard let exporter = AVAssetExportSession(
        asset: asset,
        presetName: AVAssetExportPresetAppleM4A
    ) else { return nil }
    
    exporter.outputURL = m4aUrl
    exporter.outputFileType = .m4a
    
    await exporter.export()
    
    guard exporter.status == .completed else {
        AppLogger.app.error("M4A export failed: \(String(describing: exporter.error))")
        return nil
    }
    
    try? FileManager.default.removeItem(at: cafUrl)
    return m4aUrl
}
