/// Where a key press came from.
public enum InputSource: Hashable, Sendable { case midi, mouse }

/// Keys held down, per source, so the same note held from the keyboard and the mouse is released correctly.
public struct HeldKeys: Equatable, Sendable {
    private var held: [InputSource: Set<Int>] = [:]

    public init() {}

    public var all: Set<Int> { held.values.reduce(into: []) { $0.formUnion($1) } }

    public func notes(from source: InputSource) -> Set<Int> { held[source] ?? [] }

    public func contains(_ note: Int, from source: InputSource) -> Bool { held[source]?.contains(note) == true }

    public mutating func press(_ note: Int, from source: InputSource) { held[source, default: []].insert(note) }

    /// Returns true when no source holds the note any more, so its sound should stop.
    @discardableResult
    public mutating func release(_ note: Int, from source: InputSource) -> Bool {
        let wasHeld = all.contains(note)
        held[source]?.remove(note)
        return wasHeld && !all.contains(note)
    }
}

/// Adds up practice time from key presses. Long pauses only count up to `maxGap`.
public struct PracticeTimer: Equatable, Sendable {
    public let maxGap: Double
    private var last: Double?

    public init(maxGap: Double = 10) { self.maxGap = maxGap }

    /// Seconds to add for a key pressed at `time`. The first press of a session adds nothing.
    public mutating func notePlayed(at time: Double) -> Double {
        defer { last = max(last ?? time, time) }
        guard let last else { return 0 }
        return min(max(time - last, 0), maxGap)
    }
}

public enum PlaybackSchedule {
    /// Note-on and note-off events in time order. At equal times offs come first, so repeated notes sound again.
    public static func events(for notes: [RecordedNote]) -> [(time: Double, event: NoteEvent)] {
        var events: [(time: Double, event: NoteEvent)] = []
        for note in notes {
            events.append((note.start, .on(note: note.note, velocity: note.velocity)))
            events.append((note.start + note.duration, .off(note: note.note)))
        }
        func order(_ event: NoteEvent) -> Int { if case .off = event { 0 } else { 1 } }
        return events.sorted { ($0.time, order($0.event)) < ($1.time, order($1.event)) }
    }
}

/// Who is keeping a note sounding.
public enum SoundSource: Hashable, Sendable { case keyboard, mouse, playback }

/// Decides when a sounding note may stop: only once nobody holds it any more.
/// Lets the keyboard, the mouse and playback share notes without cutting each other off.
public struct SoundHolders: Equatable, Sendable {
    private var holders: [Int: Set<SoundSource>] = [:]

    public init() {}

    public mutating func start(_ note: Int, by source: SoundSource) { holders[note, default: []].insert(source) }

    /// Returns true when the sound should stop: `source` held the note and nobody else does.
    public mutating func stop(_ note: Int, by source: SoundSource) -> Bool {
        guard holders[note]?.remove(source) != nil else { return false }
        if holders[note]?.isEmpty == true { holders[note] = nil }
        return holders[note] == nil
    }

    public func isHeld(_ note: Int) -> Bool { holders[note] != nil }
}

/// Keeps the last delays, in milliseconds, and summarises them.
public struct LatencyMeter: Equatable, Sendable {
    public let capacity: Int
    public private(set) var samples: [Double] = []

    public init(capacity: Int = 100) { self.capacity = capacity }

    public mutating func record(_ milliseconds: Double) {
        samples.append(milliseconds)
        if samples.count > capacity { samples.removeFirst(samples.count - capacity) }
    }

    /// The value below which `fraction` of the samples fall, nil before the first sample.
    public func percentile(_ fraction: Double) -> Double? {
        guard !samples.isEmpty else { return nil }
        let sorted = samples.sorted()
        return sorted[min(Int((Double(sorted.count - 1) * fraction).rounded()), sorted.count - 1)]
    }
}
