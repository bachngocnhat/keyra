public struct Step: Equatable, Sendable {
    public let notes: [Int]
    /// Suggested fingers matching `notes`; empty when there is no suggestion.
    public let fingers: [Int]
    public let beats: Double

    public init(_ notes: [Int], fingers: [Int] = [], beats: Double = 1) {
        self.notes = notes; self.fingers = fingers; self.beats = beats
    }
}

/// Anything that can be practised step by step, demonstrated, or played in the falling-notes game.
public struct Piece: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let detail: String
    public let steps: [Step]

    public init(id: String, title: String, detail: String = "", steps: [Step]) {
        self.id = id; self.title = title; self.detail = detail; self.steps = steps
    }

    public func recorded(bpm: Double) -> [RecordedNote] {
        var time = 0.0
        var result: [RecordedNote] = []
        for step in steps {
            let length = step.beats * 60 / bpm
            result += step.notes.map { RecordedNote(note: $0, velocity: 85, start: time, duration: max(length * 0.92, 0.05)) }
            time += length
        }
        return result
    }

    /// Groups notes that start together into chords. Plays back at the original speed at 120 BPM.
    public init(id: String, title: String, recorded: [RecordedNote]) {
        var groups: [(start: Double, notes: [RecordedNote])] = []
        for note in recorded.sorted(by: { ($0.start, $0.note) < ($1.start, $1.note) }) {
            if let last = groups.last, note.start - last.start < 0.04 {
                groups[groups.count - 1].notes.append(note)
            } else {
                groups.append((note.start, [note]))
            }
        }
        let steps = groups.indices.map { index -> Step in
            let group = groups[index]
            let end = index + 1 < groups.count ? groups[index + 1].start : group.start + (group.notes.map(\.duration).max() ?? 0.5)
            return Step(Array(Set(group.notes.map(\.note))).sorted(), beats: max((end - group.start) * 2, 0.05))
        }
        self.init(id: id, title: title, detail: L("\(steps.count) bước"), steps: steps)
    }
}

public enum Library {
    private static func line(_ notes: [Int], _ fingers: [Int], beats: Double = 0.5) -> [Step] {
        zip(notes, fingers).map { Step([$0], fingers: [$1], beats: beats) }
    }

    private static func shifted(_ pattern: [Int], over degrees: [Int], base: Int) -> [Int] {
        let major = [0, 2, 4, 5, 7, 9, 11]
        return degrees.flatMap { degree in
            pattern.map { step in
                let index = degree + step
                return base + major[index % 7] + 12 * (index / 7)
            }
        }
    }

    private static func repeated(_ fingers: [Int], _ count: Int) -> [Int] {
        Array(repeating: fingers, count: count).flatMap { $0 }
    }

    /// Every finger exercise, level by level. Fingers: 1 = thumb, 5 = little finger.
    public static var exercises: [Piece] { exerciseLevels.flatMap(\.pieces) }

    /// Finger exercises grouped from first steps to advanced.
    public static var exerciseLevels: [DrillLevel] { FingerDrills.levels(classic: classicExercises) }

    /// The first exercises, kept with their ids so progress and milestones carry over.
    static var classicExercises: [Piece] {
        let up = [0, 1, 2, 3, 4, 3, 2, 1]
        let hanon = [0, 2, 3, 4, 5, 4, 3, 2]
        let thirds = [0, 2, 1, 3, 2, 4, 3, 1]
        return [
            Piece(id: "five-right", title: L("Năm ngón, tay phải"), detail: L("Giữ bàn tay cong tròn, mỗi ngón một phím"),
                  steps: line(shifted(up, over: [0, 0], base: 60) + [60], repeated([1, 2, 3, 4, 5, 4, 3, 2], 2) + [1])),
            Piece(id: "five-left", title: L("Năm ngón, tay trái"), detail: L("Bắt đầu bằng ngón út"),
                  steps: line(shifted(up, over: [0, 0], base: 48) + [48], repeated([5, 4, 3, 2, 1, 2, 3, 4], 2) + [5])),
            Piece(id: "thirds-right", title: L("Nhảy quãng ba, tay phải"), detail: L("Tập các ngón di chuyển độc lập"),
                  steps: line(shifted(thirds, over: [0, 0], base: 60) + [60], repeated([1, 3, 2, 4, 3, 5, 4, 2], 2) + [1])),
            Piece(id: "weak-right", title: L("Ngón 4 và 5, tay phải"), detail: L("Hai ngón yếu nhất, chơi chậm và nhẹ"),
                  steps: line([65, 67, 65, 67, 65, 67, 64, 67, 64, 67, 65, 67, 65, 64, 62, 60], [4, 5, 4, 5, 4, 5, 3, 5, 3, 5, 4, 5, 4, 3, 2, 1])),
            Piece(id: "weak-left", title: L("Ngón 4 và 5, tay trái"), detail: L("Thả lỏng cổ tay"),
                  steps: line([50, 48, 50, 48, 50, 48, 52, 48, 52, 48, 50, 48, 50, 52, 53, 55], [4, 5, 4, 5, 4, 5, 3, 5, 3, 5, 4, 5, 4, 3, 2, 1])),
            Piece(id: "thumb-under", title: L("Luồn ngón cái, tay phải"), detail: L("Luồn ngón 1 dưới ngón 3, không nhấc khuỷu tay"),
                  steps: line([60, 62, 64, 65, 64, 62, 60, 62, 64, 65, 67, 65, 64, 62, 60], [1, 2, 3, 1, 3, 2, 1, 2, 3, 1, 2, 1, 3, 2, 1])),
            Piece(id: "hanon-right", title: L("Hanon số 1, tay phải"), detail: L("Phần đi lên, mở rộng bàn tay"),
                  steps: line(shifted(hanon, over: Array(0..<7), base: 60) + [72], repeated([1, 2, 3, 4, 5, 4, 3, 2], 7) + [1], beats: 0.25)),
            Piece(id: "hanon-left", title: L("Hanon số 1, tay trái"), detail: L("Phần đi lên, giữ đều từng ngón"),
                  steps: line(shifted(hanon, over: Array(0..<7), base: 48) + [60], repeated([5, 4, 3, 2, 1, 2, 3, 4], 7) + [5], beats: 0.25)),
            Piece(id: "arpeggio-right", title: L("Hợp âm rải, tay phải"), detail: L("Đô trưởng, một quãng tám"),
                  steps: line([60, 64, 67, 72, 67, 64, 60], [1, 2, 3, 5, 3, 2, 1])),
            Piece(id: "arpeggio-left", title: L("Hợp âm rải, tay trái"), detail: L("Đô trưởng, một quãng tám"),
                  steps: line([48, 52, 55, 60, 55, 52, 48], [5, 4, 2, 1, 2, 4, 5])),
            Piece(id: "both-hands", title: L("Hai tay cùng lúc"), detail: L("Hai tay cùng nốt, cách một quãng tám"),
                  steps: zip([0, 2, 4, 5, 7, 5, 4, 2, 0], zip([5, 4, 3, 2, 1, 2, 3, 4, 5], [1, 2, 3, 4, 5, 4, 3, 2, 1])).map {
                      Step([48 + $0, 60 + $0], fingers: [$1.0, $1.1])
                  }),
        ]
    }

    private static func melody(_ notes: [(Int, Double)]) -> [Step] { notes.map { Step([$0.0], beats: $0.1) } }

    /// Traditional or long out-of-copyright melodies.
    public static var songs: [Piece] { [
        Piece(id: "twinkle", title: L("Twinkle Twinkle"), detail: L("Dễ, dân ca Pháp"), steps: melody([
            (60, 1), (60, 1), (67, 1), (67, 1), (69, 1), (69, 1), (67, 2), (65, 1), (65, 1), (64, 1), (64, 1), (62, 1), (62, 1), (60, 2),
            (67, 1), (67, 1), (65, 1), (65, 1), (64, 1), (64, 1), (62, 2), (67, 1), (67, 1), (65, 1), (65, 1), (64, 1), (64, 1), (62, 2),
            (60, 1), (60, 1), (67, 1), (67, 1), (69, 1), (69, 1), (67, 2), (65, 1), (65, 1), (64, 1), (64, 1), (62, 1), (62, 1), (60, 2),
        ])),
        Piece(id: "ode", title: L("Khúc hoan ca"), detail: L("Dễ, Beethoven"), steps: melody([
            (64, 1), (64, 1), (65, 1), (67, 1), (67, 1), (65, 1), (64, 1), (62, 1), (60, 1), (60, 1), (62, 1), (64, 1), (64, 1.5), (62, 0.5), (62, 2),
            (64, 1), (64, 1), (65, 1), (67, 1), (67, 1), (65, 1), (64, 1), (62, 1), (60, 1), (60, 1), (62, 1), (64, 1), (62, 1.5), (60, 0.5), (60, 2),
        ])),
        Piece(id: "frere", title: L("Frère Jacques"), detail: L("Dễ, dân ca Pháp"), steps: melody([
            (60, 1), (62, 1), (64, 1), (60, 1), (60, 1), (62, 1), (64, 1), (60, 1), (64, 1), (65, 1), (67, 2), (64, 1), (65, 1), (67, 2),
            (67, 0.5), (69, 0.5), (67, 0.5), (65, 0.5), (64, 1), (60, 1), (67, 0.5), (69, 0.5), (67, 0.5), (65, 0.5), (64, 1), (60, 1),
            (60, 1), (55, 1), (60, 2), (60, 1), (55, 1), (60, 2),
        ])),
        Piece(id: "jingle", title: L("Jingle Bells"), detail: L("Vừa, điệp khúc"), steps: melody([
            (64, 1), (64, 1), (64, 2), (64, 1), (64, 1), (64, 2), (64, 1), (67, 1), (60, 1.5), (62, 0.5), (64, 4),
            (65, 1), (65, 1), (65, 1.5), (65, 0.5), (65, 1), (64, 1), (64, 1), (64, 0.5), (64, 0.5), (64, 1), (62, 1), (62, 1), (64, 1), (62, 2), (67, 2),
        ])),
    ] }
}

/// Which hand plays. Notes from middle C up belong to the right hand.
public enum Hand: String, CaseIterable, Sendable {
    case both, right, left

    public func includes(_ note: Int) -> Bool {
        switch self {
        case .both: true
        case .right: note >= 60
        case .left: note < 60
        }
    }
}

extension Piece {
    /// Only the notes for `hand`. Steps left empty are dropped, and their time goes to the step before.
    public func part(_ hand: Hand) -> Piece {
        guard hand != .both else { return self }
        var kept: [Step] = []
        for step in steps {
            let pairs = step.notes.indices.filter { hand.includes(step.notes[$0]) }
            if pairs.isEmpty {
                if let last = kept.popLast() { kept.append(Step(last.notes, fingers: last.fingers, beats: last.beats + step.beats)) }
                continue
            }
            let fingers = step.fingers.count == step.notes.count ? pairs.map { step.fingers[$0] } : []
            kept.append(Step(pairs.map { step.notes[$0] }, fingers: fingers, beats: step.beats))
        }
        return Piece(id: id, title: title, detail: detail, steps: kept)
    }
}
