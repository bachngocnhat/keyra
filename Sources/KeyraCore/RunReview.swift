import Foundation

/// A run in time set against the score, note by note: when each key came, how long it was held and how hard
/// it was struck, and what that says about timing and dynamics, the way a teacher would listen back.
public struct RunReview: Equatable, Sendable {
    public struct Note: Equatable, Sendable {
        /// Index in `score.notes`.
        public let index: Int
        public let pitch: Int
        public let staff: Score.Staff
        /// In beats of the score.
        public let start: Double
        /// Written length in beats, ties included.
        public let length: Double
        public let isStaccato: Bool
        /// Loudness the dynamics ask for, as a MIDI velocity.
        public let expectedVelocity: Int
        public var playedStart: Double?
        public var playedLength: Double?
        public var playedVelocity: Int?

        /// Beats early (below zero) or late.
        public var offset: Double? { playedStart.map { $0 - start } }
        public var isPlayed: Bool { playedStart != nil }
    }

    /// A key that belongs to no note of the score.
    public struct Extra: Equatable, Sendable {
        public let pitch: Int
        public let start: Double
        public let length: Double
        public let velocity: Int
    }

    public enum Advice: Equatable, Sendable {
        case early(bar: Int)
        case late(bar: Int)
        case missed(bar: Int, count: Int)
        /// Long notes let go too soon.
        case shortHolds(bar: Int)
        /// Every note struck about as hard, where the score asks for loud and soft.
        case flat
        /// The soft part was not softer than the loud part.
        case contrast(softBar: Int, loudBar: Int)
        case hairpin(fromBar: Int, toBar: Int, isCrescendo: Bool)
        /// The left hand covers the tune.
        case balance
        case goodDynamics
        case steady
    }

    public let notes: [Note]
    public let extras: [Extra]
    public let from: Double
    public let to: Double

    /// A press this many beats from its note still counts for it.
    public static let window = 0.5

    /// `played` is timed in seconds from the start of the section, as a take records it; `latency` is subtracted.
    public init(score: Score, hand: Hand, from: Double = 0, to: Double = .infinity, played: [RecordedNote],
                secondsPerBeat: Double, latency: Double = 0) {
        self.from = from
        self.to = min(to, score.length)
        let loudness = score.velocities()
        var notes: [Note] = score.notes.indices.compactMap { index in
            let note = score.notes[index]
            guard let pitch = note.pitch, !note.isTiedFromPrevious, score.includes(note, hand: hand),
                  note.start >= from - 0.0001, note.start < to - 0.0001 else { return nil }
            // A tie makes one long note.
            var length = note.length
            var current = index
            while score.notes[current].tiedToNext, let next = score.notes[(current + 1)...].firstIndex(where: {
                $0.staff == note.staff && $0.pitch == pitch && $0.isTiedFromPrevious
            }) {
                length += score.notes[next].length
                current = next
            }
            return Note(index: index, pitch: pitch, staff: note.staff, start: note.start, length: length, isStaccato: note.isStaccato,
                        expectedVelocity: loudness[index] ?? (note.staff == .upper ? 84 : 70))
        }
        let keys = played.map { (pitch: $0.note, start: from + ($0.start - latency) / secondsPerBeat,
                                 length: $0.duration / secondsPerBeat, velocity: $0.velocity) }
        var used = Set<Int>()
        for position in notes.indices.sorted(by: { notes[$0].start < notes[$1].start }) {
            let note = notes[position]
            let open = keys.indices.filter { !used.contains($0) && abs(keys[$0].start - note.start) <= Self.window }
            let exact = open.filter { keys[$0].pitch == note.pitch }
            // With comping, another key of the chord plays a left-hand note too.
            let near = exact.isEmpty ? open.filter { score.accepts(keys[$0].pitch, for: score.notes[note.index]) } : exact
            guard let best = near.min(by: { abs(keys[$0].start - note.start) < abs(keys[$1].start - note.start) }) else { continue }
            used.insert(best)
            notes[position].playedStart = keys[best].start
            notes[position].playedLength = keys[best].length
            notes[position].playedVelocity = keys[best].velocity
        }
        // Grace notes and trills are part of the music, not extra keys.
        let practice = ScorePractice(score: score, hand: hand, mode: .timed, from: from, to: to)
        extras = keys.indices.filter { !used.contains($0) && !practice.isExtra(keys[$0].pitch, atBeat: keys[$0].start) }
            .map { Extra(pitch: keys[$0].pitch, start: keys[$0].start, length: keys[$0].length, velocity: keys[$0].velocity) }
        self.notes = notes
        advice = []
        advice = Self.advise(self, score: score, hand: hand)
    }

    public private(set) var advice: [Advice]

    // MARK: Measures

    public var played: [Note] { notes.filter(\.isPlayed) }

    /// 1 when every note came right on its beat; a little off counts 0.6, further off 0.3.
    public var timing: Double {
        let offsets = played.compactMap(\.offset)
        guard !offsets.isEmpty else { return 0 }
        return offsets.reduce(0) { total, offset in
            total + (abs(offset) <= ScorePractice.perfectWindow ? 1 : abs(offset) <= 0.25 ? 0.6 : 0.3)
        } / Double(offsets.count)
    }

    /// The loudest and softest asked for, apart enough to be worth judging.
    private var expectedRange: Int {
        let values = played.map(\.expectedVelocity)
        return (values.max() ?? 0) - (values.min() ?? 0)
    }

    private func hairpins(in score: Score) -> [(hairpin: Score.Hairpin, notes: [Note])] {
        score.hairpins.compactMap { hairpin in
            let inside = played.filter { $0.staff == hairpin.staff && $0.start >= hairpin.from - 0.001 && $0.start <= hairpin.to + 0.001 }
            return inside.count >= 3 ? (hairpin, inside) : nil
        }
    }

    /// How well the loud and soft follow the score, 0 to 1, or nil when the passage has nothing to judge.
    public func dynamics(in score: Score) -> Double? {
        let notes = played
        guard notes.count >= 6 else { return nil }
        let wedges = hairpins(in: score)
        let range = expectedRange
        guard range >= 14 || !wedges.isEmpty else { return nil }
        var parts: [Double] = []
        if range >= 14 {
            let (soft, loud) = groups()
            let difference = mean(loud.compactMap(\.playedVelocity)) - mean(soft.compactMap(\.playedVelocity))
            parts.append(min(max(difference / max(6, Double(range) * 0.35), 0), 1))
            parts.append(max(Self.correlation(notes.map { Double($0.expectedVelocity) }, notes.compactMap { $0.playedVelocity.map(Double.init) }), 0))
        }
        if !wedges.isEmpty {
            parts.append(Double(wedges.filter { Self.follows($0.hairpin, $0.notes) }.count) / Double(wedges.count))
        }
        return parts.reduce(0, +) / Double(parts.count)
    }

    /// The softest and loudest thirds of what the score asks for.
    private func groups() -> (soft: [Note], loud: [Note]) {
        let values = played.map(\.expectedVelocity)
        guard let low = values.min(), let high = values.max() else { return ([], []) }
        let third = Double(high - low) * 0.34
        return (played.filter { Double($0.expectedVelocity) <= Double(low) + third },
                played.filter { Double($0.expectedVelocity) >= Double(high) - third })
    }

    /// True when the played loudness rises through a crescendo, or falls through a diminuendo.
    private static func follows(_ hairpin: Score.Hairpin, _ notes: [Note]) -> Bool {
        let points = notes.compactMap { note in note.playedVelocity.map { (note.start, Double($0)) } }
        let change = slope(points) * max(hairpin.to - hairpin.from, 1)
        return hairpin.isCrescendo ? change >= 4 : change <= -4
    }

    // MARK: Advice

    private static func advise(_ review: RunReview, score: Score, hand: Hand) -> [Advice] {
        var timing: [Advice] = []
        var loudness: [Advice] = []
        // Missed notes, where most of them are.
        let missed = Dictionary(grouping: review.notes.filter { !$0.isPlayed }) { score.bar(at: $0.start) }
        if let worst = missed.max(by: { ($0.value.count, -$0.key) < ($1.value.count, -$1.key) }), worst.value.count >= 2 {
            timing.append(.missed(bar: worst.key, count: worst.value.count))
        }
        // The bar most ahead of the beat, and the one most behind it.
        let byBar = Dictionary(grouping: review.played) { score.bar(at: $0.start) }
            .filter { $0.value.count >= 2 }
            .mapValues { notes in notes.compactMap(\.offset).reduce(0, +) / Double(notes.count) }
        if let early = byBar.min(by: { ($0.value, $0.key) < ($1.value, $1.key) }), early.value < -0.1 { timing.append(.early(bar: early.key)) }
        if let late = byBar.max(by: { ($0.value, -$0.key) < ($1.value, -$1.key) }), late.value > 0.1 { timing.append(.late(bar: late.key)) }
        // Long notes let go before their time.
        let short = review.played.filter { !$0.isStaccato && $0.length >= 1.5 && ($0.playedLength ?? $0.length) < $0.length * 0.6 }
        if short.count >= 2, let first = short.min(by: { $0.start < $1.start }) { timing.append(.shortHolds(bar: score.bar(at: first.start))) }

        if let dynamics = review.dynamics(in: score) {
            let velocities = review.played.compactMap(\.playedVelocity).map(Double.init)
            let range = review.expectedRange
            if range >= 14, deviation(velocities) < 3.5 {
                loudness.append(.flat)
            } else if range >= 14 {
                let (soft, loud) = review.groups()
                let difference = review.mean(loud.compactMap(\.playedVelocity)) - review.mean(soft.compactMap(\.playedVelocity))
                if difference < max(6, Double(range) * 0.35) * 0.5, let softFirst = soft.min(by: { $0.start < $1.start }),
                   let loudFirst = loud.min(by: { $0.start < $1.start }) {
                    loudness.append(.contrast(softBar: score.bar(at: softFirst.start), loudBar: score.bar(at: loudFirst.start)))
                }
            }
            if let wrong = review.hairpins(in: score).first(where: { !follows($0.hairpin, $0.notes) }) {
                loudness.append(.hairpin(fromBar: score.bar(at: wrong.hairpin.from), toBar: score.bar(at: max(wrong.hairpin.to - 0.01, wrong.hairpin.from)),
                                         isCrescendo: wrong.hairpin.isCrescendo))
            }
            if loudness.isEmpty, dynamics >= 0.75 { loudness.append(.goodDynamics) }
        }
        // The tune should sing over the accompaniment, unless the score says otherwise.
        if hand == .both, score.hasUpper, score.hasLower {
            let upper = review.played.filter { $0.staff == .upper }, lower = review.played.filter { $0.staff == .lower }
            if upper.count >= 3, lower.count >= 3,
               review.mean(upper.map(\.expectedVelocity)) >= review.mean(lower.map(\.expectedVelocity)),
               review.mean(lower.compactMap(\.playedVelocity)) > review.mean(upper.compactMap(\.playedVelocity)) + 4 {
                loudness.insert(.balance, at: 0)
            }
        }
        let all = timing + loudness
        return all.isEmpty && review.timing >= 0.85 ? [.steady] : all
    }

    // MARK: Small statistics

    private func mean(_ values: [Int]) -> Double {
        values.isEmpty ? 0 : Double(values.reduce(0, +)) / Double(values.count)
    }

    private static func deviation(_ values: [Double]) -> Double {
        guard values.count > 1 else { return 0 }
        let average = values.reduce(0, +) / Double(values.count)
        return (values.map { ($0 - average) * ($0 - average) }.reduce(0, +) / Double(values.count)).squareRoot()
    }

    static func correlation(_ a: [Double], _ b: [Double]) -> Double {
        guard a.count == b.count, a.count > 2 else { return 0 }
        let meanA = a.reduce(0, +) / Double(a.count), meanB = b.reduce(0, +) / Double(b.count)
        var top = 0.0, left = 0.0, right = 0.0
        for (x, y) in zip(a, b) {
            top += (x - meanA) * (y - meanB)
            left += (x - meanA) * (x - meanA)
            right += (y - meanB) * (y - meanB)
        }
        return left > 0 && right > 0 ? top / (left * right).squareRoot() : 0
    }

    /// Least-squares slope of y over x.
    static func slope(_ points: [(Double, Double)]) -> Double {
        guard points.count > 1 else { return 0 }
        let meanX = points.map(\.0).reduce(0, +) / Double(points.count)
        let meanY = points.map(\.1).reduce(0, +) / Double(points.count)
        let top = points.reduce(0) { $0 + ($1.0 - meanX) * ($1.1 - meanY) }
        let bottom = points.reduce(0) { $0 + ($1.0 - meanX) * ($1.0 - meanX) }
        return bottom > 0 ? top / bottom : 0
    }
}
