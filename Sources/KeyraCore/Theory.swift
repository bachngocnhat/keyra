public enum ScaleKind: String, CaseIterable, Sendable {
    case major, minor, harmonicMinor, majorPentatonic, minorPentatonic, blues

    public var title: String {
        switch self {
        case .major: return L("Trưởng")
        case .minor: return L("Thứ tự nhiên")
        case .harmonicMinor: return L("Thứ hòa âm")
        case .majorPentatonic: return L("Ngũ cung trưởng")
        case .minorPentatonic: return L("Ngũ cung thứ")
        case .blues: return "Blues"
        }
    }

    public var intervals: [Int] {
        switch self {
        case .major: return [0, 2, 4, 5, 7, 9, 11, 12]
        case .minor: return [0, 2, 3, 5, 7, 8, 10, 12]
        case .harmonicMinor: return [0, 2, 3, 5, 7, 8, 11, 12]
        case .majorPentatonic: return [0, 2, 4, 7, 9, 12]
        case .minorPentatonic: return [0, 3, 5, 7, 10, 12]
        case .blues: return [0, 3, 5, 6, 7, 10, 12]
        }
    }

    /// Standard right-hand fingering, where one is well established for this root.
    func rightHandFingers(root: Int) -> [Int] {
        guard intervals.count == 8 else { return [] }
        switch (self, Note.pitchClass(root)) {
        case (_, 0), (_, 2), (_, 4), (_, 7), (_, 9), (.major, 11): return [1, 2, 3, 1, 2, 3, 4, 5]
        case (_, 5): return [1, 2, 3, 4, 1, 2, 3, 4]
        default: return []
        }
    }

    /// Up and back down.
    public func piece(root: Int) -> Piece {
        let fingers = rightHandFingers(root: root)
        let up = intervals.indices.map {
            Step([root + intervals[$0]], fingers: fingers.isEmpty ? [] : [fingers[$0]], beats: 0.5)
        }
        return Piece(id: "scale-\(rawValue)-\(Note.pitchClass(root))", title: "\(Note.name(root)) \(title)",
                     detail: fingers.isEmpty ? "" : L("Tay phải"), steps: up + up.dropLast().reversed())
    }
}

public struct Progression: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    /// Zero-based degrees of the major scale.
    public let degrees: [Int]

    public static var all: [Progression] { [
        Progression(id: "pop", title: "I – V – vi – IV (pop)", degrees: [0, 4, 5, 3]),
        Progression(id: "ballad", title: "I – vi – IV – V (ballad)", degrees: [0, 5, 3, 4]),
        Progression(id: "minor", title: L("vi – IV – I – V (trữ tình)"), degrees: [5, 3, 0, 4]),
        Progression(id: "basic", title: L("I – IV – V – I (cơ bản)"), degrees: [0, 3, 4, 0]),
        Progression(id: "jazz", title: "ii – V – I (jazz)", degrees: [1, 4, 0]),
        Progression(id: "canon", title: "Canon", degrees: [0, 4, 5, 2, 3, 0, 3, 4]),
    ] }

    public func chords(key: Int) -> [Chord] {
        let diatonic = Harmony.diatonic(key: key)
        return degrees.map { diatonic[$0].chord }
    }
}

public enum Accompaniment: String, CaseIterable, Sendable {
    case block, arpeggio, ballad, waltz

    public var title: String {
        switch self {
        case .block: return L("Chặn hợp âm")
        case .arpeggio: return L("Rải")
        case .ballad: return "Ballad"
        case .waltz: return "Valse"
        }
    }

    /// Bass in the octave below, chord around middle C.
    public func steps(for chord: Chord, notes: [Int]) -> [Step] {
        let bass = 36 + Note.pitchClass(chord.root)
        switch self {
        case .block: return [Step([bass] + notes, beats: 4)]
        case .arpeggio: return ([bass] + notes + notes.reversed().dropFirst() + [notes[0]]).map { Step([$0], beats: 0.5) }
        case .ballad: return [Step([bass] + notes), Step(notes), Step([bass + 7]), Step(notes)]
        case .waltz: return [Step([bass]), Step(notes), Step(notes)]
        }
    }
}

public enum Harmony {
    public static let circleOfFifths = [0, 7, 2, 9, 4, 11, 6, 1, 8, 3, 10, 5]
    public static let circleLabels = ["C", "G", "D", "A", "E", "B", "F♯", "D♭", "A♭", "E♭", "B♭", "F"]
    public static let relativeMinorLabels = ["Am", "Em", "Bm", "F♯m", "C♯m", "G♯m", "D♯m", "B♭m", "Fm", "Cm", "Gm", "Dm"]

    public static func signature(position: Int) -> String {
        switch position {
        case 0: return L("Không có dấu hóa")
        case 1...6: return L("\(position) dấu thăng")
        default: return L("\(12 - position) dấu giáng")
        }
    }

    public static func diatonic(key: Int) -> [(numeral: String, chord: Chord)] {
        let base = 60 + Note.pitchClass(key)
        return [("I", 0, .major), ("ii", 2, .minor), ("iii", 4, .minor), ("IV", 5, .major),
                ("V", 7, .major), ("vi", 9, .minor), ("vii°", 11, .diminished)]
            .map { (numeral: String, offset: Int, quality: Chord.Quality) in
                (numeral, Chord(root: 60 + Note.pitchClass(base + offset), quality: quality))
            }
    }

    /// Picks the inversion of each chord that moves the hand least.
    public static func voicings(_ chords: [Chord]) -> [[Int]] {
        var previous: [Int]?
        return chords.map { chord in
            let options = (0...2).flatMap { inversion -> [[Int]] in
                let notes = chord.notes(inversion: inversion)
                return [notes, notes.map { $0 - 12 }]
            }.filter { $0[0] >= 55 && $0[2] <= 79 }
            let best = options.min { cost($0, previous) < cost($1, previous) } ?? chord.notes(inversion: 0)
            previous = best
            return best
        }
    }

    private static func cost(_ notes: [Int], _ previous: [Int]?) -> Int {
        let target = previous ?? [60, 64, 67]
        return zip(notes, target).map { abs($0 - $1) }.reduce(0, +)
    }

    public static func piece(_ progression: Progression, key: Int, style: Accompaniment) -> Piece {
        let chords = progression.chords(key: key)
        let steps = zip(chords, voicings(chords)).flatMap { style.steps(for: $0, notes: $1) }
        return Piece(id: "progression-\(progression.id)-\(Note.pitchClass(key))-\(style.rawValue)",
                     title: chords.map(\.symbol).joined(separator: " – "), detail: style.title, steps: steps)
    }
}

/// Drum patterns in General MIDI notes; one entry per step.
public struct Groove: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let stepsPerBeat: Int
    public let pattern: [[Int]]

    public static var all: [Groove] { [
        Groove(id: "four", title: L("Đếm nhịp 4/4"), stepsPerBeat: 1, pattern: [[76], [77], [77], [77]]),
        Groove(id: "three", title: L("Đếm nhịp 3/4"), stepsPerBeat: 1, pattern: [[76], [77], [77]]),
        Groove(id: "pop", title: L("Trống pop"), stepsPerBeat: 2, pattern: [[36, 42], [42], [38, 42], [42], [36, 42], [36, 42], [38, 42], [42]]),
        Groove(id: "ballad", title: L("Trống ballad"), stepsPerBeat: 2, pattern: [[36, 42], [42], [37, 42], [42], [42], [36, 42], [37, 42], [42]]),
        Groove(id: "waltz", title: L("Trống valse"), stepsPerBeat: 1, pattern: [[36], [42], [42]]),
    ] }
}
