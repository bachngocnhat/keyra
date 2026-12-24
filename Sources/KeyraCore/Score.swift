/// A short piece written out as on paper: bars, note lengths, rests, fingers, ties, slurs, dynamics and lyrics.
///
/// Each hand is written as text, one token per note, `|` between bars:
/// `c4q'1 d4q'2 e4h'3 | rq g4q.( f4e) e4h~ | e4w p`
/// - pitch `c4`, `f#3`, `bb4` (middle C is `c4`), or `r` for a rest; several pitches joined by `+` sound together
/// - length `w` whole, `h` half, `q` quarter, `e` eighth, with `.` for a dotted note
/// - then any of: `'3` finger (one digit per pitch in a chord), `~` tied to the next note, `!` staccato,
///   `^` accent, `(` slur starts, `)` slur ends
/// - a dynamic on its own (`pp p mp mf f ff`) applies to the note after it
/// - `<` or `>` on its own starts a crescendo or diminuendo at the next note; `/`, the next dynamic or the end closes it
/// - `ped` on its own presses the sustain pedal at the next note; `*` lets it up at the next note (or the end),
///   so `* ped` changes the pedal
/// - `3[` and `]` on their own make the notes between them a triplet: three in the time of two
///   (`3[ c4e d4e e4e ]` fills one beat)
/// - `{d5}` on its own is a grace note, struck quickly just before the next note; `{c5,d5}` are two.
///   Grace notes take no time in the bar and are never graded
/// - `@tr` after a note adds a trill, `@m` a mordent (the note, the one above, and back); only the main note is graded
/// - `@x` after a note draws it on the other staff while it stays in its own hand, for hands crossing
/// - `$C`, `$Am`, `$G7`, `$C/E` on its own prints a chord symbol above the music at the next note
///
/// With `comping`, the left hand reads the chord symbols: the written left-hand notes are only a suggestion,
/// and any note of the chord in force counts, as long as the rhythm is kept.
///
/// `upper2` and `lower2` add a second voice on a staff, with stems down, while the first voice's stems go up.
/// Both voices must fill the same bars.
///
/// `key` is the key signature: sharps above zero, flats below. Pitches are always written as they sound
/// (`f#4` in G major), and the drawing leaves out what the key signature already says.
/// `pickup` is the length of an upbeat bar before the first full bar; the last bar may then be short by as much.
/// `meter` sets a time signature other than `beats`/4, such as 6/8; lengths are still counted in quarter notes.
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
        /// Played a little louder, marked `>`.
        public let isAccented: Bool
        /// Line or space counted in letter names, C0 = 7: tells F♯ from G♭. nil for a rest.
        public let step: Int?
        /// -1 flat, 0 natural, 1 sharp, as spelled.
        public let alter: Int
        /// 3 for a note of a triplet.
        public var tuplet: Int?
        /// 0 when the staff has one voice; 1 (stems up) or 2 (stems down) when it has two.
        public var voice = 0
        public var ornament: Ornament?
        /// Set when the note is drawn on the other staff, as when the left hand crosses over the right.
        public var shownStaff: Staff?
        /// The staff the note is drawn on.
        public var drawnStaff: Staff { shownStaff ?? staff }

        public init(pitch: Int?, start: Double, length: Double, staff: Staff, finger: Int? = nil, isDotted: Bool = false,
                    tiedToNext: Bool = false, isTiedFromPrevious: Bool = false, isStaccato: Bool = false,
                    isAccented: Bool = false, step: Int? = nil, alter: Int? = nil, tuplet: Int? = nil, voice: Int = 0,
                    ornament: Ornament? = nil) {
            self.tuplet = tuplet
            self.voice = voice
            self.ornament = ornament
            self.pitch = pitch
            self.start = start
            self.length = length
            self.staff = staff
            self.finger = finger
            self.isDotted = isDotted
            self.tiedToNext = tiedToNext
            self.isTiedFromPrevious = isTiedFromPrevious
            self.isStaccato = isStaccato
            self.isAccented = isAccented
            if let pitch, step == nil {
                // Spelled with sharps unless told otherwise.
                let letters = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6]
                self.step = (pitch / 12) * 7 + letters[pitch % 12]
                self.alter = alter ?? ([1, 3, 6, 8, 10].contains(pitch % 12) ? 1 : 0)
            } else {
                self.step = step
                self.alter = alter ?? 0
            }
        }

        public var isRest: Bool { pitch == nil }
        /// Length as written, without the dot or the triplet: 4, 2, 1, 0.5 or 0.25, which decides how the note is drawn.
        public var baseLength: Double {
            let written = tuplet == 3 ? length * 1.5 : length
            return ((isDotted ? written / 1.5 : written) * 16).rounded() / 16
        }
    }

    public enum Ornament: String, Equatable, Sendable {
        case trill, mordent
    }

    /// A small note struck just before a main note.
    public struct Grace: Equatable, Sendable {
        public let pitch: Int
        /// The main note's start; graces are played just before it.
        public let start: Double
        public let staff: Staff
        public let voice: Int
        /// Line or space and accidental, as for `Note`.
        public let step: Int
        public let alter: Int
        /// Which grace before the same note, from 0; the last one is closest to it.
        public let order: Int

        public init(pitch: Int, start: Double, staff: Staff, voice: Int = 0, step: Int, alter: Int, order: Int = 0) {
            self.pitch = pitch; self.start = start; self.staff = staff; self.voice = voice; self.step = step; self.alter = alter; self.order = order
        }
    }

    /// Notes played three in the time of two, drawn with a 3 over them.
    public struct Tuplet: Equatable, Sendable {
        public let staff: Staff
        public let voice: Int
        public let from: Double
        public let to: Double
        public let number: Int

        public init(staff: Staff, voice: Int = 0, from: Double, to: Double, number: Int = 3) {
            self.staff = staff; self.voice = voice; self.from = from; self.to = to; self.number = number
        }
    }

    public struct Mark: Equatable, Sendable {
        public let start: Double
        public let staff: Staff
        public let text: String

        public init(start: Double, staff: Staff, text: String) { self.start = start; self.staff = staff; self.text = text }
    }

    public struct Slur: Equatable, Sendable {
        public let staff: Staff
        public let from: Double
        public let to: Double

        public init(staff: Staff, from: Double, to: Double) { self.staff = staff; self.from = from; self.to = to }
    }

    /// A crescendo or diminuendo wedge.
    public struct Hairpin: Equatable, Sendable {
        public let staff: Staff
        public let from: Double
        public let to: Double
        public let isCrescendo: Bool

        public init(staff: Staff, from: Double, to: Double, isCrescendo: Bool) {
            self.staff = staff; self.from = from; self.to = to; self.isCrescendo = isCrescendo
        }
    }

    /// The sustain pedal held down from one beat to another.
    /// A chord name printed above the upper staff, in force until the next one.
    public struct ChordSymbol: Equatable, Sendable {
        public let start: Double
        public let text: String
        public let chord: Chord
        /// Pitch class of a different bass note, as in `C/E`.
        public let bass: Int?

        public var pitchClasses: Set<Int> { chord.pitchClasses.union(bass.map { [$0] } ?? []) }
    }

    public struct Pedal: Equatable, Sendable {
        public let from: Double
        public let to: Double

        public init(from: Double, to: Double) { self.from = from; self.to = to }
    }

    public enum ParseError: Error, Equatable, CustomStringConvertible {
        case badToken(String)
        case barLength(staff: Staff, bar: Int, beats: Double)
        case partsDiffer
        case unsupported(String)

        public var description: String {
            switch self {
            case let .unsupported(what): "not supported: \(what)"
            case let .badToken(token): "cannot read “\(token)”"
            case let .barLength(staff, bar, beats): "\(staff) staff, bar \(bar) has \(beats) beats"
            case .partsDiffer: "the hands have different lengths"
            }
        }
    }

    public let id: String
    public let title: String
    public let detail: String
    /// Quarter-note beats in a full bar.
    /// Quarter notes in a full bar: 4.5 in 9/8, 1.5 in 3/8.
    public let beatsPerBar: Double
    /// The time signature as printed, for example 3 and 4, or 6 and 8.
    public let meter: (top: Int, bottom: Int)
    /// Sharps above zero, flats below.
    public let key: Int
    /// The tempo to aim for, in quarter notes a minute.
    public let bpm: Double
    public private(set) var notes: [Note] = []
    public private(set) var marks: [Mark] = []
    public private(set) var slurs: [Slur] = []
    public private(set) var hairpins: [Hairpin] = []
    public private(set) var pedals: [Pedal] = []
    public private(set) var graces: [Grace] = []
    public private(set) var tuplets: [Tuplet] = []
    public private(set) var chords: [ChordSymbol] = []
    /// The left hand may play any voicing of the chord symbols; see the notation notes above.
    public private(set) var comping = false
    /// Room per beat on paper: more when sixteenths crowd the bars.
    public private(set) var spacing = 1.0
    /// Syllables under the upper staff, by beat.
    public private(set) var lyrics: [Double: String] = [:]
    /// Played by the app alongside the learner, like a teacher's part; never graded.
    public private(set) var teacher: [Note] = []
    /// Where each bar begins, in beats, and where the last one ends.
    public let barLines: [Double]
    public var bars: Int { barLines.count - 1 }

    public static func == (a: Score, b: Score) -> Bool {
        a.id == b.id && a.title == b.title && a.beatsPerBar == b.beatsPerBar && a.meter == b.meter && a.key == b.key
            && a.bpm == b.bpm && a.notes == b.notes && a.marks == b.marks && a.slurs == b.slurs && a.hairpins == b.hairpins
            && a.pedals == b.pedals && a.lyrics == b.lyrics && a.teacher == b.teacher && a.barLines == b.barLines
            && a.graces == b.graces && a.tuplets == b.tuplets && a.chords == b.chords && a.comping == b.comping
    }

    /// For scores read from elsewhere, such as MusicXML.
    public init(id: String, title: String, detail: String = "", beats: Double, meter: (top: Int, bottom: Int)? = nil, key: Int = 0,
                bpm: Double, notes: [Note], marks: [Mark] = [], slurs: [Slur] = [], hairpins: [Hairpin] = [],
                pedals: [Pedal] = [], lyrics: [Double: String] = [:], barLines: [Double], graces: [Grace] = [], tuplets: [Tuplet] = [],
                chords: [ChordSymbol] = []) {
        self.chords = chords.sorted { $0.start < $1.start }
        self.graces = graces
        self.tuplets = tuplets
        self.id = id
        self.title = title
        self.detail = detail
        beatsPerBar = beats
        self.meter = meter ?? (Int(beats), 4)
        self.key = key
        self.bpm = bpm
        self.notes = notes.sorted { ($0.start, $0.staff.rawValue, $0.pitch ?? 0) < ($1.start, $1.staff.rawValue, $1.pitch ?? 0) }
        self.marks = marks
        self.slurs = slurs
        self.hairpins = hairpins
        self.pedals = pedals
        self.lyrics = lyrics
        self.barLines = barLines
        spacing = Self.spacing(for: self.notes)
    }

    public init(id: String, title: String, detail: String = "", beats: Double = 4, meter: (top: Int, bottom: Int)? = nil, key: Int = 0,
                pickup: Double = 0, bpm: Double = 80,
                upper: String? = nil, lower: String? = nil, upper2: String? = nil, lower2: String? = nil,
                lyrics: String? = nil, teacher: String? = nil, comping: Bool = false) throws {
        self.comping = comping
        var beats = beats
        if let meter {
            // Bars may end on a half beat, as in 9/8 or 3/8, but not finer.
            let quarters = Double(meter.top) * 4 / Double(meter.bottom)
            guard quarters * 2 == (quarters * 2).rounded(), quarters > 0 else { throw ParseError.unsupported("\(meter.top)/\(meter.bottom)") }
            beats = quarters
        }
        self.id = id
        self.title = title
        self.detail = detail
        beatsPerBar = beats
        self.meter = meter ?? (Int(beats), 4)
        self.key = key
        self.bpm = bpm
        var lines: [Double]?
        let parts: [(Staff, String?, Int)] = [
            (.upper, upper, upper2 == nil ? 0 : 1), (.upper, upper2, 2), (.lower, lower, lower2 == nil ? 0 : 1), (.lower, lower2, 2),
        ]
        for (staff, text, voice) in parts {
            guard let text else { continue }
            let part = try Self.parse(text, staff: staff, voice: voice, beatsPerBar: beats, pickup: pickup)
            if let lines, !Self.sameBars(lines, part.barLines) { throw ParseError.partsDiffer }
            lines = lines ?? part.barLines
            notes += part.notes
            marks += part.marks
            slurs += part.slurs
            hairpins += part.hairpins
            pedals += part.pedals
            graces += part.graces
            tuplets += part.tuplets
            for symbol in part.chords where !chords.contains(where: { abs($0.start - symbol.start) < 0.001 }) {
                chords.append(symbol)
            }
        }
        chords.sort { $0.start < $1.start }
        if let teacher {
            let part = try Self.parse(teacher, staff: .lower, beatsPerBar: beats, pickup: pickup)
            if let lines, !Self.sameBars(lines, part.barLines) { throw ParseError.partsDiffer }
            self.teacher = part.notes
        }
        barLines = lines ?? [0]
        spacing = Self.spacing(for: notes)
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
    /// True for 6/8, 9/8 and 12/8, felt in dotted quarters.
    public var isCompound: Bool { meter.bottom == 8 && meter.top % 3 == 0 && meter.top > 3 }
    /// Length of one felt beat in quarter notes: a dotted quarter in compound time.
    public var pulse: Double { isCompound ? 1.5 : 1 }
    /// Felt beats in a full bar, as a conductor would count them.
    public var pulsesPerBar: Int { Int((Double(beatsPerBar) / pulse).rounded()) }
    /// Where a full bar would begin before the first bar line, so an upbeat is counted from the end of its bar.
    public var meterOrigin: Double { hasPickup ? barLines[1] - Double(beatsPerBar) : 0 }
    /// True when a felt beat falls on `beat`, also before the piece starts, for clicks and the count-in.
    public func isPulse(_ beat: Double) -> Bool {
        let count = (beat - meterOrigin) / pulse
        return abs(count - count.rounded()) < 0.001
    }
    /// True on the first beat of a bar, also before the piece starts.
    public func isDownbeat(_ beat: Double) -> Bool {
        let count = (beat - meterOrigin) / Double(beatsPerBar)
        return abs(count - count.rounded()) < 0.001
    }
    public var length: Double { barLines.last ?? 0 }
    /// True when the piece starts with an upbeat.
    public var hasPickup: Bool { barLines.count > 1 && barLines[1] < Double(beatsPerBar) - 0.001 }

    private static func spacing(for notes: [Note]) -> Double {
        notes.contains { $0.pitch != nil && $0.length <= 0.25 + 0.001 } ? 1.35 : 1
    }

    /// The bar a beat falls in, from 0.
    public func bar(at beat: Double) -> Int {
        guard bars > 0 else { return 0 }
        return min(max((barLines.lastIndex { $0 <= beat + 0.0001 } ?? 0), 0), bars - 1)
    }

    /// Line or space of a note on its own staff, 0 for the bottom line.
    public func position(of note: Note) -> Int? {
        guard let step = note.step else { return nil }
        return step - (note.drawnStaff == .upper ? 37 : 25)
    }

    /// The accidental to print before each note, by index: what the key signature and earlier notes
    /// in the bar do not already say.
    public func accidentals() -> [Int: Int] {
        var result: [Int: Int] = [:]
        var current: [Staff: [Int: Int]] = [:]
        var bar = -1
        for index in notes.indices {
            let note = notes[index]
            guard let step = note.step else { continue }
            let noteBar = self.bar(at: note.start)
            if noteBar != bar { current = [:]; bar = noteBar }
            let expected = current[note.drawnStaff]?[step] ?? Self.keyAlter(letter: step % 7, key: key)
            if note.isTiedFromPrevious { current[note.staff, default: [:]][step] = note.alter; continue }
            if note.alter != expected { result[index] = note.alter }
            current[note.staff, default: [:]][step] = note.alter
        }
        return result
    }

    /// What the key signature does to a letter, 0 = C … 6 = B.
    public static func keyAlter(letter: Int, key: Int) -> Int {
        let sharps = [3, 0, 4, 1, 5, 2, 6], flats = [6, 2, 5, 1, 4, 0, 3]
        if key > 0, sharps.prefix(key).contains(letter) { return 1 }
        if key < 0, flats.prefix(-key).contains(letter) { return -1 }
        return 0
    }

    /// How hard each note is struck, from the dynamics and wedges, by index in `notes`.
    public func velocities() -> [Int: Int] {
        let levels = ["pp": 36, "p": 52, "mp": 66, "mf": 80, "f": 96, "ff": 112]
        var result: [Int: Int] = [:]
        for index in notes.indices {
            let note = notes[index]
            let staffMarks = marks.filter { $0.staff == note.staff && levels[$0.text] != nil }
            let fallback = staffMarks.isEmpty ? (note.staff == .upper ? 84 : 70) : 72
            let before = staffMarks.last { $0.start <= note.start + 0.0001 }
            var level = Double(before.flatMap { levels[$0.text] } ?? fallback)
            if let wedge = hairpins.first(where: { $0.staff == note.staff && $0.from <= note.start + 0.0001 && note.start < $0.to + 0.0001 }) {
                // Towards the next dynamic, or a step louder or softer.
                let target = staffMarks.first { $0.start >= wedge.to - 0.0001 }.flatMap { levels[$0.text] }.map(Double.init)
                    ?? level + (wedge.isCrescendo ? 24 : -24)
                let share = wedge.to > wedge.from ? (note.start - wedge.from) / (wedge.to - wedge.from) : 1
                level += (target - level) * share
            }
            if note.staff == .lower, !staffMarks.isEmpty { level -= 8 }
            if note.isAccented { level += 14 }
            result[index] = Int(min(max(level, 20), 120).rounded())
        }
        return result
    }
    public var pitches: [Int] { notes.compactMap(\.pitch) }

    /// The chord symbol in force at `beat`.
    public func chord(at beat: Double) -> ChordSymbol? {
        chords.last { $0.start <= beat + 0.001 }
    }

    /// True when pressing `pitch` plays `note`: the written key, or with `comping`, any key of the chord
    /// in force for a left-hand note.
    public func accepts(_ pitch: Int, for note: Note) -> Bool {
        guard let written = note.pitch else { return false }
        if written == pitch { return true }
        guard comping, note.staff == .lower, let symbol = chord(at: note.start) else { return false }
        return symbol.pitchClasses.contains(Chord.pitchClassOf(pitch))
    }

    /// The notes to play for `hand`: the upper staff is the right hand, the lower the left.
    public func includes(_ note: Note, hand: Hand) -> Bool {
        switch hand {
        case .both: true
        case .right: note.staff == .upper
        case .left: note.staff == .lower
        }
    }

    /// What the app plays while someone practises `hand`: the other hand and the teacher's part.
    /// With a range, only notes starting in it, timed from `from`.
    public func accompaniment(bpm: Double, for hand: Hand, from: Double = 0, to: Double = .infinity) -> [RecordedNote] {
        recorded(bpm: bpm, withTeacher: true, from: from, to: to) { !includes($0, hand: hand) }
    }

    /// For listening: every sounding note, ties joined, at `bpm`.
    public func recorded(bpm: Double, hand: Hand = .both, withTeacher: Bool = true, from: Double = 0, to: Double = .infinity) -> [RecordedNote] {
        recorded(bpm: bpm, withTeacher: withTeacher, from: from, to: to) { includes($0, hand: hand) }
    }

    private func recorded(bpm: Double, withTeacher: Bool, from: Double, to: Double, keep: (Note) -> Bool) -> [RecordedNote] {
        let beat = 60 / bpm
        let loudness = velocities()
        func sounds(_ list: [Note], loudness: [Int: Int], keep: (Note) -> Bool) -> [RecordedNote] {
            list.indices.compactMap { index -> [RecordedNote]? in
                let note = list[index]
                guard keep(note), let pitch = note.pitch, !note.isTiedFromPrevious,
                      note.start >= from - 0.0001, note.start < to - 0.0001 else { return nil }
                var length = note.length
                var next = index
                while list[next].tiedToNext, let following = list[(next + 1)...].firstIndex(where: {
                    $0.staff == note.staff && $0.pitch == pitch && $0.isTiedFromPrevious
                }) {
                    length += list[following].length
                    next = following
                }
                let held = note.isStaccato ? 0.45 : 0.95
                var duration = length * beat * held
                // The pedal keeps the string sounding until it is let up.
                if let pedal = pedals.first(where: { $0.from <= note.start + 0.0001 && note.start < $0.to - 0.0001 }) {
                    duration = max(duration, (pedal.to - note.start) * beat * 0.98)
                }
                let main = RecordedNote(note: pitch, velocity: loudness[index] ?? (note.staff == .upper ? 84 : 70), start: (note.start - from) * beat,
                                        duration: duration)
                return Self.ornamented(main, note.ornament, upper: upperNeighbour(of: pitch))
            }.flatMap { $0 }
        }
        // Grace notes come just before their beat, quick and a little softer.
        let quick = min(0.07, beat * 0.2)
        let graceNotes = graces.filter { grace in
            grace.start >= from - 0.0001 && grace.start < to - 0.0001
                && notes.contains { $0.start == grace.start && $0.staff == grace.staff && $0.voice == grace.voice && keep($0) }
        }.map { grace -> RecordedNote in
            let count = graces.filter { $0.start == grace.start && $0.staff == grace.staff && $0.voice == grace.voice }.count
            let start = (grace.start - from) * beat - Double(count - grace.order) * quick
            return RecordedNote(note: grace.pitch, velocity: 66, start: max(start, 0), duration: quick * 0.95)
        }
        return sounds(notes, loudness: loudness, keep: keep) + graceNotes + (withTeacher ? sounds(teacher, loudness: [:], keep: { _ in true }).map {
            var quiet = $0
            quiet.velocity = 58
            return quiet
        } : [])
    }

    /// The note a step above in the key, for trills and mordents.
    public func upperNeighbour(of pitch: Int) -> Int {
        let tonic = ((key * 7) % 12 + 12) % 12
        let scale = Set([0, 2, 4, 5, 7, 9, 11].map { ($0 + tonic) % 12 })
        return (pitch + 1...pitch + 2).first { scale.contains($0 % 12) } ?? pitch + 2
    }

    /// A trill alternates the note with the one above for its whole length; a mordent does it once, at the start.
    static func ornamented(_ note: RecordedNote, _ ornament: Ornament?, upper: Int) -> [RecordedNote] {
        guard let ornament else { return [note] }
        let quick = min(0.09, note.duration / 4)
        switch ornament {
        case .mordent:
            return [RecordedNote(note: note.note, velocity: note.velocity, start: note.start, duration: quick * 0.95),
                    RecordedNote(note: upper, velocity: note.velocity - 6, start: note.start + quick, duration: quick * 0.95),
                    RecordedNote(note: note.note, velocity: note.velocity, start: note.start + quick * 2, duration: max(note.duration - quick * 2, quick))]
        case .trill:
            let count = max(Int(note.duration / quick), 2)
            return (0..<count).map { index in
                RecordedNote(note: index.isMultiple(of: 2) ? note.note : upper, velocity: note.velocity - (index.isMultiple(of: 2) ? 0 : 6),
                             start: note.start + Double(index) * quick, duration: quick * 0.95)
            }
        }
    }

    // MARK: Reading the text

    private struct Part {
        var notes: [Note] = []
        var marks: [Mark] = []
        var slurs: [Slur] = []
        var hairpins: [Hairpin] = []
        var pedals: [Pedal] = []
        var graces: [Grace] = []
        var tuplets: [Tuplet] = []
        var chords: [ChordSymbol] = []
        var barLines: [Double] = [0]
    }

    /// Bar lines agree, allowing for rounding in triplets.
    private static func sameBars(_ a: [Double], _ b: [Double]) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 0.001 }
    }

    private static let dynamics: Set<String> = ["pp", "p", "mp", "mf", "f", "ff"]

    private static func parse(_ text: String, staff: Staff, voice: Int = 0, beatsPerBar: Double, pickup: Double) throws -> Part {
        var part = Part()
        var time = 0.0
        var barStart = 0.0
        var bar = 1
        var pendingMark: String?
        var slurFrom: Double?
        var wedge: (from: Double?, isCrescendo: Bool)?
        var tiedPitches: Set<Int> = []
        var pedalFrom: Double?
        var pedalDown = false, pedalUp = false
        var tupletFrom: Double?
        var pendingGraces: [(Int, Int, Int)] = []
        var pendingChord: (String, Chord, Int?)?
        func closeWedge() {
            if let open = wedge, let from = open.from, time > from {
                part.hairpins.append(Hairpin(staff: staff, from: from, to: time, isCrescendo: open.isCrescendo))
            }
            wedge = nil
        }
        func closeBar(isLast: Bool) throws {
            let beats = time - barStart
            let expected = bar == 1 && pickup > 0 ? pickup : beatsPerBar
            let fits = abs(beats - expected) < 0.001 || (isLast && pickup > 0 && abs(beats - (beatsPerBar - pickup)) < 0.001)
            guard fits else { throw ParseError.barLength(staff: staff, bar: bar, beats: beats) }
            barStart = time
            part.barLines.append(time)
            bar += 1
        }
        let tokens = text.split(whereSeparator: \.isWhitespace).map(String.init)
        for (position, token) in tokens.enumerated() {
            if token == "|" {
                try closeBar(isLast: !tokens[(position + 1)...].contains { $0 != "|" })
                continue
            }
            if dynamics.contains(token) {
                pendingMark = token
                closeWedge()
                continue
            }
            if token == "<" || token == ">" {
                closeWedge()
                wedge = (nil, token == "<")
                continue
            }
            if token == "/" {
                closeWedge()
                continue
            }
            if token == "ped" { pedalDown = true; continue }
            if token == "*" { pedalUp = true; continue }
            if token == "3[" {
                guard tupletFrom == nil else { throw ParseError.badToken(token) }
                tupletFrom = time
                continue
            }
            if token == "]" {
                guard let from = tupletFrom else { throw ParseError.badToken(token) }
                // Three thirds may not add up exactly; snap to the grid of the notes around.
                time = (time * 48).rounded() / 48
                part.tuplets.append(Tuplet(staff: staff, voice: voice, from: from, to: time))
                tupletFrom = nil
                continue
            }
            if token.hasPrefix("$") {
                let text = String(token.dropFirst())
                guard let (chord, bass) = Chord.parse(text) else { throw ParseError.badToken(token) }
                pendingChord = (text, chord, bass)
                continue
            }
            if token.hasPrefix("{"), token.hasSuffix("}") {
                for written in token.dropFirst().dropLast().split(separator: ",") {
                    guard let (pitch, rest) = parsePitch(written), rest.isEmpty else { throw ParseError.badToken(token) }
                    pendingGraces.append(pitch)
                }
                continue
            }
            var parsed = try parseNote(token)
            if tupletFrom != nil { parsed.length *= 2.0 / 3 }
            if pedalUp {
                if let from = pedalFrom, time > from { part.pedals.append(Pedal(from: from, to: time)) }
                pedalFrom = nil
                pedalUp = false
            }
            if pedalDown {
                pedalFrom = time
                pedalDown = false
            }
            if let mark = pendingMark {
                part.marks.append(Mark(start: time, staff: staff, text: mark))
                pendingMark = nil
            }
            if wedge != nil, wedge?.from == nil { wedge?.from = time }
            if parsed.opensSlur { slurFrom = time }
            if parsed.closesSlur, let from = slurFrom {
                part.slurs.append(Slur(staff: staff, from: from, to: time))
                slurFrom = nil
            }
            for (order, grace) in pendingGraces.enumerated() {
                part.graces.append(Grace(pitch: grace.0, start: time, staff: staff, voice: voice, step: grace.1, alter: grace.2, order: order))
            }
            pendingGraces = []
            if let (text, chord, bass) = pendingChord {
                part.chords.append(ChordSymbol(start: time, text: text, chord: chord, bass: bass))
                pendingChord = nil
            }
            let pitches: [(Int, Int, Int)?] = parsed.pitches.isEmpty ? [nil] : parsed.pitches.map { Optional($0) }
            var nowTied: Set<Int> = []
            for (index, spelled) in pitches.enumerated() {
                let pitch = spelled?.0
                let isTiedFromPrevious = pitch.map { tiedPitches.contains($0) } ?? false
                var note = Note(pitch: pitch, start: time, length: parsed.length, staff: staff,
                                finger: parsed.fingers[safe: index], isDotted: parsed.isDotted,
                                tiedToNext: parsed.isTied, isTiedFromPrevious: isTiedFromPrevious,
                                isStaccato: parsed.isStaccato, isAccented: parsed.isAccented,
                                step: spelled?.1, alter: spelled?.2 ?? 0, tuplet: tupletFrom == nil ? nil : 3, voice: voice,
                                ornament: parsed.ornament)
                if parsed.crosses { note.shownStaff = staff == .upper ? .lower : .upper }
                part.notes.append(note)
                if let pitch, parsed.isTied { nowTied.insert(pitch) }
            }
            tiedPitches = nowTied
            time += parsed.length
        }
        if tupletFrom != nil { throw ParseError.badToken("3[") }
        // The last bar may end without a bar line.
        if time > barStart + 0.001 { try closeBar(isLast: true) }
        closeWedge()
        if let from = pedalFrom, time > from { part.pedals.append(Pedal(from: from, to: time)) }
        return part
    }

    private struct Token {
        /// Pitch, line or space, and accidental as spelled.
        var pitches: [(Int, Int, Int)] = []
        var length = 0.0
        var isDotted = false
        var fingers: [Int] = []
        var isTied = false
        var isStaccato = false
        var isAccented = false
        var opensSlur = false
        var closesSlur = false
        var ornament: Ornament?
        var crosses = false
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
        let lengths: [Character: Double] = ["w": 4, "h": 2, "q": 1, "e": 0.5, "s": 0.25]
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
            case "^": result.isAccented = true
            case "(": result.opensSlur = true
            case ")": result.closesSlur = true
            case "@":
                let name = rest.prefix { $0.isLetter }
                rest = rest.dropFirst(name.count)
                switch name {
                case "tr": result.ornament = .trill
                case "m": result.ornament = .mordent
                case "x": result.crosses = true
                default: throw ParseError.badToken(token)
                }
            default: throw ParseError.badToken(token)
            }
        }
        return result
    }

    /// `c4` → 60, `f#3` → 54, `bb4` → 70, with the line or space and the accidental as written.
    private static func parsePitch(_ text: Substring) -> ((Int, Int, Int), Substring)? {
        let steps: [Character: Int] = ["c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11]
        let letters: [Character: Int] = ["c": 0, "d": 1, "e": 2, "f": 3, "g": 4, "a": 5, "b": 6]
        guard let letter = text.first, let step = steps[letter], let letterIndex = letters[letter] else { return nil }
        var rest = text.dropFirst()
        var shift = 0
        if rest.first == "#" { shift = 1; rest = rest.dropFirst() } else if rest.first == "b", rest.dropFirst().first?.isNumber == true {
            shift = -1
            rest = rest.dropFirst()
        }
        guard let digit = rest.first, let octave = Int(String(digit)) else { return nil }
        return (((octave + 1) * 12 + step + shift, (octave + 1) * 7 + letterIndex, shift), rest.dropFirst())
    }
}

extension Array {
    public subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
