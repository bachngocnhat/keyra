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

/// Wait mode: only advances once every note of the step has been pressed.
public struct SequenceLesson: Sendable {
    public let steps: [Step]
    public private(set) var index = 0
    public private(set) var mistakes = 0
    /// Notes of the current step already pressed, so chords can be built one key at a time.
    public private(set) var collected: Set<Int> = []

    public init(steps: [Step]) { self.steps = steps }

    public var current: Step? { steps.indices.contains(index) ? steps[index] : nil }
    public var isFinished: Bool { index >= steps.count }

    @discardableResult
    public mutating func answer(_ note: Int) -> Bool {
        guard let current else { return false }
        guard current.notes.contains(note) else { mistakes += 1; return false }
        collected.insert(note)
        if collected.isSuperset(of: current.notes) {
            index += 1
            collected = []
        }
        return true
    }
}
