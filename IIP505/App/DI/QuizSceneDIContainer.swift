import Foundation

@MainActor
final class QuizSceneDIContainer {
    private let audioPlayer: any AudioPlayer

    init(audioPlayer: any AudioPlayer) {
        self.audioPlayer = audioPlayer
    }

    func makeQuizView(introAudio: AudioSource?) -> QuizView {
        QuizView(viewModel: QuizViewModel(
            // TODO: Replace with real UseCase when API is ready
            questions: Quiz.previewSamples,
            introAudio: introAudio,
            audioPlayer: audioPlayer
        ))
    }
}
