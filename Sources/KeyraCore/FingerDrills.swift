/// One level of finger exercises, from first five-finger patterns to fast scales and arpeggios.
public struct DrillLevel: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let detail: String
    public let pieces: [Piece]
    /// Its patterns can be played in other keys with the same fingers.
    public var transposes = false
}

/// Builds the finger exercises. Notes are scale degrees of a key, so a pattern can be written once
/// and moved, mirrored for the left hand, or turned into a scale run.
public enum FingerDrills {
    public enum Side: Sendable { case right, left }

    static let major = [0, 2, 4, 5, 7, 9, 11]
    static let harmonicMinor = [0, 2, 3, 5, 7, 8, 11]

    /// The note `degree` steps up the scale from `base`, for any degree, negative ones included.
    static func note(_ degree: Int, base: Int, scale: [Int] = major) -> Int {
        let octave = Int((Double(degree) / Double(scale.count)).rounded(.down))
        return base + 12 * octave + scale[degree - octave * scale.count]
    }

    // MARK: Building blocks

    /// A five-finger or position pattern, written for the right hand as (degree, finger) per step.
    /// The left hand plays it mirrored with the same fingers: the right thumb's C is the left thumb's G.
    static func mirrored(_ cells: [[(Int, Int)]], side: Side, beats: Double) -> [Step] {
        let top = max(cells.flatMap { $0.map(\.0) }.max() ?? 4, 4)
        return cells.map { cell in
            let pairs = cell.map { degree, finger -> (Int, Int) in
                side == .right ? (note(degree, base: 60), finger) : (note(top - degree, base: 48), finger)
            }.sorted { $0.0 < $1.0 }
            return Step(pairs.map(\.0), fingers: pairs.map(\.1), beats: beats)
        }
    }

    /// A pattern given only as fingers, in the five-finger position on C.
    static func fingers(_ sequence: [Int], side: Side, beats: Double) -> [Step] {
        mirrored(sequence.map { [($0 - 1, $0)] }, side: side, beats: beats)
    }

    /// Both hands play the same fingers together, so they move in contrary motion.
    static func together(_ sequence: [Int], beats: Double) -> [Step] {
        zip(fingers(sequence, side: .left, beats: beats), fingers(sequence, side: .right, beats: beats)).map {
            Step($0.notes + $1.notes, fingers: $0.fingers + $1.fingers, beats: beats)
        }
    }

    /// A Hanon-style group moved up the white keys one step at a time and, if asked, back down.
    /// `offsets` use either 0 to 4 (five fingers) or 0 and 2 to 5 (a stretched hand).
    static func climbing(_ offsets: [Int], side: Side, groups: Int = 7, returns: Bool = true, beats: Double = 0.25) -> [Step] {
        let stretched = offsets.contains(5)
        func up(_ offset: Int) -> Int { offset == 0 ? 1 : stretched ? offset : offset + 1 }
        let base = side == .right ? 60 : 48
        var steps: [Step] = []
        for start in 0..<groups {
            for offset in offsets {
                steps.append(Step([note(start + offset, base: base)], fingers: [side == .right ? up(offset) : 6 - up(offset)], beats: beats))
            }
        }
        if returns {
            // Going down starts just above the top, or on it if the last group ended there,
            // and stops when the thumb comes back to the starting note.
            let reach = offsets.max()!
            let top = groups - 1 + reach + (offsets.last == reach ? 0 : 1)
            for start in stride(from: top, through: reach, by: -1) {
                for offset in offsets {
                    steps.append(Step([note(start - offset, base: base)], fingers: [side == .right ? 6 - up(offset) : up(offset)], beats: beats))
                }
            }
            steps.append(Step([base], fingers: [side == .right ? 1 : 5], beats: beats * 4))
        } else {
            steps.append(Step([note(groups, base: base)], fingers: [side == .right ? 1 : 5], beats: beats * 4))
        }
        return steps
    }

    /// Two octaves up and back down. `up` holds the fingers for the 15 notes going up.
    static func scale(root: Int, intervals: [Int] = major, up: [Int], beats: Double = 0.5) -> [Step] {
        let notes = (0..<15).map { note($0, base: root, scale: intervals) }
        let rising = zip(notes, up).map { Step([$0], fingers: [$1], beats: beats) }
        let falling = Array(rising.dropLast().reversed())
        return rising + falling.dropLast() + [Step(falling.last!.notes, fingers: falling.last!.fingers, beats: beats * 2)]
    }

    static let scaleRight = [1, 2, 3, 1, 2, 3, 4, 1, 2, 3, 1, 2, 3, 4, 5]
    static let scaleLeft = [5, 4, 3, 2, 1, 3, 2, 1, 4, 3, 2, 1, 3, 2, 1]
    static let scaleRightF = [1, 2, 3, 4, 1, 2, 3, 1, 2, 3, 4, 1, 2, 3, 4]

    /// A root-position triad broken over two octaves and back.
    static func arpeggio(root: Int, third: Int, side: Side, beats: Double = 0.5) -> [Step] {
        let notes = [0, third, 7, 12, 12 + third, 19, 24].map { root + $0 }
        let up = side == .right ? [1, 2, 3, 1, 2, 3, 5] : [5, 4, 2, 1, 4, 2, 1]
        let rising = zip(notes, up).map { Step([$0], fingers: [$1], beats: beats) }
        let falling = rising.dropLast().reversed().map { Step($0.notes, fingers: $0.fingers, beats: beats) }
        return rising + falling.dropLast() + [Step(falling.last!.notes, fingers: falling.last!.fingers, beats: beats * 2)]
    }

    /// One octave of semitones up and back, black keys with finger 3.
    static func chromatic(side: Side) -> [Step] {
        let base = side == .right ? 60 : 48
        // Up from C. The right hand uses 2 on F and C; the left uses 2 on E and B.
        let rightUp = [1, 3, 1, 3, 1, 2, 3, 1, 3, 1, 3, 1, 2]
        let leftUp = [1, 3, 1, 3, 2, 1, 3, 1, 3, 1, 3, 2, 1]
        let rising = (0...12).map { Step([base + $0], fingers: [(side == .right ? rightUp : leftUp)[$0]], beats: 0.5) }
        let rightDown = [2, 1, 3, 1, 3, 1, 3, 2, 1, 3, 1, 3, 1]
        let leftDown = [1, 2, 3, 1, 3, 1, 3, 1, 2, 3, 1, 3, 1]
        let falling = (0...12).map { Step([base + 12 - $0], fingers: [(side == .right ? rightDown : leftDown)[$0]], beats: $0 == 12 ? 1 : 0.5) }
        return rising + falling.dropFirst()
    }

    // MARK: Levels

    static func pair(_ id: String, _ title: String, _ detail: String, _ make: (Side) -> [Step]) -> [Piece] {
        [Piece(id: "\(id)-right", title: L("\(title), tay phải"), detail: detail, steps: make(.right)),
         Piece(id: "\(id)-left", title: L("\(title), tay trái"), detail: detail, steps: make(.left))]
    }

    public static func levels(classic: [Piece]) -> [DrillLevel] {
        func old(_ id: String) -> Piece { classic.first { $0.id == id }! }
        func repeated(_ sequence: [Int], _ times: Int) -> [Int] { Array(repeating: sequence, count: times).flatMap { $0 } + [sequence[0]] }

        let first = DrillLevel(id: "level-1", title: L("Cấp 1: Làm quen năm ngón"), detail: L("Mỗi ngón một phím ở thế Đô, chậm và đều"), pieces: [
            old("five-right"), old("five-left"),
        ] + pair("tap", L("Gõ từng ngón"), L("Mỗi ngón gõ bốn lần, các ngón khác nằm yên trên phím")) {
            fingers([1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 4, 4, 4, 4, 3, 3, 3, 3, 2, 2, 2, 2, 1, 1, 1, 1], side: $0, beats: 0.5)
        } + pair("down", L("Năm ngón đi xuống"), L("Bắt đầu từ ngón út, đi xuống rồi quay lên")) {
            fingers(repeated([5, 4, 3, 2, 1, 2, 3, 4], 2), side: $0, beats: 0.5)
        } + pair("pairs", L("Từng cặp ngón"), L("Hai ngón cạnh nhau thay phiên, nhấc ngón lên rõ ràng")) {
            fingers([1, 2, 1, 2, 2, 3, 2, 3, 3, 4, 3, 4, 4, 5, 4, 5, 5, 4, 5, 4, 4, 3, 4, 3, 3, 2, 3, 2, 2, 1, 2, 1], side: $0, beats: 0.5)
        } + pair("stairs", L("Bậc thang"), L("Lên ba nốt, lùi một nốt")) {
            fingers([1, 2, 3, 2, 3, 4, 3, 4, 5, 4, 3, 2, 1], side: $0, beats: 0.5)
        } + pair("five-walk", L("Năm ngón dời tay"), L("Chơi năm ngón rồi dời cả bàn tay lên một phím trắng")) {
            climbing([0, 1, 2, 3, 4, 3, 2, 1], side: $0, groups: 4, returns: false, beats: 0.5)
        } + [
            old("both-hands"),
            Piece(id: "contrary-five", title: L("Hai tay ngược chiều"), detail: L("Hai ngón cái cùng bắt đầu, hai tay đi ra xa rồi về"),
                  steps: together(repeated([1, 2, 3, 4, 5, 4, 3, 2], 2), beats: 1)),
            Piece(id: "alternate-five", title: L("Hai tay thay phiên"), detail: L("Tay trái một nốt, tay phải một nốt, cùng số ngón"),
                  steps: zip(fingers([1, 2, 3, 4, 5, 4, 3, 2, 1], side: .left, beats: 0.5), fingers([1, 2, 3, 4, 5, 4, 3, 2, 1], side: .right, beats: 0.5))
                      .flatMap { [$0, $1] }),
        ], transposes: true)

        let second = DrillLevel(id: "level-2", title: L("Cấp 2: Ngón độc lập"), detail: L("Mỗi ngón tự đi một mình, các ngón khác không bị kéo theo"), pieces: [
            old("thirds-right"),
            Piece(id: "thirds-left", title: L("Nhảy quãng ba, tay trái"), detail: L("Tập các ngón di chuyển độc lập"),
                  steps: fingers(repeated([1, 3, 2, 4, 3, 5, 4, 2], 2), side: .left, beats: 0.5)),
            old("weak-right"), old("weak-left"),
        ] + pair("pivot-thumb", L("Ngón cái làm trụ"), L("Ngón cái quay lại sau mỗi ngón, cổ tay không lắc")) {
            fingers([1, 2, 1, 3, 1, 4, 1, 5, 1, 4, 1, 3, 1, 2, 1], side: $0, beats: 0.5)
        } + pair("pivot-five", L("Ngón út làm trụ"), L("Ngón út đứng vững, không gập khớp đầu")) {
            fingers([5, 4, 5, 3, 5, 2, 5, 1, 5, 2, 5, 3, 5, 4, 5], side: $0, beats: 0.5)
        } + pair("skips", L("Nhảy ngón 1-4, 2-5"), L("Nhảy qua ngón ở giữa mà không nhấc cả bàn tay")) {
            fingers(repeated([1, 4, 2, 5, 1, 4, 2, 5, 5, 2, 4, 1, 5, 2, 4, 1], 1), side: $0, beats: 0.5)
        } + pair("odd-even", L("Ngón lẻ, ngón chẵn"), L("Ba ngón 1-3-5 rồi hai ngón 2-4")) {
            fingers([1, 3, 5, 3, 1, 3, 5, 3, 2, 4, 2, 4, 2, 4, 2, 4, 1], side: $0, beats: 0.5)
        } + pair("same-key", L("Đổi ngón trên một phím"), L("Ngón 4-3-2-1 lần lượt trên cùng một phím")) {
            mirrored((0...4).reversed().flatMap { degree in [4, 3, 2, 1].map { [(degree, $0)] } }, side: $0, beats: 0.5)
        } + pair("doubles", L("Hai nốt cùng lúc"), L("Hai ngón bấm cùng lúc, hai nốt kêu đều nhau")) {
            mirrored([[(0, 1), (2, 3)], [(1, 2), (3, 4)], [(2, 3), (4, 5)], [(1, 2), (3, 4)]] + [[(0, 1), (2, 3)], [(1, 2), (3, 4)], [(2, 3), (4, 5)], [(1, 2), (3, 4)], [(0, 1), (2, 3)]], side: $0, beats: 1)
        } + pair("open-close", L("Mở và khép bàn tay"), L("Ngón 1 và 5 cùng lúc, rồi khép dần vào giữa")) {
            mirrored([[(0, 1), (4, 5)], [(1, 2), (3, 4)], [(2, 3)], [(1, 2), (3, 4)], [(0, 1), (4, 5)], [(1, 2), (3, 4)], [(2, 3)], [(1, 2), (3, 4)], [(0, 1), (4, 5)]], side: $0, beats: 1)
        }, transposes: true)

        let patterns: [[Int]] = [
            [0, 2, 5, 4, 3, 4, 3, 2], [0, 2, 3, 5, 4, 3, 2, 3], [0, 2, 0, 3, 0, 4, 0, 5], [0, 5, 4, 5, 3, 4, 2, 3],
            [0, 5, 4, 5, 3, 5, 2, 5], [0, 2, 1, 3, 2, 4, 3, 4], [0, 2, 4, 3, 1, 3, 2, 1], [0, 2, 3, 2, 4, 3, 5, 4], [0, 4, 3, 2, 1, 2, 3, 4],
        ]
        let third = DrillLevel(id: "level-3", title: L("Cấp 3: Chạy ngón kiểu Hanon"), detail: L("Một mẫu tám nốt dời dần lên rồi xuống, chơi chậm trước khi nhanh"), pieces:
            [old("hanon-right"), old("hanon-left")] + patterns.enumerated().flatMap { index, pattern in
                pair("run-\(index + 2)", L("Mẫu chạy ngón \(index + 2)"), L("Đi lên rồi đi xuống, mỗi ngón chạm phím rõ ràng")) {
                    climbing(pattern, side: $0)
                }
            }, transposes: true)

        // Id, name, right-hand and left-hand starting notes, scale, and right-hand fingers going up.
        let scales: [(String, String, Int, Int, [Int], [Int])] = [
            ("c", L("Đô trưởng"), 60, 48, major, scaleRight), ("g", L("Sol trưởng"), 67, 43, major, scaleRight),
            ("d", L("Rê trưởng"), 62, 50, major, scaleRight), ("a", L("La trưởng"), 69, 45, major, scaleRight),
            ("e", L("Mi trưởng"), 64, 52, major, scaleRight), ("f", L("Fa trưởng"), 65, 41, major, scaleRightF),
            ("am", L("La thứ hoà âm"), 69, 45, harmonicMinor, scaleRight), ("em", L("Mi thứ hoà âm"), 64, 52, harmonicMinor, scaleRight),
            ("dm", L("Rê thứ hoà âm"), 62, 50, harmonicMinor, scaleRight),
        ]
        let fourth = DrillLevel(id: "level-4", title: L("Cấp 4: Luồn ngón và âm giai"), detail: L("Ngón cái luồn dưới, ngón 3 và 4 vắt qua, bàn tay đi xa"), pieces: [
            old("thumb-under"),
            Piece(id: "thumb-under-left", title: L("Luồn ngón cái, tay trái"), detail: L("Luồn ngón 1 dưới ngón 3, không nhấc khuỷu tay"),
                  steps: mirrored(zip([0, 1, 2, 3, 2, 1, 0, 1, 2, 3, 4, 3, 2, 1, 0], [1, 2, 3, 1, 3, 2, 1, 2, 3, 1, 2, 1, 3, 2, 1]).map { [($0, $1)] }, side: .left, beats: 0.5)),
        ] + pair("thumb-four", L("Luồn ngón cái dưới ngón 4"), L("Ngón cái đi sẵn dưới lòng bàn tay trước khi tới phím")) {
            mirrored(zip([0, 1, 2, 3, 4, 3, 2, 1, 0], [1, 2, 3, 4, 1, 4, 3, 2, 1]).map { [($0, $1)] }, side: $0, beats: 0.5)
        } + [
            Piece(id: "contrary-scale", title: L("Âm giai ngược chiều"), detail: L("Đô trưởng, hai tay đi ra xa rồi về, cùng số ngón"), steps: {
                let up = [1, 2, 3, 1, 2, 3, 4, 5]
                let rising = (0..<8).map { Step([note(-$0, base: 48), note($0, base: 60)], fingers: [up[$0], up[$0]], beats: 0.5) }
                return rising + rising.dropLast().reversed()
            }()),
        ] + scales.flatMap { id, name, right, left, intervals, fingers in
            [Piece(id: "scale2-\(id)-right", title: L("Âm giai \(name), tay phải"), detail: L("Hai quãng tám lên và xuống"),
                   steps: scale(root: right, intervals: intervals, up: fingers)),
             Piece(id: "scale2-\(id)-left", title: L("Âm giai \(name), tay trái"), detail: L("Hai quãng tám lên và xuống"),
                   steps: scale(root: left, intervals: intervals, up: scaleLeft))]
        })

        // Id, name, right-hand and left-hand roots, and the third above the root in semitones.
        let triads: [(String, String, Int, Int, Int)] = [
            ("c", L("Đô trưởng"), 60, 48, 4), ("g", L("Sol trưởng"), 67, 43, 4), ("f", L("Fa trưởng"), 65, 41, 4),
            ("am", L("La thứ"), 69, 45, 3), ("dm", L("Rê thứ"), 62, 50, 3), ("em", L("Mi thứ"), 64, 52, 3),
        ]
        let fifth = DrillLevel(id: "level-5", title: L("Cấp 5: Hợp âm, rải và quãng"), detail: L("Bàn tay mở rộng, nhảy xa và bấm nhiều nốt cùng lúc"), pieces: [
            old("arpeggio-right"), old("arpeggio-left"),
        ] + triads.flatMap { id, name, right, left, third in
            [Piece(id: "arp2-\(id)-right", title: L("Rải \(name), tay phải"), detail: L("Hai quãng tám, ngón cái luồn mềm"),
                   steps: arpeggio(root: right, third: third, side: .right)),
             Piece(id: "arp2-\(id)-left", title: L("Rải \(name), tay trái"), detail: L("Hai quãng tám, ngón cái luồn mềm"),
                   steps: arpeggio(root: left, third: third, side: .left))]
        } + [
            Piece(id: "inversions-right", title: L("Đảo hợp âm, tay phải"), detail: L("Đô trưởng thế gốc, đảo 1, đảo 2 rồi lên quãng tám"),
                  steps: [([60, 64, 67], [1, 3, 5]), ([64, 67, 72], [1, 2, 5]), ([67, 72, 76], [1, 3, 5]), ([72, 76, 79], [1, 3, 5]),
                          ([67, 72, 76], [1, 3, 5]), ([64, 67, 72], [1, 2, 5]), ([60, 64, 67], [1, 3, 5])].map { Step($0.0, fingers: $0.1, beats: $0.0 == [60, 64, 67] ? 2 : 1) }),
            Piece(id: "inversions-left", title: L("Đảo hợp âm, tay trái"), detail: L("Đô trưởng thế gốc, đảo 1, đảo 2 rồi lên quãng tám"),
                  steps: [([48, 52, 55], [5, 3, 1]), ([52, 55, 60], [5, 3, 1]), ([55, 60, 64], [5, 2, 1]), ([60, 64, 67], [5, 3, 1]),
                          ([55, 60, 64], [5, 2, 1]), ([52, 55, 60], [5, 3, 1]), ([48, 52, 55], [5, 3, 1])].map { Step($0.0, fingers: $0.1, beats: $0.0 == [48, 52, 55] ? 2 : 1) }),
            Piece(id: "alberti-left", title: L("Bass Alberti, tay trái"), detail: L("Thấp, cao, giữa, cao, cổ tay xoay nhẹ"),
                  steps: [([48, 55, 52, 55], [5, 1, 3, 1]), ([48, 57, 53, 57], [5, 1, 2, 1]), ([47, 55, 50, 55], [5, 1, 3, 1]), ([48, 55, 52, 55], [5, 1, 3, 1])]
                      .flatMap { chord in (0..<2).flatMap { _ in zip(chord.0, chord.1).map { Step([$0], fingers: [$1], beats: 0.5) } } } + [Step([48], fingers: [5], beats: 2)]),
            Piece(id: "alberti-right", title: L("Hợp âm rải kiểu Alberti, tay phải"), detail: L("Thấp, cao, giữa, cao, cổ tay xoay nhẹ"),
                  steps: [([60, 67, 64, 67], [1, 5, 3, 5]), ([60, 69, 65, 69], [1, 5, 4, 5]), ([59, 67, 62, 67], [1, 5, 2, 5]), ([60, 67, 64, 67], [1, 5, 3, 5])]
                      .flatMap { chord in (0..<2).flatMap { _ in zip(chord.0, chord.1).map { Step([$0], fingers: [$1], beats: 0.5) } } } + [Step([60], fingers: [1], beats: 2)]),
        ] + pair("octaves", L("Quãng tám"), L("Ngón 1 và 5 mở rộng, cổ tay nảy nhẹ")) { side in
            [0, 1, 2, 3, 4, 3, 2, 1, 0].map { degree in
                let low = note(degree, base: side == .right ? 60 : 36)
                return Step([low, low + 12], fingers: side == .right ? [1, 5] : [5, 1], beats: degree == 0 ? 2 : 1)
            }
        } + pair("double-thirds", L("Quãng ba kép"), L("Hai nốt cùng lúc, dời dần lên rồi xuống")) {
            let group: [[(Int, Int)]] = [[(0, 1), (2, 3)], [(1, 2), (3, 4)], [(2, 3), (4, 5)], [(1, 2), (3, 4)]]
            let shifted = (0..<4).flatMap { start in group.map { $0.map { ($0.0 + start, $0.1) } } }
            return mirrored(shifted + [[(4, 1), (6, 3)]], side: $0, beats: 0.5)
        } + [
            Piece(id: "oom-pah-left", title: L("Bass và hợp âm, tay trái"), detail: L("Nhảy từ nốt trầm lên hợp âm, mắt không nhìn tay"),
                  steps: [(36, [48, 52, 55]), (43, [47, 50, 55]), (41, [48, 53, 57]), (43, [47, 50, 55]), (36, [48, 52, 55])].flatMap { bass, chord in
                      [Step([bass], fingers: [5], beats: 1), Step(chord, fingers: [5, 3, 1], beats: 1), Step(chord, fingers: [5, 3, 1], beats: 1)]
                  }),
        ])

        let trills: [(Int, Int)] = [(1, 2), (2, 3), (3, 4), (4, 5)]
        let sixth = DrillLevel(id: "level-6", title: L("Cấp 6: Tốc độ và sức bền"), detail: L("Chơi nhanh mà vẫn đều, tăng tốc độ từng chút một"), pieces:
            trills.flatMap { a, b in
                pair("trill-\(a)\(b)", L("Láy ngón \(a)-\(b)"), L("Hai ngón thay nhau thật nhanh và đều")) {
                    fingers(repeated([a, b], 8), side: $0, beats: 0.25)
                }
            } + pair("repeat", L("Nốt lặp đổi ngón"), L("Mỗi phím bốn lần với ngón 4-3-2-1, nhẹ và nhanh")) {
                mirrored((0...4).reversed().flatMap { degree in [4, 3, 2, 1].map { [(degree, $0)] } }, side: $0, beats: 0.25)
            } + pair("chromatic", L("Âm giai nửa cung"), L("Phím đen ngón 3, phím trắng ngón 1 hoặc 2")) { chromatic(side: $0) }
            + [
                Piece(id: "hanon-both", title: L("Hanon số 1, hai tay"), detail: L("Hai tay cách một quãng tám, lên rồi xuống"),
                      steps: zip(climbing([0, 2, 3, 4, 5, 4, 3, 2], side: .left), climbing([0, 2, 3, 4, 5, 4, 3, 2], side: .right)).map {
                          Step($0.notes + $1.notes, fingers: $0.fingers + $1.fingers, beats: $1.beats)
                      }),
            ] + [2, 3].map { number in
                Piece(id: "run-\(number)-both", title: L("Mẫu chạy ngón \(number), hai tay"), detail: L("Hai tay cách một quãng tám, lên rồi xuống"),
                      steps: zip(climbing(patterns[number - 2], side: .left), climbing(patterns[number - 2], side: .right)).map {
                          Step($0.notes + $1.notes, fingers: $0.fingers + $1.fingers, beats: $1.beats)
                      })
            } + [
                Piece(id: "scale2-c-both", title: L("Âm giai Đô trưởng, hai tay"), detail: L("Hai quãng tám, hai ngón cái luồn cùng lúc"),
                      steps: zip(scale(root: 48, up: scaleLeft), scale(root: 60, up: scaleRight)).map {
                          Step($0.notes + $1.notes, fingers: $0.fingers + $1.fingers, beats: $1.beats)
                      }),
                Piece(id: "scale2-g-both", title: L("Âm giai Sol trưởng, hai tay"), detail: L("Hai quãng tám, nhớ Fa thăng ở cả hai tay"),
                      steps: zip(scale(root: 43, up: scaleLeft), scale(root: 55, up: scaleRight)).map {
                          Step($0.notes + $1.notes, fingers: $0.fingers + $1.fingers, beats: $1.beats)
                      }),
                Piece(id: "arp2-c-both", title: L("Rải Đô trưởng, hai tay"), detail: L("Hai quãng tám, hai tay cách một quãng tám"),
                      steps: zip(arpeggio(root: 48, third: 4, side: .left), arpeggio(root: 60, third: 4, side: .right)).map {
                          Step($0.notes + $1.notes, fingers: $0.fingers + $1.fingers, beats: $1.beats)
                      }),
            ])

        return [first, second, third, fourth, fifth, sixth]
    }

    /// A short warm-up before a lesson: the next new exercises at the learner's level and one to review.
    /// `day` picks a different review each day.
    public static func warmUp(levels: [DrillLevel], completed: Set<String>, day: Int, count: Int = 3) -> [Piece] {
        let all = levels.flatMap(\.pieces)
        let level = levels.first { $0.pieces.contains { !completed.contains($0.id) } } ?? levels.last!
        var chosen = Array(level.pieces.filter { !completed.contains($0.id) }.prefix(count - 1))
        let known = all.filter { completed.contains($0.id) }
        if !known.isEmpty {
            chosen.append(known[((day % known.count) + known.count) % known.count])
        }
        for piece in level.pieces where chosen.count < count && !chosen.contains(where: { $0.id == piece.id }) {
            chosen.append(piece)
        }
        return chosen
    }
}
