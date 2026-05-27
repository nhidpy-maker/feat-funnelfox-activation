//
//  AudioPlaybackController.swift
//  IIP505
//

import Foundation

/// Bọc `AudioPlayer` để gói gọn nghi thức "phát một nguồn, biết khi nào xong, huỷ được"
/// vốn lặp đi lặp lại ở các ViewModel (cancel task cũ → stop → play → set cờ khi xong).
///
/// Mỗi ViewModel sở hữu một controller riêng (chia sẻ chung `AudioPlayer` singleton),
/// nên không còn phải tự quản `Task` + cờ trạng thái thủ công.
@MainActor
@Observable
final class AudioPlaybackController {

    /// True trong suốt thời gian một nguồn đang được phát (kể cả lúc đang resolve TTS/remote).
    private(set) var isPlaying = false

    private let player: any AudioPlayer
    private var task: Task<Void, Never>?

    init(player: any AudioPlayer) {
        self.player = player
    }

    /// Huỷ phần phát đang chạy, phát `source` mới.
    /// `onFinish` chỉ được gọi khi phát xong trọn vẹn (không bị huỷ giữa chừng).
    func play(_ source: AudioSource, onFinish: @MainActor @escaping () -> Void = {}) {
        stop()
        isPlaying = true
        task = Task { @MainActor [weak self] in
            try? await self?.player.play(source)
            guard let self, !Task.isCancelled else { return }
            self.isPlaying = false
            onFinish()
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        player.stop()
        isPlaying = false
    }
}
