/// Notes fly towards the player; pressing the matching key (any octave) shoots them down.
public struct ShooterGame: Sendable {
    public struct Enemy: Identifiable, Equatable, Sendable {
        public let id: Int
        public let note: Int
        public let born: Double
        public let travel: Double

        /// 0 at the far side, 1 when it reaches the player.
        public func progress(at time: Double) -> Double { (time - born) / travel }
    }

    public private(set) var enemies: [Enemy] = []
    public private(set) var score = 0
    public private(set) var lives = 3
    private var spawned = 0
    private var nextSpawn = 0.5

    public init() {}

    public var isOver: Bool { lives <= 0 }
    public var level: Int { spawned / 10 + 1 }

    public mutating func update(at time: Double, pick: () -> Int = { [60, 62, 64, 65, 67, 69, 71].randomElement()! }) {
        guard !isOver else { return }
        let reached = enemies.filter { $0.progress(at: time) >= 1 }.count
        if reached > 0 {
            lives = max(lives - reached, 0)
            enemies.removeAll { $0.progress(at: time) >= 1 }
        }
        if time >= nextSpawn {
            enemies.append(Enemy(id: spawned, note: pick(), born: time, travel: max(9 - Double(level) * 0.6, 3)))
            spawned += 1
            nextSpawn = time + max(2.4 - Double(level) * 0.2, 0.7)
        }
    }

    @discardableResult
    public mutating func shoot(_ note: Int) -> Bool {
        guard !isOver, let index = enemies.firstIndex(where: { Note.pitchClass($0.note) == Note.pitchClass(note) }) else { return false }
        enemies.remove(at: index)
        score += 10 * level
        return true
    }
}

/// Repeat a melody that grows by one note each round.
public struct EchoGame: Sendable {
    public enum Answer: Equatable, Sendable { case correct, roundComplete, wrong }

    public private(set) var melody: [Int]
    public private(set) var position = 0
    private static let pool = [60, 62, 64, 65, 67, 69, 71, 72]

    public init(melody: [Int]? = nil) { self.melody = melody ?? [Self.pool.randomElement()!, Self.pool.randomElement()!] }

    public var score: Int { max(melody.count - 2, 0) }

    public mutating func answer(_ note: Int) -> Answer {
        guard note == melody[position] else { position = 0; return .wrong }
        position += 1
        guard position == melody.count else { return .correct }
        melody.append(Self.pool.randomElement()!)
        position = 0
        return .roundComplete
    }
}

/// How steady a run of notes is.
public struct Evenness: Sendable {
    public private(set) var times: [Double] = []

    public init() {}

    public mutating func add(_ time: Double) { times.append(time) }

    private var gaps: [Double] { zip(times.dropFirst(), times).map { $0 - $1 } }

    public var notesPerSecond: Double {
        guard let first = times.first, let last = times.last, last > first else { return 0 }
        return Double(times.count - 1) / (last - first)
    }

    /// 1 is perfectly even.
    public var value: Double {
        guard gaps.count > 1 else { return 1 }
        let mean = gaps.reduce(0, +) / Double(gaps.count)
        let variance = gaps.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(gaps.count)
        return mean > 0 ? max(0, 1 - variance.squareRoot() / mean) : 0
    }

    public var score: Int { Int((notesPerSecond * value * 100).rounded()) }
}

public enum Dynamic: Int, CaseIterable, Sendable {
    case soft, medium, loud

    public var title: String { [L("Nhẹ"), L("Vừa"), L("Mạnh")][rawValue] }
    public var range: ClosedRange<Int> { [1...55, 56...90, 91...127][rawValue] }
}

public enum Rhythm {
    /// Onsets in beats within one 4/4 bar.
    public static let patterns: [[Double]] = [
        [0, 1, 2, 3], [0, 2], [0, 1, 2, 2.5, 3], [0, 0.5, 1, 2, 3], [0, 1.5, 2, 3],
        [0, 0.5, 1, 1.5, 2, 3], [0, 1, 1.5, 2.5, 3], [0, 0.75, 1, 2, 2.75, 3],
    ]

    /// Share of onsets matched by a tap; extra taps cost as much as missed ones.
    public static func accuracy(taps: [Double], onsets: [Double], tolerance: Double) -> Double {
        var remaining = taps
        var matched = 0
        for onset in onsets {
            guard let index = remaining.indices.min(by: { abs(remaining[$0] - onset) < abs(remaining[$1] - onset) }),
                  abs(remaining[index] - onset) <= tolerance else { continue }
            remaining.remove(at: index)
            matched += 1
        }
        return onsets.isEmpty ? 0 : Double(matched) / Double(max(onsets.count, taps.count))
    }

    /// Median distance from each tap to its nearest beat, in seconds.
    public static func offset(taps: [Double], interval: Double) -> Double {
        guard !taps.isEmpty else { return 0 }
        let offsets = taps.map { $0 - ($0 / interval).rounded() * interval }.sorted()
        return offsets[offsets.count / 2]
    }
}

public struct EarQuestion: Equatable, Sendable {
    public enum Mode: String, CaseIterable, Sendable { case note, interval, chord }

    public static var intervals: [(semitones: Int, title: String)] { [
        (1, L("2 thứ")), (2, L("2 trưởng")), (3, L("3 thứ")), (4, L("3 trưởng")),
        (5, L("4 đúng")), (7, L("5 đúng")), (9, L("6 trưởng")), (12, L("8 đúng")),
    ] }
    public static let chords: [Chord.Quality] = [.major, .minor, .diminished, .dominant7]

    public let mode: Mode
    public let root: Int
    /// Index into `options`; unused for `.note`, which is answered on the keyboard.
    public let answer: Int

    public init(mode: Mode, root: Int, answer: Int) { self.mode = mode; self.root = root; self.answer = answer }

    public static func random(_ mode: Mode) -> EarQuestion {
        let root = mode == .note ? [60, 62, 64, 65, 67, 69, 71].randomElement()! : Int.random(in: 55...67)
        return EarQuestion(mode: mode, root: root, answer: Int.random(in: 0..<max(options(mode).count, 1)))
    }

    public static func options(_ mode: Mode) -> [String] {
        switch mode {
        case .note: return []
        case .interval: return intervals.map(\.title)
        case .chord: return chords.map(\.title)
        }
    }

    public var sound: [RecordedNote] {
        func note(_ note: Int, _ start: Double) -> RecordedNote { RecordedNote(note: note, velocity: 85, start: start, duration: 0.9) }
        switch mode {
        case .note: return [note(root, 0)]
        case .interval: return [note(root, 0), note(root + Self.intervals[answer].semitones, 0.8)]
        case .chord: return Self.chords[answer].intervals.map { note(root + $0, 0) }
        }
    }
}

/// Reading notes on a staff. Positions count diatonic steps up from the bottom line.
public enum Staff {
    public enum Clef: String, CaseIterable, Sendable { case treble, bass }

    private static func diatonic(_ note: Int) -> Int {
        let step = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6][Note.pitchClass(note)]
        return (note / 12) * 7 + step
    }

    public static func position(of note: Int, clef: Clef) -> Int { diatonic(note) - diatonic(clef == .treble ? 64 : 43) }

    public static func notes(_ clef: Clef) -> [Int] { (clef == .treble ? 60...81 : 40...60).filter { !Note.isBlack($0) } }
}
