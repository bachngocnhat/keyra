/// A firefly lands on one key at a time; press that exact key before it flies off.
public struct FireflyGame: Equatable, Sendable {
    public struct Firefly: Equatable, Sendable {
        public let id: Int
        public let note: Int
        public let born: Double
        public let life: Double

        /// 1 when it has just landed, 0 when it leaves.
        public func remaining(at time: Double) -> Double { max(0, 1 - (time - born) / life) }
    }

    public static let total = 20

    public private(set) var current: Firefly?
    public private(set) var caught = 0
    public private(set) var escaped = 0
    public private(set) var score = 0
    public private(set) var combo = 0
    /// Points for the last catch, for a little pop-up.
    public private(set) var lastPoints = 0
    private var spawned = 0
    private var nextAt: Double

    public init(start: Double = 0) { nextAt = start + 1 }

    public var isOver: Bool { spawned >= Self.total && current == nil }
    public var round: Int { spawned }

    /// The next firefly stays a little shorter each time one is caught.
    private var life: Double { max(3 - Double(caught) * 0.09, 1.3) }

    public mutating func update(at time: Double, range: ClosedRange<Int>, pick: ((ClosedRange<Int>) -> Int)? = nil) {
        if let firefly = current, firefly.remaining(at: time) <= 0 {
            current = nil
            escaped += 1
            combo = 0
            nextAt = time + 0.5
        }
        guard current == nil, spawned < Self.total, time >= nextAt else { return }
        let last = spawned > 0 ? lastNote : nil
        var note = pick?(range) ?? Int.random(in: range)
        if note == last, range.count > 1 { note = note == range.upperBound ? note - 1 : note + 1 }
        current = Firefly(id: spawned, note: note, born: time, life: life)
        lastNote = note
        spawned += 1
    }

    private var lastNote = 0

    /// True when caught, false for a wrong key, nil when no firefly is waiting.
    @discardableResult
    public mutating func press(_ note: Int, at time: Double) -> Bool? {
        guard let firefly = current else { return nil }
        guard note == firefly.note else {
            combo = 0
            return false
        }
        combo += 1
        lastPoints = 50 + Int((firefly.remaining(at: time) * 50).rounded()) + min(combo - 1, 10) * 5
        score += lastPoints
        caught += 1
        current = nil
        nextAt = time + 0.35
        return true
    }
}

/// A frog crosses the pond on lily pads. Each pad shows a note on the staff; the right key makes it jump.
public struct FrogGame: Equatable, Sendable {
    public static let visible = 4

    public let clef: Staff.Clef
    /// Upcoming notes; the first is the pad the frog jumps to next.
    public private(set) var pads: [Int] = []
    public private(set) var crossed = 0
    public private(set) var splashes = 0
    public private(set) var streak = 0
    public private(set) var score = 0

    public init(clef: Staff.Clef, pads: [Int]? = nil) {
        self.clef = clef
        self.pads = pads ?? []
        while self.pads.count < Self.visible { addPad() }
    }

    private mutating func addPad() {
        let notes = Staff.notes(clef)
        // Neighbouring pads stay within a sixth, so reading flows like a melody.
        let near = pads.last.map { last in notes.filter { $0 != last && abs($0 - last) <= 9 } } ?? notes
        pads.append(near.randomElement() ?? notes[0])
    }

    /// Exact pitch, as written on the staff.
    @discardableResult
    public mutating func answer(_ note: Int) -> Bool {
        guard note == pads.first else {
            splashes += 1
            streak = 0
            return false
        }
        streak += 1
        crossed += 1
        score += 10 + min(streak - 1, 10)
        pads.removeFirst()
        addPad()
        return true
    }
}

/// Climb a mountain one interval at a time: from the lit key, play the note the interval away.
public struct IntervalClimb: Equatable, Sendable {
    public struct Step: Equatable, Sendable {
        public let start: Int
        public let semitones: Int
        public let isUp: Bool

        public init(start: Int, semitones: Int, isUp: Bool) {
            self.start = start
            self.semitones = semitones
            self.isUp = isUp
        }

        public var target: Int { isUp ? start + semitones : start - semitones }
        public var title: String { EarQuestion.intervals.first { $0.semitones == semitones }?.title ?? "\(semitones)" }
    }

    public enum Answer: Equatable, Sendable { case correct, wrong, summit }

    public static let summit = 10

    public private(set) var height = 0
    public private(set) var mistakes = 0
    public private(set) var step: Step

    public init(first: Step? = nil) {
        step = first ?? Self.makeStep(height: 0, from: 60)
    }

    public var isFinished: Bool { height >= Self.summit }

    /// Small intervals first; bigger ones and downward steps unlock on the way up.
    static func makeStep(height: Int, from previous: Int) -> Step {
        let pool = EarQuestion.intervals.map(\.semitones).prefix(height < 3 ? 4 : height < 6 ? 6 : 8)
        let semitones = pool.randomElement() ?? 2
        let isUp = height < 4 ? true : Bool.random()
        // Keep both notes in the middle of the keyboard.
        var start = previous
        let target = isUp ? start + semitones : start - semitones
        if !(53...79).contains(target) { start = isUp ? Int.random(in: 55...64) : Int.random(in: 67...74) }
        return Step(start: start, semitones: semitones, isUp: isUp)
    }

    public mutating func answer(_ note: Int) -> Answer {
        guard !isFinished else { return .summit }
        guard note == step.target else {
            mistakes += 1
            height = max(height - 1, 0)
            return .wrong
        }
        height += 1
        if isFinished { return .summit }
        // The note just found is where the next interval starts.
        step = Self.makeStep(height: height, from: step.target)
        return .correct
    }

    /// Faster climbs with fewer slips score more.
    public func score(seconds: Double) -> Int { max(1000 - Int(seconds.rounded()) * 8 - mistakes * 60, 100) }
}

/// Keep the beat going after the click stops: some beats are heard, the rest are silent.
public struct BeatKeeper: Equatable, Sendable {
    public enum Grade: Equatable, Sendable { case perfect, good, off, missed }

    public let bpm: Double
    /// Time of the first beat to play on.
    public let start: Double
    public let heard: Int
    public let silent: Int
    public private(set) var grades: [Grade?]

    public init(bpm: Double, start: Double, heard: Int = 4, silent: Int = 8) {
        self.bpm = bpm
        self.start = start
        self.heard = heard
        self.silent = silent
        grades = Array(repeating: nil, count: heard + silent)
    }

    public var interval: Double { 60 / bpm }
    public var count: Int { heard + silent }
    public func time(ofBeat index: Int) -> Double { start + Double(index) * interval }
    public func isFinished(at time: Double) -> Bool { time > self.time(ofBeat: count - 1) + interval / 2 }

    /// Grades the beat nearest to `time`; taps far from any beat, or on a beat already played, are ignored.
    @discardableResult
    public mutating func tap(at time: Double) -> Grade? {
        let index = Int(((time - start) / interval).rounded())
        guard grades.indices.contains(index), grades[index] == nil else { return nil }
        let error = abs(time - self.time(ofBeat: index))
        guard error <= interval * 0.4 else { return nil }
        let grade: Grade = error <= 0.045 ? .perfect : error <= 0.1 ? .good : .off
        grades[index] = grade
        return grade
    }

    public mutating func finish() {
        grades = grades.map { $0 ?? .missed }
    }

    /// Silent beats count double, since that is the hard part.
    public var score: Int {
        grades.enumerated().reduce(0) { total, item in
            let points = switch item.element {
            case .perfect: 10
            case .good: 6
            case .off: 2
            case .missed, nil: 0
            }
            return total + points * (item.offset >= heard ? 2 : 1)
        }
    }

    public var maxScore: Int { heard * 10 + silent * 20 }
}
