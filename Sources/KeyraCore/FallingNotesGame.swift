import Foundation

/// Rhythm game. All times are seconds since the game started.
public struct FallingNotesGame: Equatable, Sendable {
    public enum Result: Equatable, Sendable { case perfect, good, missed }

    public struct Item: Identifiable, Equatable, Sendable {
        public let id: Int
        public let note: Int
        public let time: Double
        public var result: Result?
    }

    public static let perfectWindow = 0.08
    public static let goodWindow = 0.20

    public private(set) var items: [Item]
    public private(set) var score = 0
    public private(set) var combo = 0
    public private(set) var bestCombo = 0

    /// `includes` picks the notes the player is responsible for (one hand, for example).
    public init(piece: Piece, bpm: Double, leadIn: Double = 3, includes: (Int) -> Bool = { _ in true }) {
        var items: [Item] = []
        for note in piece.recorded(bpm: bpm) where includes(note.note) {
            items.append(Item(id: items.count, note: note.note, time: leadIn + note.start, result: nil))
        }
        self.items = items
    }

    /// Share of notes hit so far, 0...1.
    public var accuracy: Double {
        items.isEmpty ? 0 : Double(count(.perfect) + count(.good)) / Double(items.count)
    }

    public var isFinished: Bool { items.allSatisfy { $0.result != nil } }

    public func count(_ result: Result) -> Int { items.filter { $0.result == result }.count }

    /// Judges a key press. Returns nil when nothing matching was close enough.
    @discardableResult
    public mutating func hit(_ note: Int, at time: Double) -> Result? {
        expire(at: time)
        let candidates = items.indices.filter {
            items[$0].result == nil && items[$0].note == note && abs(items[$0].time - time) <= Self.goodWindow
        }
        guard let index = candidates.min(by: { abs(items[$0].time - time) < abs(items[$1].time - time) }) else {
            combo = 0
            return nil
        }
        let result: Result = abs(items[index].time - time) <= Self.perfectWindow ? .perfect : .good
        items[index].result = result
        combo += 1
        bestCombo = max(bestCombo, combo)
        score += (result == .perfect ? 100 : 60) + min(combo, 50)
        return result
    }

    /// Marks notes whose window has passed as missed.
    public mutating func expire(at time: Double) {
        for index in items.indices where items[index].result == nil && time - items[index].time > Self.goodWindow {
            items[index].result = .missed
            combo = 0
        }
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
