import Foundation

/// Response wrapper cho `GET /learning/current-lesson` (API v2).
///
/// Server trả `{ "lesson": Lesson | null }`. SDK service unwrap thành `Lesson?`
/// trước khi expose cho caller — type này là internal decoding helper.
struct CurrentLessonResponse: Decodable {
    let lesson: Lesson?
}
