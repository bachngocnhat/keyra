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

extension MIDIFile {
    /// Reads the notes of a Standard MIDI File, merging all tracks except drums.
    public static func read(_ data: Data) throws -> [RecordedNote] {
        var reader = ByteReader(bytes: [UInt8](data))
        guard (try? reader.take(4)) == Array("MThd".utf8) else { throw MIDIReadError.notMIDI }
        let headerLength = try reader.number(4)
        let header = try reader.take(headerLength)
        guard header.count >= 6 else { throw MIDIReadError.damaged }
        let division = Int(header[4]) << 8 | Int(header[5])
        guard division & 0x8000 == 0, division > 0 else { throw MIDIReadError.unsupportedTiming }

        var tempos: [(tick: Int, microseconds: Int)] = [(0, 500_000)]
        var raw: [(note: Int, velocity: Int, start: Int, end: Int)] = []
        while !reader.isAtEnd {
            let kind = try reader.take(4)
            let chunk = try reader.take(try reader.number(4))
            if kind == Array("MTrk".utf8) { try readTrack(chunk, notes: &raw, tempos: &tempos) }
        }
        guard !raw.isEmpty else { throw MIDIReadError.empty }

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

    private static func readTrack(_ bytes: [UInt8], notes: inout [(note: Int, velocity: Int, start: Int, end: Int)],
                                  tempos: inout [(tick: Int, microseconds: Int)]) throws {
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
                    tempos.append((tick, Int(body[0]) << 16 | Int(body[1]) << 8 | Int(body[2])))
                }
            case 0xF0, 0xF7:
                _ = try reader.take(try reader.variableLength())
            case 0x80...0x9F, 0xA0...0xBF, 0xE0...0xEF:
                let body = try reader.take(2)
                let channel = Int(status & 0x0F)
                guard status < 0xA0, channel != 9 else { continue }
                let key = channel << 8 | Int(body[0])
                if let start = open.removeValue(forKey: key) {
                    notes.append((Int(body[0]), start.velocity, start.start, tick))
                }
                if status >= 0x90, body[1] > 0 { open[key] = (Int(body[1]), tick) }
            case 0xC0...0xDF:
                _ = try reader.take(1)
            default:
                throw MIDIReadError.damaged
            }
        }
        for (key, start) in open { notes.append((key & 0xFF, start.velocity, start.start, tick)) }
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
