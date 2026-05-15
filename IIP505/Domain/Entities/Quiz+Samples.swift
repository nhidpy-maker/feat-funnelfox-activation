//
//  Quiz+Samples.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import Foundation

public extension Quiz {
    static let previewSamples: [Quiz] = [
        Quiz(
            id: 1,
            type: .listenPickMeaning,
            word: "Exceptional",
            audioUrl: "https://www.audiocheck.net/Audio/audiocheck.net_welcome.ogg",
            prompt: "Listen and pick the meaning",
            options: [
                QuizOption(id: 1, text: "things you're good at"),
                QuizOption(id: 2, text: "things you're good at"),
                QuizOption(id: 3, text: "things you're good at"),
                QuizOption(id: 4, text: "things you're good at")
            ],
            correctOptionId: 2,
            explanation: nil,
            timeLimitSeconds: 120
        ),
        Quiz(
            id: 2,
            type: .makeSentences,
            word: "Diligent",
            audioUrl: "",
            prompt: "Read the word and make a sentence",
            options: [
                QuizOption(id: 1, text: "lazy and careless"),
                QuizOption(id: 2, text: "hardworking and careful"),
                QuizOption(id: 3, text: "quick but rough"),
                QuizOption(id: 4, text: "slow and uncertain")
            ],
            correctOptionId: 2,
            explanation: nil,
            timeLimitSeconds: 120
        ),
        Quiz(
            id: 3,
            type: .listenPickMeaning,
            word: "Ambiguous",
            audioUrl: "https://www.audiocheck.net/Audio/audiocheck.net_welcome.ogg",
            prompt: "Listen and pick the meaning",
            options: [
                QuizOption(id: 1, text: "clear and certain"),
                QuizOption(id: 2, text: "loud and angry"),
                QuizOption(id: 3, text: "unclear in meaning"),
                QuizOption(id: 4, text: "sweet and gentle")
            ],
            correctOptionId: 3,
            explanation: nil,
            timeLimitSeconds: 120
        ),
        Quiz(
            id: 4,
            type: .speakTheTarget,
            word: "Resilient",
            audioUrl: nil,
            prompt: "Speak and pick the meaning",
            options: [
                QuizOption(id: 1, text: "easily broken"),
                QuizOption(id: 2, text: "able to recover quickly"),
                QuizOption(id: 3, text: "extremely shy"),
                QuizOption(id: 4, text: "unkind to others")
            ],
            correctOptionId: 2,
            explanation: nil,
            timeLimitSeconds: 120
        ),
        Quiz(
            id: 5,
            type: .speakTheTarget,
            word: "Innovative",
            audioUrl: nil,
            prompt: "Speak and pick the meaning",
            options: [
                QuizOption(id: 1, text: "old-fashioned"),
                QuizOption(id: 2, text: "boring and dull"),
                QuizOption(id: 3, text: "introducing new ideas"),
                QuizOption(id: 4, text: "afraid of change")
            ],
            correctOptionId: 3,
            explanation: nil,
            timeLimitSeconds: 120
        )
    ]
}
