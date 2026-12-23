import Foundation

public struct RecordedNote: Codable, Equatable, Sendable {
    public var note: Int
    public var velocity: Int
    public var start: Double
    public var duration: Double

    public init(note: Int, velocity: Int, start: Double, duration: Double) {
        self.note = note; self.velocity = velocity; self.start = start; self.duration = duration
    }
}

public struct Take: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var date: Date
    public var notes: [RecordedNote]

    public init(id: UUID = UUID(), name: String, date: Date = Date(), notes: [RecordedNote]) {
        self.id = id; self.name = name; self.date = date; self.notes = notes
    }

    public var duration: Double { notes.map { $0.start + $0.duration }.max() ?? 0 }

    public func transposed(by semitones: Int) -> [RecordedNote] {
        notes.map { var note = $0; note.note = min(max(note.note + semitones, 0), 127); return note }
    }

    /// Moves note starts to the nearest sixteenth.
    public func quantized(bpm: Double) -> [RecordedNote] {
        let grid = 15 / bpm
        return notes.map { var note = $0; note.start = (note.start / grid).rounded() * grid; return note }
    }
}

/// Collects note events. With `keepLast` set it acts as an always-on idea journal.
public struct NoteRecorder: Sendable {
    private let keepLast: Double?
    private var finished: [RecordedNote] = []
    private var open: [Int: (velocity: Int, start: Double)] = [:]

    public init(keepLast: Double? = nil) { self.keepLast = keepLast }

    public mutating func handle(_ event: NoteEvent, at time: Double) {
        switch event {
        case let .on(note, velocity):
            close(note, at: time)
            open[note] = (velocity, time)
        case let .off(note):
            close(note, at: time)
        case .pedal:
            break
        }
        // Trim in batches: checking the oldest note is cheap, scanning every note on every key press is not.
        // `notes(at:)` filters by time anyway, so keeping a little extra is harmless.
        if let keepLast, let oldest = finished.first, oldest.start < time - keepLast - 30 {
            finished.removeAll { $0.start < time - keepLast }
        }
    }

    /// Everything played so far, timed from `origin`, or from the first note when it is nil.
    public func notes(at time: Double, origin: Double? = nil) -> [RecordedNote] {
        let cutoff = keepLast.map { time - $0 } ?? -.infinity
        let held = open.map {
            RecordedNote(note: $0.key, velocity: $0.value.velocity, start: $0.value.start, duration: time - $0.value.start)
        }
        let all = (finished + held).filter { $0.start >= cutoff }.sorted { ($0.start, $0.note) < ($1.start, $1.note) }
        guard let first = origin ?? all.first?.start else { return [] }
        return all.map { var note = $0; note.start -= first; return note }
    }

    private mutating func close(_ note: Int, at time: Double) {
        guard let start = open.removeValue(forKey: note) else { return }
        finished.append(RecordedNote(note: note, velocity: start.velocity, start: start.start,
                                     duration: max(time - start.start, 0.01)))
    }
}

public enum MIDIFile {
    /// Writes a single-track Standard MIDI File at 120 BPM, 480 ticks per beat.
    public static func data(for notes: [RecordedNote]) -> Data {
        let ticksPerSecond = 960.0
        var events: [(tick: Int, order: Int, bytes: [UInt8])] = []
        for note in notes {
            let start = Int((note.start * ticksPerSecond).rounded())
            let end = max(start + 1, Int(((note.start + note.duration) * ticksPerSecond).rounded()))
            let key = UInt8(clamping: min(max(note.note, 0), 127))
            events.append((start, 1, [0x90, key, UInt8(clamping: min(max(note.velocity, 1), 127))]))
            events.append((end, 0, [0x80, key, 0]))
        }
        // Note-offs go first at equal ticks so repeated notes are not cut short.
        events.sort { ($0.tick, $0.order) < ($1.tick, $1.order) }

        var track: [UInt8] = [0x00, 0xFF, 0x51, 0x03, 0x07, 0xA1, 0x20]
        var previous = 0
        for event in events {
            track += variableLength(event.tick - previous) + event.bytes
            previous = event.tick
        }
        track += [0x00, 0xFF, 0x2F, 0x00]

        let count = UInt32(track.count)
        let header: [UInt8] = Array("MThd".utf8) + [0, 0, 0, 6, 0, 0, 0, 1, 0x01, 0xE0]
        let length = [24, 16, 8, 0].map { UInt8((count >> UInt32($0)) & 0xFF) }
        return Data(header + Array("MTrk".utf8) + length + track)
    }

    static func variableLength(_ value: Int) -> [UInt8] {
        var bytes = [UInt8(value & 0x7F)]
        var rest = value >> 7
        while rest > 0 {
            bytes.insert(UInt8(rest & 0x7F) | 0x80, at: 0)
            rest >>= 7
        }
        return bytes
    }
}

/// Notes played from a moment on, with the sustain pedal holding released keys, for listening back.
public struct TakeRecorder: Sendable {
    public let start: Double
    private var notes: [RecordedNote] = []
    /// Index in `notes` of each key still sounding.
    private var sounding: [Int: Int] = [:]
    private var pedalDown = false
    /// Keys let go while the pedal holds them.
    private var sustained: Set<Int> = []

    public init(start: Double) { self.start = start }

    public mutating func handle(_ event: NoteEvent, at time: Double) {
        let at = max(time - start, 0)
        switch event {
        case let .on(note, velocity):
            close(note, at: at)
            sounding[note] = notes.count
            notes.append(RecordedNote(note: note, velocity: velocity, start: at, duration: 0))
        case let .off(note):
            if pedalDown { sustained.insert(note) } else { close(note, at: at) }
        case let .pedal(down):
            pedalDown = down
            if !down {
                for note in sustained { close(note, at: at) }
                sustained = []
            }
        }
    }

    /// Everything played, with keys still down ending at `time`.
    public func finished(at time: Double) -> [RecordedNote] {
        var copy = self
        for note in Array(copy.sounding.keys) { copy.close(note, at: max(time - start, 0)) }
        return copy.notes
    }

    private mutating func close(_ note: Int, at time: Double) {
        guard let index = sounding.removeValue(forKey: note) else { return }
        sustained.remove(note)
        notes[index].duration = max(time - notes[index].start, 0.05)
    }
}
