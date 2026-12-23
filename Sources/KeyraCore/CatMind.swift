/// How the cat feels, which decides its face and how it moves.
public enum Mood: String, CaseIterable, Sendable {
    case calm, happy, sad, surprised, excited, sleepy, listening, thinking, proud, wink
}

/// What the cat makes of what happens at the piano, like a friend watching over the learner's shoulder:
/// a right note cheers it, a wrong one startles it, many in a row move it, and quiet sends it to sleep.
public struct CatMind: Sendable {
    /// Right notes in a row; every `cheerEvery` of them the cat gets excited.
    public private(set) var streak = 0
    /// Wrong notes in a row; from `sulkAfter` on the cat looks sad.
    public private(set) var misses = 0
    /// When something last happened at the piano.
    public private(set) var lastActivity: Double
    private var passing: (mood: Mood, until: Double)?

    public static let cheerEvery = 10
    public static let sulkAfter = 3
    /// Seconds of quiet before the cat starts to wonder, then falls asleep.
    public static let wonderAfter = 25.0
    public static let sleepAfter = 60.0

    public init(now: Double) { lastActivity = now }

    public mutating func heard(correct: Bool, at time: Double) {
        lastActivity = time
        if correct {
            streak += 1
            misses = 0
            show(streak % Self.cheerEvery == 0 ? .excited : .happy, for: streak % Self.cheerEvery == 0 ? 1.6 : 0.6, at: time)
        } else {
            misses += 1
            streak = 0
            show(misses >= Self.sulkAfter ? .sad : .surprised, for: misses >= Self.sulkAfter ? 1.6 : 0.8, at: time)
        }
    }

    /// Any key, when nothing is being graded: the cat just wakes up and watches.
    public mutating func noticed(at time: Double) { lastActivity = time }

    /// A piece or round is over.
    public mutating func finished(stars: Int, at time: Double) {
        lastActivity = time
        streak = 0
        misses = 0
        switch stars {
        case 3: show(.proud, for: 4, at: time)
        case 1...2: show(.excited, for: 2.5, at: time)
        default: show(.thinking, for: 2.5, at: time)
        }
    }

    /// Petted: a wink.
    public mutating func petted(at time: Double) {
        lastActivity = time
        show(.wink, for: 1.2, at: time)
    }

    /// The face to show now. A reaction lasts a moment; otherwise listening, wondering or sleeping, else calm.
    public func mood(at time: Double, isListening: Bool) -> Mood {
        if let passing, time < passing.until { return passing.mood }
        if isListening { return .listening }
        let quiet = time - lastActivity
        if quiet >= Self.sleepAfter { return .sleepy }
        if quiet >= Self.wonderAfter { return .thinking }
        return .calm
    }

    private mutating func show(_ mood: Mood, for seconds: Double, at time: Double) {
        passing = (mood, time + seconds)
    }
}
