/// Following a score with the keyboard, either waiting for each note or in time with a beat,
/// and turning the result into stars.
public struct ScorePractice: Equatable, Sendable {
    /// `perform` is graded like `timed`, but the screen gives no help until the end.
    public enum Mode: String, CaseIterable, Sendable {
        case wait, timed, perform

        public var isTimed: Bool { self != .wait }
    }

    public enum Grade: Equatable, Sendable {
        /// Wait mode: the right key, whenever it came.
        case played
        case perfect, good, missed
    }

    /// One note to press, by its index in `score.notes`.
    public struct Target: Equatable, Sendable {
        public let index: Int
        public let pitch: Int
        public let start: Double
        /// With comping, the pitch classes of the chord: any of them plays this note.
        public var chordClasses: Set<Int>? = nil

        public init(index: Int, pitch: Int, start: Double, chordClasses: Set<Int>? = nil) {
            self.index = index
            self.pitch = pitch
            self.start = start
            self.chordClasses = chordClasses
        }

        public func accepts(_ key: Int) -> Bool {
            key == pitch || chordClasses?.contains(Note.pitchClass(key)) == true
        }
    }

    /// Keys that are part of an ornament or a grace note: playing them is never a mistake.
    public struct Extra: Equatable, Sendable {
        public let from: Double
        public let to: Double
        public let pitches: Set<Int>
    }

    public let mode: Mode
    public let targets: [Target]
    public let extras: [Extra]
    /// Results by index in `score.notes`.
    public private(set) var grades: [Int: Grade] = [:]
    public private(set) var wrong = 0
    /// Timed modes: how far each press was from its note, in beats; below zero is early.
    public private(set) var offsets: [Int: Double] = [:]
    /// Where the wrong keys came, in beats of the score.
    public private(set) var slips: [Double] = []
    /// Wait mode: the first beat not yet fully played.
    public private(set) var position = 0
    /// Wait mode: the beat of the last right key, so the rest of a trill there is not a mistake.
    private var lastBeat: Double?

    /// In beats; a press this close to a note counts for it in timed mode.
    public static let window = 0.4
    public static let perfectWindow = 0.12

    public init(score: Score, hand: Hand, mode: Mode, from: Double = 0, to: Double = .infinity) {
        self.mode = mode
        targets = score.notes.indices.compactMap { index in
            let note = score.notes[index]
            guard let pitch = note.pitch, !note.isTiedFromPrevious, score.includes(note, hand: hand),
                  note.start >= from, note.start < to else { return nil }
            let free = score.comping && note.staff == .lower ? score.chord(at: note.start)?.pitchClasses : nil
            return Target(index: index, pitch: pitch, start: note.start, chordClasses: free)
        }
        var extras: [Extra] = score.graces.compactMap { grace in
            let staff = grace.staff
            guard hand != .left || staff == .lower, hand != .right || staff == .upper,
                  grace.start >= from, grace.start < to else { return nil }
            return Extra(from: grace.start - 0.75, to: grace.start + 0.25, pitches: [grace.pitch])
        }
        for target in targets {
            let note = score.notes[target.index]
            guard note.ornament != nil else { continue }
            extras.append(Extra(from: note.start - 0.1, to: note.start + note.length + 0.1,
                                pitches: [target.pitch, score.upperNeighbour(of: target.pitch)]))
        }
        self.extras = extras
    }

    /// True when this key belongs to a grace note or an ornament around that beat.
    public func isExtra(_ pitch: Int, atBeat beat: Double) -> Bool {
        extras.contains { $0.pitches.contains(pitch) && beat >= $0.from && beat <= $0.to }
    }

    public var isFinished: Bool { grades.count == targets.count }

    /// Wait mode: the notes to press now, all starting on the same beat.
    public var current: [Target] {
        guard mode == .wait, let first = targets.first(where: { grades[$0.index] == nil }) else { return [] }
        return targets.filter { $0.start == first.start && grades[$0.index] == nil }
    }

    /// Wait mode. True for a note of the current beat.
    @discardableResult
    public mutating func press(_ pitch: Int) -> Bool {
        let now = current
        guard let target = now.first(where: { $0.pitch == pitch }) ?? now.first(where: { $0.accepts(pitch) }) else {
            if let beat = current.first?.start, isExtra(pitch, atBeat: beat) || isExtra(pitch, atBeat: lastBeat ?? beat) {
                return true
            }
            if !isFinished, let beat = current.first?.start {
                wrong += 1
                slips.append(beat)
            }
            return false
        }
        grades[target.index] = .played
        lastBeat = target.start
        return true
    }

    /// Timed mode. The grade for the nearest waiting note of that pitch, or nil for a wrong or extra key.
    @discardableResult
    public mutating func press(_ pitch: Int, atBeat beat: Double) -> Grade? {
        let near = targets.filter { grades[$0.index] == nil && abs($0.start - beat) <= Self.window }
        let exact = near.filter { $0.pitch == pitch }
        let open = exact.isEmpty ? near.filter { $0.accepts(pitch) } : exact
        guard let target = open.min(by: { abs($0.start - beat) < abs($1.start - beat) }) else {
            if isExtra(pitch, atBeat: beat) { return .played }
            wrong += 1
            slips.append(beat)
            return nil
        }
        let grade: Grade = abs(target.start - beat) <= Self.perfectWindow ? .perfect : .good
        grades[target.index] = grade
        offsets[target.index] = beat - target.start
        return grade
    }

    /// Timed mode: notes whose moment has passed are missed.
    public mutating func expire(atBeat beat: Double) {
        for target in targets where grades[target.index] == nil && beat > target.start + Self.window {
            grades[target.index] = .missed
        }
    }

    /// Share of notes played.
    public var accuracy: Double {
        guard !targets.isEmpty else { return 0 }
        return Double(grades.values.filter { $0 != .missed }.count) / Double(targets.count)
    }

    /// 1 when every played note was right on the beat.
    public var timing: Double {
        let played = grades.values.filter { $0 != .missed }
        guard !played.isEmpty else { return 0 }
        return played.reduce(0) { $0 + ($1 == .good ? 0.6 : 1) } / Double(played.count)
    }

    /// 0 to 3. Waiting for each note earns one star; more need the beat, and three need the full tempo.
    public func stars(tempo: Double) -> Int {
        guard isFinished, !targets.isEmpty else { return 0 }
        if !mode.isTimed { return 1 }
        let score = accuracy * 0.7 + timing * 0.3 - min(Double(wrong) * 0.03, 0.3)
        if score >= 0.9, tempo >= 0.999 { return 3 }
        if score >= 0.75, tempo >= 0.75 { return 2 }
        return score >= 0.5 ? 1 : 0
    }
}
