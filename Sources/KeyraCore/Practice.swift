/// "Find the note": any octave counts. Notes missed more often come up more often.
public struct NoteQuiz: Sendable {
    public private(set) var target: Int
    public private(set) var correct = 0
    public private(set) var wrong = 0
    public private(set) var streak = 0
    /// Weakness per pitch class: up on a miss, down on a first-try success.
    public private(set) var weakness: [Int: Int]
    private let pool: [Int]
    private var missedCurrent = false

    public init(includeBlackKeys: Bool, weakness: [Int: Int] = [:], roll: Double = .random(in: 0..<1)) {
        pool = (60...71).filter { includeBlackKeys || !Note.isBlack($0) }
        self.weakness = weakness
        target = pool[0]
        target = pick(excluding: nil, roll: roll)
    }

    public var accuracy: Double { correct + wrong == 0 ? 0 : Double(correct) / Double(correct + wrong) }

    @discardableResult
    public mutating func answer(_ note: Int, roll: Double = .random(in: 0..<1)) -> Bool {
        let pitch = Note.pitchClass(target)
        guard Note.pitchClass(note) == pitch else {
            wrong += 1
            streak = 0
            missedCurrent = true
            weakness[pitch] = min(weakness[pitch, default: 0] + 1, 8)
            return false
        }
        correct += 1
        if !missedCurrent {
            streak += 1
            weakness[pitch] = max(weakness[pitch, default: 0] - 1, 0)
        }
        missedCurrent = false
        target = pick(excluding: target, roll: roll)
        return true
    }

    private func pick(excluding: Int?, roll: Double) -> Int {
        let choices = pool.filter { $0 != excluding }
        let weights = choices.map { 1 + weakness[Note.pitchClass($0), default: 0] }
        var remaining = roll * Double(weights.reduce(0, +))
        for (note, weight) in zip(choices, weights) {
            remaining -= Double(weight)
            if remaining < 0 { return note }
        }
        return choices[choices.count - 1]
    }
}

/// Wait mode: the sequence only advances when the right key is pressed.
public struct SequenceLesson: Sendable {
    public struct Step: Equatable, Sendable {
        public let note: Int
        public let finger: Int
        public init(note: Int, finger: Int) { self.note = note; self.finger = finger }
    }

    public let steps: [Step]
    public private(set) var index = 0
    public private(set) var mistakes = 0

    public init(steps: [Step]) { self.steps = steps }

    public var current: Step? { steps.indices.contains(index) ? steps[index] : nil }
    public var isFinished: Bool { index >= steps.count }

    @discardableResult
    public mutating func answer(_ note: Int) -> Bool {
        guard let current else { return false }
        guard note == current.note else { mistakes += 1; return false }
        index += 1
        return true
    }

    /// C major up and down, right hand: 1-2-3, thumb under, 1-2-3-4-5.
    public static var cMajorRightHand: SequenceLesson {
        let notes = [60, 62, 64, 65, 67, 69, 71, 72]
        let fingers = [1, 2, 3, 1, 2, 3, 4, 5]
        let up = zip(notes, fingers).map { Step(note: $0, finger: $1) }
        return SequenceLesson(steps: up + up.dropLast().reversed())
    }
}
