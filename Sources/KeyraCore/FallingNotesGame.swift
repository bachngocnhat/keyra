import Foundation

/// A note of a song for Falling Notes, timed in beats.
public struct SongNote: Equatable, Sendable {
    public let note: Int
    public let start: Double
    public let length: Double
    public let isRight: Bool
    public let finger: Int?
    public let velocity: Int

    public init(note: Int, start: Double, length: Double, isRight: Bool, finger: Int? = nil, velocity: Int = 80) {
        self.note = note; self.start = start; self.length = length; self.isRight = isRight; self.finger = finger; self.velocity = velocity
    }
}

/// Anything that can be played in Falling Notes: a song, a course piece, an exercise or a recording.
public struct FallingSong: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let detail: String
    public let bpm: Double
    public let beatsPerBar: Double
    /// Notes for the learner, by hand.
    public let notes: [SongNote]
    /// A part the app always plays, like a teacher's duet.
    public let backing: [SongNote]
    /// Beats in an upbeat bar before the first full bar, or 0.
    public var pickup = 0.0
    /// For a section, the bar it starts at in the whole song, from 0.
    public var firstBar = 0
    /// The written score, when the song comes from one, to show above the falling notes.
    public var score: Score?
    /// For a section, the beat of the score where it starts.
    public var scoreOffset = 0.0

    public init(id: String, title: String, detail: String = "", bpm: Double, beatsPerBar: Double = 4, notes: [SongNote], backing: [SongNote] = []) {
        self.id = id; self.title = title; self.detail = detail; self.bpm = bpm; self.beatsPerBar = beatsPerBar
        self.notes = notes.sorted { ($0.start, $0.note) < ($1.start, $1.note) }
        self.backing = backing
    }

    /// Steps played one after another; notes from middle C up go to the right hand.
    public init(piece: Piece, bpm: Double) {
        var time = 0.0
        var notes: [SongNote] = []
        for step in piece.steps {
            for (index, note) in step.notes.enumerated() {
                let finger = step.fingers.indices.contains(index) ? step.fingers[index] : nil
                notes.append(SongNote(note: note, start: time, length: step.beats, isRight: Hand.right.includes(note), finger: finger))
            }
            time += step.beats
        }
        self.init(id: piece.id, title: piece.title, detail: piece.detail, bpm: bpm, notes: notes)
    }

    /// A course or imported piece: the upper staff is the right hand; ties become one long note.
    public init(score: Score, title: String, detail: String = "") {
        func notes(_ list: [Score.Note], velocity: (Score.Note) -> Int) -> [SongNote] {
            list.compactMap { note -> SongNote? in
                guard let pitch = note.pitch, !note.isTiedFromPrevious else { return nil }
                var end = note.start + note.length
                var current = note
                while current.tiedToNext, let next = list.first(where: {
                    $0.staff == current.staff && $0.pitch == pitch && $0.isTiedFromPrevious && abs($0.start - end) < 0.001
                }) {
                    end += next.length
                    current = next
                }
                return SongNote(note: pitch, start: note.start, length: end - note.start, isRight: note.staff == .upper,
                                finger: note.finger, velocity: velocity(note))
            }
        }
        self.init(id: score.id, title: title, detail: detail, bpm: score.bpm, beatsPerBar: score.beatsPerBar,
                  notes: notes(score.notes) { $0.staff == .upper ? 84 : 70 }, backing: notes(score.teacher) { _ in 58 })
        if score.barLines.count > 1, score.barLines[1] < Double(score.beatsPerBar) - 0.001 { pickup = score.barLines[1] }
        self.score = score
    }

    /// How long the song lasts, in beats.
    public var length: Double { (notes + backing).map { $0.start + $0.length }.max() ?? 0 }

    /// A song from a MIDI file or a recording, timed in seconds: one beat is a second, and notes from middle C up
    /// go to the right hand, as no staff says otherwise.
    public init(recorded: [RecordedNote], id: String, title: String, detail: String = "") {
        let first = recorded.map(\.start).min() ?? 0
        self.init(id: id, title: title, detail: detail, bpm: 60, notes: recorded.map {
            SongNote(note: $0.note, start: $0.start - first, length: max($0.duration, 0.05), isRight: $0.note >= 60,
                     velocity: min(max($0.velocity, 30), 127))
        })
    }

    /// A song from a MIDI file read in beats: bar lines follow the file's time signature, and empty bars
    /// before the first note are left out.
    public init(midi song: MIDISong, id: String, title: String, detail: String = "") {
        let first = song.notes.map(\.start).min() ?? 0
        let skipped = (first / song.beatsPerBar + 0.0001).rounded(.down) * song.beatsPerBar
        func note(_ note: MIDISong.Note) -> SongNote {
            SongNote(note: note.note, start: note.start - skipped, length: note.length, isRight: note.role == 0,
                     velocity: min(max(note.velocity, 30), 127))
        }
        self.init(id: id, title: title, detail: detail, bpm: song.bpm, beatsPerBar: song.beatsPerBar,
                  notes: song.notes.filter { $0.role < 2 }.map(note), backing: song.notes.filter { $0.role == 2 }.map(note))
    }

    /// The beat where `bar` begins, counting from 0, after any upbeat.
    public func barStart(_ bar: Int) -> Double {
        guard bar > 0 else { return 0 }
        return pickup + Double(bar - (pickup > 0 ? 1 : 0)) * Double(beatsPerBar)
    }

    /// Bars in the song, counting an upbeat as one.
    public var barCount: Int {
        let full = Int(((length - pickup) / Double(max(beatsPerBar, 1)) - 0.001).rounded(.up))
        return max(full + (pickup > 0 ? 1 : 0), 1)
    }

    /// Bars `bars` (from 0) on their own, starting at beat 0, for practising a passage again and again.
    public func section(_ bars: ClosedRange<Int>) -> FallingSong {
        let from = barStart(bars.lowerBound), to = barStart(bars.upperBound + 1)
        func cut(_ list: [SongNote]) -> [SongNote] {
            list.filter { $0.start >= from - 0.001 && $0.start < to - 0.001 }.map {
                SongNote(note: $0.note, start: $0.start - from, length: min($0.length, to - $0.start), isRight: $0.isRight,
                         finger: $0.finger, velocity: $0.velocity)
            }
        }
        var part = FallingSong(id: id, title: title, detail: detail, bpm: bpm, beatsPerBar: beatsPerBar, notes: cut(notes), backing: cut(backing))
        part.pickup = bars.lowerBound == 0 ? pickup : 0
        part.firstBar = bars.lowerBound
        part.score = score
        part.scoreOffset = scoreOffset + from
        return part
    }
}

/// How hard a round of Falling Notes is.
public enum FallingDifficulty: String, CaseIterable, Identifiable, Sendable {
    /// Notes stop at the line until the right keys are pressed.
    case wait
    case easy, normal, hard, expert

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .wait: L("Chờ phím")
        case .easy: L("Dễ")
        case .normal: L("Vừa")
        case .hard: L("Khó")
        case .expert: L("Bậc thầy")
        }
    }

    public var detail: String {
        switch self {
        case .wait: L("Nốt dừng ở vạch, chờ bạn nhấn đúng. Không lo bị lỡ.")
        case .easy: L("Chậm hơn bài gốc, nốt rơi từ từ, dễ được điểm.")
        case .normal: L("Gần đúng tốc độ, chấm điểm vừa phải.")
        case .hard: L("Đúng tốc độ bài, phải nhấn thật đúng lúc.")
        case .expert: L("Nhanh hơn bài gốc, nốt rơi rất nhanh, chấm rất chặt.")
        }
    }

    /// Multiplies the song's tempo.
    public var speed: Double { [0.7, 0.65, 0.85, 1, 1.15][index] }
    /// Seconds a note takes to fall from the top to the line.
    public var fallTime: Double { [3.6, 4, 3.2, 2.6, 2.1][index] }
    public var perfectWindow: Double { [0.12, 0.12, 0.09, 0.07, 0.05][index] }
    /// How early or late a press still counts.
    public var goodWindow: Double { [0.3, 0.32, 0.25, 0.18, 0.13][index] }
    /// A long note still counts when pressed while it is sounding, up to this late.
    public var holdAllowance: Double { [0.6, 0.7, 0.5, 0.3, 0.18][index] }
    public var waits: Bool { self == .wait }

    private var index: Int { Self.allCases.firstIndex(of: self)! }
}

/// Rhythm game. All times are seconds since the round started.
public struct FallingNotesGame: Equatable, Sendable {
    public enum Result: Equatable, Sendable { case perfect, good, missed }

    public struct Item: Identifiable, Equatable, Sendable {
        public let id: Int
        public let note: Int
        public let time: Double
        public var duration: Double = 0.4
        public var isRight = true
        public var finger: Int?
        public var result: Result?
        /// Seconds early (negative) or late (positive) it was played.
        public var offset: Double?
    }

    public static let perfectWindow = 0.08
    public static let goodWindow = 0.20

    public private(set) var items: [Item]
    public private(set) var score = 0
    public private(set) var combo = 0
    public private(set) var bestCombo = 0
    public private(set) var wrongPresses = 0
    /// What the app plays: the other hand and any backing part, timed like `items`.
    public let accompaniment: [RecordedNote]
    /// Seconds from the start to the first beat.
    public let leadIn: Double
    /// Seconds per beat, after the difficulty's speed.
    public let beat: Double
    public let beatsPerBar: Double
    /// Beats before the first full bar, and the number of the first bar shown, from 0.
    public private(set) var pickup = 0.0
    public private(set) var firstBar = 0
    public let waits: Bool
    private let perfectWindow: Double
    private let goodWindow: Double
    private let holdAllowance: Double

    /// `includes` picks the notes the player is responsible for (one hand, for example).
    public init(piece: Piece, bpm: Double, leadIn: Double = 3, includes: (Int) -> Bool = { _ in true }) {
        var items: [Item] = []
        for note in piece.recorded(bpm: bpm) where includes(note.note) {
            items.append(Item(id: items.count, note: note.note, time: leadIn + note.start, duration: note.duration, isRight: note.note >= 60))
        }
        self.items = items
        accompaniment = []
        self.leadIn = leadIn
        beat = 60 / bpm
        beatsPerBar = 4
        waits = false
        perfectWindow = Self.perfectWindow
        goodWindow = Self.goodWindow
        holdAllowance = 0
    }

    /// A round of `song` for `hand`; the app plays the rest. `tempo` multiplies the speed further.
    public init(song: FallingSong, hand: Hand, difficulty: FallingDifficulty, tempo: Double = 1, leadIn: Double = 3) {
        let beat = 60 / (song.bpm * difficulty.speed * tempo)
        func plays(_ note: SongNote) -> Bool { hand == .both || (hand == .right) == note.isRight }
        var items: [Item] = []
        for note in song.notes where plays(note) {
            items.append(Item(id: items.count, note: note.note, time: leadIn + note.start * beat, duration: note.length * beat,
                              isRight: note.isRight, finger: note.finger))
        }
        self.items = items
        accompaniment = (song.notes.filter { !plays($0) } + song.backing).map {
            RecordedNote(note: $0.note, velocity: $0.velocity, start: leadIn + $0.start * beat, duration: max($0.length * beat * 0.95, 0.08))
        }.sorted { $0.start < $1.start }
        self.leadIn = leadIn
        self.beat = beat
        beatsPerBar = song.beatsPerBar
        pickup = song.pickup
        firstBar = song.firstBar
        waits = difficulty.waits
        perfectWindow = difficulty.perfectWindow
        goodWindow = difficulty.goodWindow
        holdAllowance = difficulty.holdAllowance
    }

    /// How late a note can still be played: the window, or while a long note is still sounding.
    private func lateLimit(_ item: Item) -> Double { max(goodWindow, min(item.duration * 0.8, holdAllowance)) }

    /// Share of notes hit so far, 0...1. Waiting rounds count wrong presses instead, as no note is ever missed.
    public var accuracy: Double {
        if waits {
            let hits = count(.perfect) + count(.good)
            return hits + wrongPresses == 0 ? 0 : Double(hits) / Double(hits + wrongPresses)
        }
        // Only notes judged so far, so the share means something halfway through.
        let judged = items.filter { $0.result != nil }.count
        return judged == 0 ? 0 : Double(count(.perfect) + count(.good)) / Double(judged)
    }

    public var isFinished: Bool { items.allSatisfy { $0.result != nil } }

    /// When the last sound ends.
    public var end: Double {
        max(items.map { $0.time + $0.duration }.max() ?? 0, accompaniment.map { $0.start + $0.duration }.max() ?? 0)
    }

    public func count(_ result: Result) -> Int { items.filter { $0.result == result }.count }

    /// 0 to 3, from the accuracy of a finished round.
    public var stars: Int { accuracy >= 0.95 ? 3 : accuracy >= 0.8 ? 2 : accuracy >= 0.6 ? 1 : 0 }

    /// Points for each hit grow with the combo: ×2 from 10, ×3 from 25, ×4 from 50.
    public var multiplier: Int { combo >= 50 ? 4 : combo >= 25 ? 3 : combo >= 10 ? 2 : 1 }

    /// In a waiting round, where the clock should stop: the first note that has reached the line unplayed.
    public func waitingTime(at time: Double) -> Double? {
        guard waits else { return nil }
        return items.first { $0.result == nil && $0.time <= time }?.time
    }

    /// Judges a key press. Returns nil when nothing matching was close enough.
    @discardableResult
    public mutating func hit(_ note: Int, at time: Double) -> Result? {
        expire(at: time)
        let candidates = items.indices.filter {
            items[$0].result == nil && items[$0].note == note
                && (waits ? items[$0].time <= time + goodWindow
                          : time >= items[$0].time - goodWindow && time <= items[$0].time + lateLimit(items[$0]))
        }
        let closest = waits ? candidates.min { items[$0].time < items[$1].time }
                            : candidates.min { abs(items[$0].time - time) < abs(items[$1].time - time) }
        guard let index = closest else {
            combo = 0
            wrongPresses += 1
            return nil
        }
        let result: Result = waits || abs(items[index].time - time) <= perfectWindow ? .perfect : .good
        items[index].result = result
        items[index].offset = waits ? 0 : time - items[index].time
        combo += 1
        bestCombo = max(bestCombo, combo)
        score += (result == .perfect ? 100 : 60) * multiplier
        return result
    }

    /// Marks notes whose window has passed as missed. Returns how many were.
    @discardableResult
    public mutating func expire(at time: Double) -> Int {
        guard !waits else { return 0 }
        var missed = 0
        for index in items.indices where items[index].result == nil && time - items[index].time > lateLimit(items[index]) {
            items[index].result = .missed
            combo = 0
            missed += 1
        }
        return missed
    }

    /// Random white keys from C4 to C5, moving by small steps so they suit one hand.
    public static func randomMelody(count: Int) -> Piece {
        let scale = [60, 62, 64, 65, 67, 69, 71, 72]
        var position = 0
        let steps = (0..<count).map { _ -> Step in
            defer {
                let choices = [-2, -1, 1, 2].map { position + $0 }.filter(scale.indices.contains)
                position = choices.randomElement() ?? 0
            }
            return Step([scale[position]])
        }
        return Piece(id: "random", title: L("Ngẫu nhiên"), steps: steps)
    }
}
