import Foundation

/// The practice log for one piece: every try, and which bars gave trouble, so the app can say
/// things like “you rush in bar 3” the way a teacher writes in a pupil's notebook.
public struct PieceLog: Codable, Equatable, Sendable {
    /// What happened in one bar during one try.
    public struct BarLog: Codable, Equatable, Sendable {
        public var wrong = 0
        public var missed = 0
        public var early = 0
        public var late = 0

        public init(wrong: Int = 0, missed: Int = 0, early: Int = 0, late: Int = 0) {
            self.wrong = wrong; self.missed = missed; self.early = early; self.late = late
        }

        var mistakes: Int { wrong + missed }
    }

    public struct Attempt: Codable, Equatable, Sendable {
        public var date: Date
        public var mode: String
        public var hand: String
        /// Share of the tempo asked for.
        public var tempo: Double
        public var accuracy: Double
        public var timing: Double
        public var stars: Int
        /// True when only some bars were played.
        public var isSection: Bool
        /// By bar index from 0.
        public var bars: [Int: BarLog]
        /// From the run review of a timed try: how close to the beat the notes came, 0 to 1.
        public var steadiness: Double?
        /// From the run review: how well the loud and soft followed the score, 0 to 1, when there was any to judge.
        public var dynamics: Double?
    }

    public static let keptAttempts = 40
    /// Advice looks at this many of the latest tries.
    public static let recent = 5

    public private(set) var attempts: [Attempt] = []

    public init() {}

    /// A press this far from the beat counts as early or late.
    public static let looseness = 0.15

    public mutating func record(_ practice: ScorePractice, score: Score, tempo: Double, hand: Hand,
                                isSection: Bool, stars: Int, review: RunReview? = nil, on date: Date = Date()) {
        guard !practice.targets.isEmpty else { return }
        var bars: [Int: BarLog] = [:]
        for target in practice.targets {
            let bar = score.bar(at: target.start)
            switch practice.grades[target.index] {
            case .missed?, nil:
                if practice.mode.isTimed { bars[bar, default: BarLog()].missed += 1 }
            default:
                guard let offset = practice.offsets[target.index] else { break }
                if offset < -Self.looseness { bars[bar, default: BarLog()].early += 1 }
                if offset > Self.looseness { bars[bar, default: BarLog()].late += 1 }
            }
        }
        for beat in practice.slips where beat >= 0 && beat < score.length {
            bars[score.bar(at: beat), default: BarLog()].wrong += 1
        }
        attempts.append(Attempt(date: date, mode: practice.mode.rawValue, hand: hand.rawValue, tempo: tempo,
                                accuracy: practice.accuracy, timing: practice.timing, stars: stars,
                                isSection: isSection, bars: bars,
                                steadiness: review.flatMap { $0.played.isEmpty ? nil : $0.timing },
                                dynamics: review?.dynamics(in: score)))
        if attempts.count > Self.keptAttempts { attempts.removeFirst(attempts.count - Self.keptAttempts) }
    }

    public enum Advice: Equatable, Sendable {
        /// Most wrong or missed notes are in this bar.
        case troubleBar(Int, mistakes: Int)
        case rushes(bar: Int)
        case drags(bar: Int)
        /// Accuracy in time went up from one value to the other over the latest tries.
        case improving(from: Double, to: Double)
        /// Recent tries in time were clean.
        case steady
    }

    private var latest: ArraySlice<Attempt> { attempts.suffix(Self.recent) }

    /// Bars with trouble lately, worst first, by index from 0.
    public var troubleBars: [Int] {
        var totals: [Int: Int] = [:]
        for attempt in latest { for (bar, log) in attempt.bars { totals[bar, default: 0] += log.mistakes } }
        return totals.filter { $0.value >= 3 }.sorted { ($0.value, -$0.key) > ($1.value, -$1.key) }.map(\.key)
    }

    /// Up to three short notes, the most useful first.
    public var advice: [Advice] {
        var result: [Advice] = []
        var totals: [Int: BarLog] = [:]
        for attempt in latest {
            for (bar, log) in attempt.bars {
                totals[bar, default: BarLog()].wrong += log.wrong
                totals[bar, default: BarLog()].missed += log.missed
                totals[bar, default: BarLog()].early += log.early
                totals[bar, default: BarLog()].late += log.late
            }
        }
        if let bar = troubleBars.first, let log = totals[bar] { result.append(.troubleBar(bar, mistakes: log.mistakes)) }
        let early = totals.values.reduce(0) { $0 + $1.early }, late = totals.values.reduce(0) { $0 + $1.late }
        if early >= 4, early >= late * 2, let bar = totals.max(by: { ($0.value.early, -$0.key) < ($1.value.early, -$1.key) })?.key {
            result.append(.rushes(bar: bar))
        } else if late >= 4, late >= early * 2, let bar = totals.max(by: { ($0.value.late, -$0.key) < ($1.value.late, -$1.key) })?.key {
            result.append(.drags(bar: bar))
        }
        let timed = attempts.filter { $0.mode != ScorePractice.Mode.wait.rawValue }.suffix(Self.recent)
        if timed.count >= 3, let first = timed.first, let last = timed.last, last.accuracy - first.accuracy >= 0.1 {
            result.append(.improving(from: first.accuracy, to: last.accuracy))
        } else if result.isEmpty, timed.count >= 2, timed.suffix(2).allSatisfy({ $0.accuracy >= 0.95 }) {
            result.append(.steady)
        }
        return Array(result.prefix(3))
    }
}

extension Score {
    /// The number printed for a bar: an upbeat bar is bar 0.
    public func barNumber(_ index: Int) -> Int { hasPickup ? index : index + 1 }
}
