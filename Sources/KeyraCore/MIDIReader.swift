import Foundation

public enum MIDIReadError: LocalizedError {
    case notMIDI, unsupportedTiming, damaged, empty

    public var errorDescription: String? {
        switch self {
        case .notMIDI: return L("Đây không phải file MIDI.")
        case .unsupportedTiming: return L("File dùng kiểu thời gian SMPTE, app chưa hỗ trợ.")
        case .damaged: return L("File MIDI bị hỏng hoặc thiếu dữ liệu.")
        case .empty: return L("File không có nốt nào.")
        }
    }
}

/// A note of a MIDI file in ticks, with the track and channel it came from.
private struct RawNote {
    let note: Int
    let velocity: Int
    let start: Int
    let end: Int
    /// Track and channel together: one part of the music.
    let part: Int
}

private struct RawFile {
    let division: Int
    var tempos: [(tick: Int, microseconds: Int)] = [(0, 500_000)]
    /// Time signatures as numerator and the power of two of the denominator.
    var meters: [(tick: Int, top: Int, power: Int)] = []
    var notes: [RawNote] = []
}

/// A MIDI file read in beats, with its hands told apart by track where it has them.
public struct MIDISong: Sendable {
    public struct Note: Equatable, Sendable {
        public let note: Int
        public let velocity: Int
        /// In quarter-note beats from the start of the file.
        public let start: Double
        public let length: Double
        /// 0 right hand, 1 left hand, 2 other parts the app plays along.
        public let role: Int
    }

    public let notes: [Note]
    /// The first tempo in the file, in quarter notes a minute.
    public let bpm: Double
    /// Quarter notes in a bar, from the first time signature, 4 if none.
    public let beatsPerBar: Double
    /// True when the hands came from separate tracks or channels rather than a split at middle C.
    public let handsFromTracks: Bool
}

extension MIDIFile {
    private static func readRaw(_ data: Data) throws -> RawFile {
        var reader = ByteReader(bytes: [UInt8](data))
        guard (try? reader.take(4)) == Array("MThd".utf8) else { throw MIDIReadError.notMIDI }
        let headerLength = try reader.number(4)
        let header = try reader.take(headerLength)
        guard header.count >= 6 else { throw MIDIReadError.damaged }
        let division = Int(header[4]) << 8 | Int(header[5])
        guard division & 0x8000 == 0, division > 0 else { throw MIDIReadError.unsupportedTiming }
        var file = RawFile(division: division)
        var track = 0
        while !reader.isAtEnd {
            let kind = try reader.take(4)
            let chunk = try reader.take(try reader.number(4))
            if kind == Array("MTrk".utf8) {
                try readTrack(chunk, index: track, file: &file)
                track += 1
            }
        }
        guard !file.notes.isEmpty else { throw MIDIReadError.empty }
        return file
    }

    /// Reads a Standard MIDI File in beats. Where the music sits in two or more tracks (or channels), the part
    /// with the highest notes on average is the right hand and the next the left; any others are played along.
    /// With a single part, notes from middle C up go to the right hand.
    public static func readSong(_ data: Data) throws -> MIDISong {
        let file = try readRaw(data)
        let tempo = file.tempos.sorted { $0.tick < $1.tick }.last { $0.tick <= (file.notes.map(\.start).min() ?? 0) } ?? file.tempos[0]
        let bpm = 60_000_000 / Double(max(tempo.microseconds, 1))
        let meter = file.meters.sorted { $0.tick < $1.tick }.first
        let beatsPerBar = meter.map { Double($0.top) * 4 / pow(2, Double($0.power)) } ?? 4
        var parts: [(part: Int, average: Double)] = []
        for (part, notes) in Dictionary(grouping: file.notes, by: \.part) {
            let total = notes.reduce(0) { $0 + $1.note }
            parts.append((part, Double(total) / Double(notes.count)))
        }
        parts.sort { $0.average > $1.average }
        var roles: [Int: Int] = [:]
        if parts.count >= 2 {
            for (rank, part) in parts.enumerated() { roles[part.part] = min(rank, 2) }
        }
        let division = Double(file.division)
        let notes = file.notes.map { raw in
            MIDISong.Note(note: raw.note, velocity: raw.velocity, start: Double(raw.start) / division,
                          length: max(Double(raw.end - raw.start) / division, 0.05),
                          role: roles[raw.part] ?? (raw.note >= 60 ? 0 : 1))
        }.sorted { ($0.start, $0.note) < ($1.start, $1.note) }
        return MIDISong(notes: notes, bpm: (bpm * 10).rounded() / 10, beatsPerBar: max(beatsPerBar, 0.5), handsFromTracks: parts.count >= 2)
    }

    /// Reads the notes of a Standard MIDI File in seconds, merging all tracks except drums.
    public static func read(_ data: Data) throws -> [RecordedNote] {
        let file = try readRaw(data)
        var tempos = file.tempos
        let division = file.division
        let raw = file.notes

        // Turn the tempo changes into (tick, seconds) anchors.
        tempos.sort { $0.tick < $1.tick }
        var anchors: [(tick: Int, seconds: Double, perTick: Double)] = []
        for tempo in tempos {
            let seconds = anchors.last.map { $0.seconds + Double(tempo.tick - $0.tick) * $0.perTick } ?? 0
            anchors.append((tempo.tick, seconds, Double(tempo.microseconds) / 1_000_000 / Double(division)))
        }
        func seconds(_ tick: Int) -> Double {
            let anchor = anchors.last { $0.tick <= tick } ?? anchors[0]
            return anchor.seconds + Double(tick - anchor.tick) * anchor.perTick
        }
        let notes = raw.map {
            RecordedNote(note: $0.note, velocity: $0.velocity, start: seconds($0.start),
                         duration: max(seconds($0.end) - seconds($0.start), 0.02))
        }.sorted { ($0.start, $0.note) < ($1.start, $1.note) }
        let first = notes[0].start
        return notes.map { var note = $0; note.start -= first; return note }
    }

    private static func readTrack(_ bytes: [UInt8], index: Int, file: inout RawFile) throws {
        var reader = ByteReader(bytes: bytes)
        var tick = 0
        var status: UInt8 = 0
        var open: [Int: (velocity: Int, start: Int)] = [:]
        while !reader.isAtEnd {
            tick += try reader.variableLength()
            if try reader.peek() & 0x80 != 0 { status = try reader.take(1)[0] }
            switch status {
            case 0xFF:
                let type = try reader.take(1)[0]
                let body = try reader.take(try reader.variableLength())
                if type == 0x51, body.count == 3 {
                    file.tempos.append((tick, Int(body[0]) << 16 | Int(body[1]) << 8 | Int(body[2])))
                }
                if type == 0x58, body.count >= 2, body[0] > 0, body[1] < 7 {
                    file.meters.append((tick, Int(body[0]), Int(body[1])))
                }
            case 0xF0, 0xF7:
                _ = try reader.take(try reader.variableLength())
            case 0x80...0x9F, 0xA0...0xBF, 0xE0...0xEF:
                let body = try reader.take(2)
                let channel = Int(status & 0x0F)
                guard status < 0xA0, channel != 9 else { continue }
                let key = channel << 8 | Int(body[0])
                if let start = open.removeValue(forKey: key) {
                    file.notes.append(RawNote(note: Int(body[0]), velocity: start.velocity, start: start.start, end: tick,
                                              part: index << 4 | channel))
                }
                if status >= 0x90, body[1] > 0 { open[key] = (Int(body[1]), tick) }
            case 0xC0...0xDF:
                _ = try reader.take(1)
            default:
                throw MIDIReadError.damaged
            }
        }
        for (key, start) in open {
            file.notes.append(RawNote(note: key & 0xFF, velocity: start.velocity, start: start.start, end: tick, part: index << 4 | key >> 8))
        }
    }
}

private struct ByteReader {
    let bytes: [UInt8]
    var position = 0

    init(bytes: [UInt8]) { self.bytes = bytes }

    var isAtEnd: Bool { position >= bytes.count }

    func peek() throws -> UInt8 {
        guard !isAtEnd else { throw MIDIReadError.damaged }
        return bytes[position]
    }

    mutating func take(_ count: Int) throws -> [UInt8] {
        guard count >= 0, count <= bytes.count - position else { throw MIDIReadError.damaged }
        defer { position += count }
        return Array(bytes[position..<(position + count)])
    }

    mutating func number(_ count: Int) throws -> Int { try take(count).reduce(0) { $0 << 8 | Int($1) } }

    mutating func variableLength() throws -> Int {
        var value = 0
        for _ in 0..<4 {
            let byte = try take(1)[0]
            value = value << 7 | Int(byte & 0x7F)
            if byte & 0x80 == 0 { return value }
        }
        throw MIDIReadError.damaged
    }
}
