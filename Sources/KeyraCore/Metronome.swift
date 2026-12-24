import Foundation

/// A practice metronome: beats split into smaller clicks, a tempo that climbs by itself, and bars left silent
/// at random so the player learns to keep the beat on their own.
public struct MetronomePlan: Equatable, Codable, Sendable {
    /// Clicks per beat: 1 beats only, 2 eighths, 3 triplets, 4 sixteenths.
    public var subdivision = 1
    public var beatsPerBar = 4
    public var bpm = 80.0
    /// Raises the tempo by `step` BPM every `everyBars` bars, up to `targetBPM`.
    public var speedsUp = false
    public var step = 4.0
    public var everyBars = 4
    public var targetBPM = 120.0
    /// Leaves some bars silent; the first bars always sound so the beat is set first.
    public var mutesBars = false
    /// Share of bars left silent, 0 to 1.
    public var muteShare = 0.25

    public static let subdivisions = [1, 2, 3, 4]
    /// Bars that always sound at the start, and after any silent bar the next one sounds again.
    public static let leadIn = 2

    public init() {}

    /// One click to sound, or to stay quiet in a silent bar.
    public struct Tick: Equatable, Sendable {
        /// From 0.
        public let bar: Int
        public let beat: Int
        /// 0 on the beat, then the smaller clicks.
        public let part: Int
        /// When the click comes, in seconds from the start.
        public let time: Double
        /// The tempo of this bar.
        public let bpm: Double
        public let isMuted: Bool

        public var isDownbeat: Bool { beat == 0 && part == 0 }
        public var isBeat: Bool { part == 0 }
    }

    /// The tempo of `bar`, counting from 0.
    public func bpm(inBar bar: Int) -> Double {
        guard speedsUp, everyBars > 0, step > 0 else { return bpm }
        let raised = bpm + Double(bar / everyBars) * step
        return targetBPM >= bpm ? min(raised, targetBPM) : bpm
    }

    /// Whether `bar` is silent, given whether the bar before it was. Decided by `random` so a test can fix it.
    public func isMuted(bar: Int, afterMuted: Bool, random: inout some RandomNumberGenerator) -> Bool {
        guard mutesBars, muteShare > 0, bar >= Self.leadIn, !afterMuted else { return false }
        return Double.random(in: 0..<1, using: &random) < muteShare
    }

    /// Which of the first `count` bars are silent.
    public func mutedBars(count: Int, random: inout some RandomNumberGenerator) -> Set<Int> {
        var muted: Set<Int> = []
        for bar in 0..<max(count, 0) where isMuted(bar: bar, afterMuted: muted.contains(bar - 1), random: &random) {
            muted.insert(bar)
        }
        return muted
    }

    /// The clicks of one bar, timed from `start` seconds.
    public func ticks(ofBar bar: Int, from start: Double, isMuted: Bool) -> [Tick] {
        var ticks: [Tick] = []
        let parts = max(subdivision, 1)
        let tempo = bpm(inBar: bar)
        let interval = 60 / tempo / Double(parts)
        var time = start
        for beat in 0..<max(beatsPerBar, 1) {
            for part in 0..<parts {
                ticks.append(Tick(bar: bar, beat: beat, part: part, time: time, bpm: tempo, isMuted: isMuted))
                time += interval
            }
        }
        return ticks
    }

    /// How long `bar` lasts, in seconds.
    public func length(ofBar bar: Int) -> Double { 60 / bpm(inBar: bar) * Double(max(beatsPerBar, 1)) }

    /// Every click of the first `bars` bars, in order.
    public func ticks(bars: Int, muted: Set<Int>) -> [Tick] {
        var ticks: [Tick] = []
        var time = 0.0
        for bar in 0..<max(bars, 0) {
            ticks += self.ticks(ofBar: bar, from: time, isMuted: muted.contains(bar))
            time += length(ofBar: bar)
        }
        return ticks
    }
}
