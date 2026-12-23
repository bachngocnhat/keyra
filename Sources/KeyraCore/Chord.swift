public struct Chord: Equatable, Sendable {
    public enum Quality: String, CaseIterable, Sendable {
        case major, minor, diminished, augmented, sus2, sus4, dominant7, major7, minor7

        public var title: String {
            switch self {
            case .major: return L("Trưởng")
            case .minor: return L("Thứ")
            case .diminished: return L("Giảm")
            case .augmented: return L("Tăng")
            case .sus2: return "Sus2"
            case .sus4: return "Sus4"
            case .dominant7: return L("Bảy (7)")
            case .major7: return L("Bảy trưởng (maj7)")
            case .minor7: return L("Bảy thứ (m7)")
            }
        }

        public var suffix: String {
            switch self {
            case .major: return ""
            case .minor: return "m"
            case .diminished: return "dim"
            case .augmented: return "aug"
            case .sus2: return "sus2"
            case .sus4: return "sus4"
            case .dominant7: return "7"
            case .major7: return "maj7"
            case .minor7: return "m7"
            }
        }

        public var intervals: [Int] {
            switch self {
            case .major: return [0, 4, 7]
            case .minor: return [0, 3, 7]
            case .diminished: return [0, 3, 6]
            case .augmented: return [0, 4, 8]
            case .sus2: return [0, 2, 7]
            case .sus4: return [0, 5, 7]
            case .dominant7: return [0, 4, 7, 10]
            case .major7: return [0, 4, 7, 11]
            case .minor7: return [0, 3, 7, 10]
            }
        }
    }

    public enum Hand: String, CaseIterable, Sendable { case left, right }

    public let root: Int
    public let quality: Quality

    public init(root: Int, quality: Quality) { self.root = root; self.quality = quality }

    public var symbol: String { Note.name(root) + quality.suffix }
    public var pitchClasses: Set<Int> { Set(quality.intervals.map { Note.pitchClass(root + $0) }) }
    public var inversionCount: Int { quality.intervals.count }

    /// Notes from low to high. Inversion 0 is root position.
    public func notes(inversion: Int) -> [Int] {
        var notes = quality.intervals.map { root + $0 }
        for _ in 0..<min(max(inversion, 0), notes.count - 1) { notes.append(notes.removeFirst() + 12) }
        return notes
    }

    /// Common fingering, low to high; 1 = thumb, 5 = little finger.
    public func fingers(inversion: Int, hand: Hand) -> [Int] {
        if inversionCount == 4 { return hand == .right ? [1, 2, 3, 5] : [5, 3, 2, 1] }
        switch (hand, inversion) {
        case (.right, 1): return [1, 2, 5]
        case (.right, _): return [1, 3, 5]
        case (.left, 2): return [5, 2, 1]
        case (.left, _): return [5, 3, 1]
        }
    }

    /// Names the chord being held, preferring the reading whose root is the lowest note.
    public static func identify(_ notes: Set<Int>) -> String? {
        guard let lowest = notes.min() else { return nil }
        let classes = Set(notes.map(Note.pitchClass))
        let bass = Note.pitchClass(lowest)
        for root in (0..<12).map({ ($0 + bass) % 12 }) {
            for quality in Quality.allCases {
                let chord = Chord(root: root, quality: quality)
                if chord.pitchClasses == classes {
                    return root == bass ? chord.symbol : "\(chord.symbol)/\(Note.name(bass))"
                }
            }
        }
        return nil
    }
}
