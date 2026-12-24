/// Short pieces made up on the spot for sight-reading, using only what the course has taught by a lesson:
/// its hand positions, keys, time signatures and note lengths. The same lesson and seed always give the same piece.
public enum SightReading {
    public static let prefix = "sight-"

    /// A five-finger position: the notes under the right hand, two notes for the left, and when it is taught.
    struct Position {
        let key: Int
        let right: [String]
        /// The left hand plays the home note with this finger: 5 when the fifth is above it, 1 when below.
        let left: (tonic: String, fifth: String, finger: Int)
        let lesson: Int
    }

    static let positions = [
        Position(key: 0, right: ["c4", "d4", "e4", "f4", "g4"], left: ("c3", "g3", 5), lesson: 1),
        Position(key: 1, right: ["g4", "a4", "b4", "c5", "d5"], left: ("g3", "d3", 1), lesson: 11),
        Position(key: -1, right: ["f4", "g4", "a4", "bb4", "c5"], left: ("f3", "c3", 1), lesson: 17),
        Position(key: 0, right: ["a4", "b4", "c5", "d5", "e5"], left: ("a3", "e3", 1), lesson: 26),
        Position(key: 2, right: ["d4", "e4", "f#4", "g4", "a4"], left: ("d3", "a3", 5), lesson: 32),
        Position(key: 1, right: ["e4", "f#4", "g4", "a4", "b4"], left: ("e3", "b2", 1), lesson: 33),
        Position(key: 3, right: ["a4", "b4", "c#5", "d5", "e5"], left: ("a2", "e3", 5), lesson: 47),
        Position(key: 4, right: ["e4", "f#4", "g#4", "a4", "b4"], left: ("e3", "b2", 1), lesson: 48),
        Position(key: -2, right: ["bb3", "c4", "d4", "eb4", "f4"], left: ("bb2", "f3", 5), lesson: 49),
        Position(key: -3, right: ["eb4", "f4", "g4", "ab4", "bb4"], left: ("eb3", "bb2", 1), lesson: 50),
        Position(key: -1, right: ["d4", "e4", "f4", "g4", "a4"], left: ("d3", "a3", 5), lesson: 51),
        Position(key: -2, right: ["g4", "a4", "bb4", "c5", "d5"], left: ("g3", "d3", 1), lesson: 52),
        Position(key: 2, right: ["b3", "c#4", "d4", "e4", "f#4"], left: ("b2", "f#3", 5), lesson: 53),
        Position(key: -4, right: ["ab4", "bb4", "c5", "db5", "eb5"], left: ("ab2", "eb3", 5), lesson: 71),
        Position(key: -4, right: ["f4", "g4", "ab4", "bb4", "c5"], left: ("f3", "c3", 1), lesson: 72),
        Position(key: 5, right: ["b4", "c#5", "d#5", "e5", "f#5"], left: ("b2", "f#3", 5), lesson: 73),
        Position(key: 4, right: ["c#4", "d#4", "e4", "f#4", "g#4"], left: ("c#3", "g#3", 5), lesson: 74),
    ]

    /// A new piece of four bars for someone who has reached `lesson`.
    public static func make(lesson: Int, seed: UInt64) -> Score {
        var random = SplitMix(seed: seed &+ UInt64(max(lesson, 1)) &* 0x9E37_79B9)
        let open = positions.filter { $0.lesson <= lesson }
        let position = open[random.next(open.count)]
        // Lessons 1 and 2 only know C, D and E.
        let range = lesson < 3 && position.lesson == 1 ? 3 : 5

        var meters: [(Int, Int)] = [(4, 4)]
        if lesson >= 7 { meters.append((3, 4)) }
        if lesson >= 13 { meters.append((2, 4)) }
        if lesson >= 31 { meters.append((6, 8)) }
        if lesson >= 63 { meters.append((9, 8)) }
        if lesson >= 64 { meters.append((3, 8)) }
        let meter = meters[random.next(meters.count)]
        let isCompound = meter.1 == 8
        let beats = Double(meter.0) * 4 / Double(meter.1)

        // Rhythm cells: lengths of notes, `nil` for a rest.
        let third = 1.0 / 3
        var cells: [[Double?]] = isCompound ? [[1.5], [1, 0.5], [0.5, 0.5, 0.5]] : [[1], [1], [2]]
        if !isCompound {
            if lesson >= 4 { cells.append([nil]) }
            if lesson >= 7, beats >= 3 { cells.append([3]) }
            if lesson >= 10 { cells += [[0.5, 0.5], [1.5, 0.5]] }
            if lesson >= 27 { cells.append([0.25, 0.25, 0.25, 0.25]) }
            if lesson >= 41 { cells.append([third, third, third]) }
        }
        let names: [Double: String] = [third: "e", 0.25: "s", 0.5: "e", 1: "q", 1.5: "q.", 2: "h", 3: "h.", 4: "w"]
        /// A note held for the whole bar; 9/8 needs a dotted half tied to a dotted quarter.
        func whole(_ pitch: String, finger: String) -> String {
            if let name = names[beats] { return pitch + name + finger }
            return pitch + "h." + finger + "~ " + pitch + "q."
        }

        var degree = 0
        var upper: [String] = []
        var fingered = false
        let bars = 4
        for bar in 0..<bars {
            var tokens: [String] = []
            if bar == bars - 1 {
                // End on the home note, held for the whole bar.
                tokens.append(whole(position.right[0], finger: fingered ? "" : "'1"))
            } else {
                var left = beats
                while left > 0.001 {
                    let fitting = cells.filter { cell in cell.reduce(0) { $0 + ($1 ?? 1) } <= left + 0.001 }
                    let cell = fitting[random.next(fitting.count)]
                    let isTriplet = cell.first == third
                    if isTriplet { tokens.append("3[") }
                    defer { if isTriplet { tokens.append("]") } }
                    for length in cell {
                        guard let length else { tokens.append("rq"); left -= 1; continue }
                        // Mostly steps, sometimes a skip, never out of the hand.
                        let moves = [0, 1, -1, 1, -1, 2, -2]
                        degree = min(max(degree + moves[random.next(moves.count)], 0), range - 1)
                        // Only the first note shows its finger: the rest is read from the staff.
                        tokens.append(position.right[degree] + (names[length] ?? "q") + (fingered ? "" : "'\(degree + 1)"))
                        fingered = true
                        left -= length
                    }
                }
            }
            upper.append(tokens.joined(separator: " "))
        }

        // From lesson 8 the left hand holds the home note or its fifth under each bar.
        var lower: String?
        if lesson >= 8 {
            lower = (0..<bars).map { bar in
                let note = bar == bars - 1 || bar == 0 || random.next(2) == 0 ? position.left.tonic : position.left.fifth
                return whole(note, finger: bar == 0 ? "'\(position.left.finger)" : "")
            }.joined(separator: " | ")
        }
        let id = "\(prefix)\(lesson)-\(seed)"
        // The parts are built to fit their bars, so this cannot fail; an empty bar would be a bug.
        return (try? Score(id: id, title: LKey("Đọc nhạc nhanh"), meter: meter, key: position.key, bpm: isCompound ? 84 : 72,
                           upper: upper.joined(separator: " | "), lower: lower))
            ?? (try! Score(id: id, title: LKey("Đọc nhạc nhanh"), upper: "c4w'1"))
    }
}

/// A small, fast random number generator that repeats for the same seed.
struct SplitMix {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A number from 0 up to `count` − 1.
    mutating func next(_ count: Int) -> Int { Int(next() % UInt64(max(count, 1))) }
}
