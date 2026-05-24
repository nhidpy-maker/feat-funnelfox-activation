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
    
    // AC8.4: Mission completed (full) -> Flash "✅ Mission completed!"
    func completeMission() { onMissionCompleted?() }
    
    // AC8.3: Mission moment detected -> Hiển thị banner "🎯 Your mission moment: {description}"
    func triggerMissionMoment() { onMissionMoment?() }
}
