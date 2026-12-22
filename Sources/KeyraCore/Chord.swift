public struct Chord: Equatable, Sendable {
    public enum Quality: String, CaseIterable, Sendable { case major, minor }
    public enum Hand: String, CaseIterable, Sendable { case left, right }

    public let root: Int
    public let quality: Quality

    public init(root: Int, quality: Quality) { self.root = root; self.quality = quality }

    public var symbol: String { Note.name(root) + (quality == .minor ? "m" : "") }

    /// Notes from low to high. Inversion 0 is root position.
    public func notes(inversion: Int) -> [Int] {
        var notes = [root, root + (quality == .major ? 4 : 3), root + 7]
        for _ in 0..<min(max(inversion, 0), 2) { notes.append(notes.removeFirst() + 12) }
        return notes
    }

    /// Common triad fingering, low to high; 1 = thumb, 5 = little finger.
    public static func fingers(inversion: Int, hand: Hand) -> [Int] {
        switch (hand, inversion) {
        case (.right, 1): return [1, 2, 5]
        case (.right, _): return [1, 3, 5]
        case (.left, 2): return [5, 2, 1]
        case (.left, _): return [5, 3, 1]
        }
    }
}
