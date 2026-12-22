/// Key geometry. Horizontal units are white-key widths; vertical units are 0...1.
public struct PianoLayout: Equatable, Sendable {
    public struct Key: Equatable, Sendable {
        public let note: Int
        public let isBlack: Bool
        public let x: Double
        public let width: Double
        public let height: Double
    }

    public static let blackWidth = 0.6
    public static let blackHeight = 0.62

    public let keys: [Key]
    public let whiteCount: Int

    /// `range` should start and end on white keys.
    public init(range: ClosedRange<Int>) {
        var keys: [Key] = []
        var whites = 0
        for note in range {
            if Note.isBlack(note) {
                keys.append(Key(note: note, isBlack: true, x: Double(whites) - Self.blackWidth / 2,
                                width: Self.blackWidth, height: Self.blackHeight))
            } else {
                keys.append(Key(note: note, isBlack: false, x: Double(whites), width: 1, height: 1))
                whites += 1
            }
        }
        self.keys = keys
        self.whiteCount = whites
    }

    /// The key under a point; black keys sit on top of white ones.
    public func note(atX x: Double, y: Double) -> Int? {
        func hit(_ key: Key) -> Bool { x >= key.x && x < key.x + key.width && y >= 0 && y <= key.height }
        return (keys.first { $0.isBlack && hit($0) } ?? keys.first { !$0.isBlack && hit($0) })?.note
    }

    /// Standard ranges by key count.
    public static func range(forKeyCount count: Int) -> ClosedRange<Int> {
        switch count {
        case 25: return 60...84
        case 49: return 36...84
        case 61: return 36...96
        default: return 21...108
        }
    }
}
