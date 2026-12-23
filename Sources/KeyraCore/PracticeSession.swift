import Foundation

/// One step of a practice session.
public struct SessionStep: Identifiable, Equatable, Sendable {
    public enum Activity: Equatable, Sendable {
        /// Finger exercises, played one after another.
        case warmUp(exerciseIDs: [String])
        /// A bar that keeps going wrong, looped slowly.
        case troubleBar(pieceID: String, bar: Int)
        /// A course piece to play again: forgotten, or a star away from more.
        case piece(pieceID: String)
        /// The next lesson of the course.
        case lesson(lessonID: String)
        /// A new piece made up for sight-reading.
        case sightReading(lesson: Int)
        /// A round of Falling Notes to finish on something fun.
        case fallingNotes(songID: String)
    }

    public let id: Int
    public let activity: Activity
    public let minutes: Int

    public init(id: Int, activity: Activity, minutes: Int) { self.id = id; self.activity = activity; self.minutes = minutes }
}

/// A practice session laid out like a lesson with a teacher: warm the fingers up, fix yesterday's trouble,
/// learn something new, read something unseen, and end with a game.
public enum PracticeSession {
    public static let lengths = [10, 20, 30]

    public static func plan(minutes: Int, lessons: [CourseLesson], drillLevels: [DrillLevel], stars: [String: Int],
                            journal: [String: PieceLog], completed: Set<String>, songBests: [String: SongBest],
                            fallbackSong: String, now: Date = Date(), calendar: Calendar = .current) -> [SessionStep] {
        let total = max(minutes, 5)
        let day = calendar.ordinality(of: .day, in: .era, for: now) ?? 0
        var activities: [(SessionStep.Activity, Int)] = []

        // Warm-up first, always: about a sixth of the time.
        let warm = max(3, total / 6)
        let exercises = FingerDrills.warmUp(levels: drillLevels, completed: completed, day: day, count: total >= 20 ? 3 : 2)
        if !exercises.isEmpty { activities.append((.warmUp(exerciseIDs: exercises.map(\.id)), warm)) }

        // The game at the end, a few minutes.
        let game = total >= 20 ? 4 : 3
        // Sight-reading only in long sessions, once there are a few lessons to draw on.
        let reached = lessons.indices.last { Course.isOpen($0, lessons: lessons, stars: stars) }.map { lessons[$0].number } ?? 1
        let sight = total >= 30 && reached >= 3 ? 3 : 0

        // The middle is the course, as the notebook suggests it.
        var middle: [SessionStep.Activity] = CourseReview.today(lessons: lessons, stars: stars, journal: journal, now: now,
                                                                 limit: total >= 30 ? 3 : total >= 20 ? 2 : 1).map { item in
            switch item {
            case let .troubleBar(id, bar): .troubleBar(pieceID: id, bar: bar)
            case let .revisit(id, _), let .polish(id, _): .piece(pieceID: id)
            case let .nextLesson(id): .lesson(lessonID: id)
            }
        }
        if middle.isEmpty, let first = lessons.first { middle = [.lesson(lessonID: first.id)] }
        // New material gets more of the time than review.
        let left = max(total - warm - game - sight, 3)
        let weights = middle.map { activity -> Int in if case .lesson = activity { 2 } else { 1 } }
        let unit = Double(left) / Double(max(weights.reduce(0, +), 1))
        var given = 0
        for (index, activity) in middle.enumerated() {
            let share = index == middle.count - 1 ? left - given : max(2, Int((unit * Double(weights[index])).rounded()))
            given += share
            activities.append((activity, max(share, 2)))
        }
        if sight > 0 { activities.append((.sightReading(lesson: reached), sight)) }

        // A piece already learnt is the most fun to play as a game; the one with the weakest round first.
        let learnt = lessons.flatMap(\.pieces).map(\.id).filter { (stars[$0] ?? 0) > 0 }
        let song = learnt.min { (songBests[$0]?.score ?? -1, $0) < (songBests[$1]?.score ?? -1, $1) } ?? fallbackSong
        activities.append((.fallingNotes(songID: song), game))

        return activities.enumerated().map { SessionStep(id: $0.offset, activity: $0.element.0, minutes: $0.element.1) }
    }
}
