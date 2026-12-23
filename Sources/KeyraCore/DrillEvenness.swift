/// How evenly a finger exercise was played: steady time, even touch, and the tempo reached.
///
/// Wait mode never forces a tempo, so the time between steps, divided by each step's length,
/// shows how steady the player kept it on their own.
public struct DrillEvenness: Equatable, Sendable {
    /// What was heard at one step: when it started, how hard, and with which finger.
    public struct Onset: Equatable, Sendable {
        public let time: Double
        public let velocity: Int
        public let finger: Int?

        public init(time: Double, velocity: Int, finger: Int?) { self.time = time; self.velocity = velocity; self.finger = finger }
    }

    /// 0 to 1: how steady the beat was.
    public let timing: Double
    /// 0 to 1: how even the loudness was; nil when it cannot be told, for example with the mouse.
    public let touch: Double?
    /// The tempo held, in quarter-note beats per minute.
    public let tempo: Double
    /// How much faster the second half went than the first: 0.1 means 10% faster.
    public let drift: Double
    /// A finger that plays clearly softer than the others.
    public let weakFinger: Int?

    /// Steady enough to try a faster tempo next time.
    public var isEven: Bool { timing >= 0.8 && (touch ?? 1) >= 0.6 }

    /// `beats` holds each step's length; `onsets` what was heard at each step, nil where nothing was.
    /// Returns nil when there are too few steps to judge.
    public static func measure(beats: [Double], onsets: [Onset?]) -> DrillEvenness? {
        var ratios: [Double] = []
        for index in onsets.indices.dropLast() {
            guard let now = onsets[index], let next = onsets[index + 1], beats.indices.contains(index), beats[index] > 0 else { continue }
            let gap = next.time - now.time
            if gap > 0 { ratios.append(gap / beats[index]) }
        }
        guard ratios.count >= 6 else { return nil }
        func median(_ values: [Double]) -> Double {
            let sorted = values.sorted()
            return sorted.count % 2 == 1 ? sorted[sorted.count / 2] : (sorted[sorted.count / 2 - 1] + sorted[sorted.count / 2]) / 2
        }
        let beat = median(ratios)
        // A long stop counts as one big wobble, not as many.
        let wobble = ratios.map { min(abs($0 - beat) / beat, 1) }.reduce(0, +) / Double(ratios.count)
        let half = ratios.count / 2
        let drift = median(Array(ratios.prefix(half))) / median(Array(ratios.suffix(ratios.count - half))) - 1

        let heard = onsets.compactMap { $0 }
        let velocities = heard.map { Double($0.velocity) }
        let mean = velocities.reduce(0, +) / Double(velocities.count)
        let spread = (velocities.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(velocities.count)).squareRoot()
        // Identical loudness means it came from the mouse or the computer keyboard.
        let touch: Double? = spread < 0.5 || mean <= 0 ? nil : max(0, 1 - spread / mean * 3)

        var weakFinger: Int?
        if touch != nil {
            var byFinger: [Int: [Double]] = [:]
            for onset in heard { if let finger = onset.finger { byFinger[finger, default: []].append(Double(onset.velocity)) } }
            let averages = byFinger.filter { $0.value.count >= 3 }.mapValues { $0.reduce(0, +) / Double($0.count) }
            if let softest = averages.min(by: { $0.value < $1.value }), averages.count >= 2, softest.value < mean * 0.85 {
                weakFinger = softest.key
            }
        }
        return DrillEvenness(timing: max(0, 1 - wobble * 2.5), touch: touch, tempo: 60 / beat, drift: drift, weakFinger: weakFinger)
    }

    /// The next tempo to aim for: a little above the best even one, on a multiple of 5.
    public static func goal(best: Int?, measured: Double?) -> Int? {
        guard let start = best.map(Double.init) ?? measured else { return nil }
        return min(Int((start / 5).rounded(.down)) * 5 + 5, 200)
    }
}

extension Piece {
    /// The same exercise in another key, fingers unchanged.
    public func transposed(by semitones: Int) -> Piece {
        guard semitones != 0 else { return self }
        return Piece(id: id, title: title, detail: detail,
                     steps: steps.map { Step($0.notes.map { $0 + semitones }, fingers: $0.fingers, beats: $0.beats) })
    }
}
