/// A short piece written out as on paper: bars, note lengths, rests, fingers, ties, slurs, dynamics and lyrics.
///
/// Each hand is written as text, one token per note, `|` between bars:
/// `c4q'1 d4q'2 e4h'3 | rq g4q.( f4e) e4h~ | e4w p`
/// - pitch `c4`, `f#3`, `bb4` (middle C is `c4`), or `r` for a rest; several pitches joined by `+` sound together
/// - length `w` whole, `h` half, `q` quarter, `e` eighth, with `.` for a dotted note
/// - then any of: `'3` finger (one digit per pitch in a chord), `~` tied to the next note, `!` staccato,
///   `(` slur starts, `)` slur ends
/// - a dynamic on its own (`pp p mp mf f ff`) applies to the note after it
public struct Score: Identifiable, Equatable, Sendable {
    public enum Staff: Int, Sendable { case upper, lower }

    public struct Note: Equatable, Sendable {
        /// nil for a rest.
        public let pitch: Int?
        /// In beats from the start of the piece.
        public let start: Double
        public let length: Double
        public let staff: Staff
        public let finger: Int?
        public let isDotted: Bool
        public let tiedToNext: Bool
        /// Continues the sound of the tied note before it, so it is not played again.
        public internal(set) var isTiedFromPrevious = false
        public let isStaccato: Bool

        public var isRest: Bool { pitch == nil }
        /// Length without the dot: 4, 2, 1 or 0.5, which decides how the note is drawn.
        public var baseLength: Double { isDotted ? length / 1.5 : length }
    }

    public struct Mark: Equatable, Sendable {
        public let start: Double
        public let staff: Staff
        public let text: String
    }

    public struct Slur: Equatable, Sendable {
        public let staff: Staff
        public let from: Double
        public let to: Double
    }

    public enum ParseError: Error, Equatable, CustomStringConvertible {
        case badToken(String)
        case barLength(staff: Staff, bar: Int, beats: Double)
        case partsDiffer

        public var description: String {
            switch self {
            case let .badToken(token): "cannot read “\(token)”"
            case let .barLength(staff, bar, beats): "\(staff) staff, bar \(bar) has \(beats) beats"
            case .partsDiffer: "the hands have different lengths"
            }
        }
    }

    public let id: String
    public let title: String
    public let detail: String
    public let beatsPerBar: Int
    /// The tempo to aim for.
    public let bpm: Double
    public private(set) var notes: [Note] = []
    public private(set) var marks: [Mark] = []
    public private(set) var slurs: [Slur] = []
    /// Syllables under the upper staff, by beat.
    public private(set) var lyrics: [Double: String] = [:]
    /// Played by the app alongside the learner, like a teacher's part; never graded.
    public private(set) var teacher: [Note] = []
    public let bars: Int

    public init(id: String, title: String, detail: String = "", beats: Int = 4, bpm: Double = 80,
                upper: String? = nil, lower: String? = nil, lyrics: String? = nil, teacher: String? = nil) throws {
        self.id = id
        self.title = title
        self.detail = detail
        beatsPerBar = beats
        self.bpm = bpm
        var length: Double?
        for (staff, text) in [(Staff.upper, upper), (.lower, lower)] {
            guard let text else { continue }
            let part = try Self.parse(text, staff: staff, beatsPerBar: Double(beats))
            if let length, length != part.length { throw ParseError.partsDiffer }
            length = part.length
            notes += part.notes
            marks += part.marks
            slurs += part.slurs
        }
        if let teacher {
            let part = try Self.parse(teacher, staff: .lower, beatsPerBar: Double(beats))
            self.teacher = part.notes
        }
        bars = Int(((length ?? 0) / Double(beats)).rounded())
        notes.sort { ($0.start, $0.staff.rawValue, $0.pitch ?? 0) < ($1.start, $1.staff.rawValue, $1.pitch ?? 0) }
        if let lyrics {
            let onsets = notes.filter { $0.staff == .upper && !$0.isRest && !$0.isTiedFromPrevious }.map(\.start)
            let unique = onsets.reduce(into: [Double]()) { if $0.last != $1 { $0.append($1) } }
            for (onset, syllable) in zip(unique, lyrics.split(separator: " ")) where syllable != "_" {
                self.lyrics[onset] = String(syllable)
            }
        }
    }

    public var hasUpper: Bool { notes.contains { $0.staff == .upper } }
    public var hasLower: Bool { notes.contains { $0.staff == .lower } }
    public var length: Double { Double(bars * beatsPerBar) }
    public var pitches: [Int] { notes.compactMap(\.pitch) }

    /// The notes to play for `hand`: the upper staff is the right hand, the lower the left.
    public func includes(_ note: Note, hand: Hand) -> Bool {
        switch hand {
        case .both: true
        case .right: note.staff == .upper
        case .left: note.staff == .lower
        }
    }

    /// What the app plays while someone practises `hand`: the other hand and the teacher's part.
    public func accompaniment(bpm: Double, for hand: Hand) -> [RecordedNote] {
        recorded(bpm: bpm, withTeacher: true) { !includes($0, hand: hand) }
    }

    /// For listening: every sounding note, ties joined, at `bpm`.
    public func recorded(bpm: Double, hand: Hand = .both, withTeacher: Bool = true) -> [RecordedNote] {
        recorded(bpm: bpm, withTeacher: withTeacher) { includes($0, hand: hand) }
    }

    private func recorded(bpm: Double, withTeacher: Bool, keep: (Note) -> Bool) -> [RecordedNote] {
        let beat = 60 / bpm
        func sounds(_ list: [Note]) -> [RecordedNote] {
            list.indices.compactMap { index -> RecordedNote? in
                let note = list[index]
                guard let pitch = note.pitch, !note.isTiedFromPrevious else { return nil }
                var length = note.length
                var next = index
                while list[next].tiedToNext, let following = list[(next + 1)...].firstIndex(where: {
                    $0.staff == note.staff && $0.pitch == pitch && $0.isTiedFromPrevious
                }) {
                    length += list[following].length
                    next = following
                }
                let held = note.isStaccato ? 0.45 : 0.95
                return RecordedNote(note: pitch, velocity: note.staff == .upper ? 84 : 70, start: note.start * beat,
                                    duration: length * beat * held)
            }
        }
        return sounds(notes.filter(keep)) + (withTeacher ? sounds(teacher).map {
            var quiet = $0
            quiet.velocity = 58
            return quiet
        } : [])
    }

    // MARK: Reading the text

    private struct Part {
        var notes: [Note] = []
        var marks: [Mark] = []
        var slurs: [Slur] = []
        var length = 0.0
    }

    private static let dynamics: Set<String> = ["pp", "p", "mp", "mf", "f", "ff"]

    private static func parse(_ text: String, staff: Staff, beatsPerBar: Double) throws -> Part {
        var part = Part()
        var time = 0.0
        var barStart = 0.0
        var bar = 1
        var pendingMark: String?
        var slurFrom: Double?
        var tiedPitches: Set<Int> = []
        func closeBar() throws {
            let beats = time - barStart
            guard abs(beats - beatsPerBar) < 0.001 else { throw ParseError.barLength(staff: staff, bar: bar, beats: beats) }
            barStart = time
            bar += 1
        }
        for token in text.split(whereSeparator: \.isWhitespace).map(String.init) {
            if token == "|" {
                try closeBar()
                continue
            }
            if dynamics.contains(token) {
                pendingMark = token
                continue
            }
            let parsed = try parseNote(token)
            if let mark = pendingMark {
                part.marks.append(Mark(start: time, staff: staff, text: mark))
                pendingMark = nil
            }
            if parsed.opensSlur { slurFrom = time }
            if parsed.closesSlur, let from = slurFrom {
                part.slurs.append(Slur(staff: staff, from: from, to: time))
                slurFrom = nil
            }
            let pitches: [Int?] = parsed.pitches.isEmpty ? [nil] : parsed.pitches
            var nowTied: Set<Int> = []
            for (index, pitch) in pitches.enumerated() {
                var note = Note(pitch: pitch, start: time, length: parsed.length, staff: staff,
                                finger: parsed.fingers[safe: index], isDotted: parsed.isDotted,
                                tiedToNext: parsed.isTied, isStaccato: parsed.isStaccato)
                if let pitch {
                    note.isTiedFromPrevious = tiedPitches.contains(pitch)
                    if parsed.isTied { nowTied.insert(pitch) }
                }
                part.notes.append(note)
            }
            tiedPitches = nowTied
            time += parsed.length
        }
        // The last bar may end without a bar line.
        if time > barStart + 0.001 { try closeBar() }
        part.length = time
        return part
    }

    private struct Token {
        var pitches: [Int] = []
        var length = 0.0
        var isDotted = false
        var fingers: [Int] = []
        var isTied = false
        var isStaccato = false
        var opensSlur = false
        var closesSlur = false
    }

    private static func parseNote(_ token: String) throws -> Token {
        var result = Token()
        var rest = Substring(token)
        if rest.first == "(" {
            result.opensSlur = true
            rest = rest.dropFirst()
        }
        // Pitches, or `r`.
        if rest.first == "r" {
            rest = rest.dropFirst()
        } else {
            while true {
                guard let (pitch, after) = parsePitch(rest) else { throw ParseError.badToken(token) }
                result.pitches.append(pitch)
                rest = after
                guard rest.first == "+" else { break }
                rest = rest.dropFirst()
            }
        }
        let lengths: [Character: Double] = ["w": 4, "h": 2, "q": 1, "e": 0.5]
        guard let letter = rest.first, let length = lengths[letter] else { throw ParseError.badToken(token) }
        result.length = length
        rest = rest.dropFirst()
        if rest.first == "." {
            result.isDotted = true
            result.length *= 1.5
            rest = rest.dropFirst()
        }
        while let character = rest.first {
            rest = rest.dropFirst()
            switch character {
            case "'":
                let digits = rest.prefix { $0.isNumber }
                result.fingers = digits.compactMap { Int(String($0)) }
                rest = rest.dropFirst(digits.count)
                guard !result.fingers.isEmpty else { throw ParseError.badToken(token) }
            case "~": result.isTied = true
            case "!": result.isStaccato = true
            case "(": result.opensSlur = true
            case ")": result.closesSlur = true
            default: throw ParseError.badToken(token)
            }
        }
        return result
    }

    /// `c4` → 60, `f#3` → 54, `bb4` → 70.
    private static func parsePitch(_ text: Substring) -> (Int, Substring)? {
        let steps: [Character: Int] = ["c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11]
        guard let letter = text.first, let step = steps[letter] else { return nil }
        var rest = text.dropFirst()
        var shift = 0
        if rest.first == "#" { shift = 1; rest = rest.dropFirst() } else if rest.first == "b", rest.dropFirst().first?.isNumber == true {
            shift = -1
            rest = rest.dropFirst()
        }
        guard let digit = rest.first, let octave = Int(String(digit)) else { return nil }
        return ((octave + 1) * 12 + step + shift, rest.dropFirst())
    }
}

extension Array {
    public subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
