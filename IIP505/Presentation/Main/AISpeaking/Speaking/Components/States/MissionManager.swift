//
//  MissionManager.swift
//  IIP505
//
//  Created by Đoàn Quang on 23/5/26.
//

import Foundation

// Manager xử lý logic hiển thị toast mission twowng ứng với data sse trả về (AC8)
@MainActor
@Observable
final class MisionManager {
    var onMissionCompleted: (() -> Void)?
    var onMissionMoment: (() -> Void)?
    
    func completeMission() { onMissionCompleted?() }
    
    func triggerMissionMoment() { onMissionMoment?() }
}
