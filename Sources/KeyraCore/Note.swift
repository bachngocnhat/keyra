public enum NoteNaming: String, CaseIterable, Codable, Sendable {
    case letters, solfege
}

/// Helpers for MIDI note numbers (60 = C4, middle C).
public enum Note {
    private static let letters = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]
    private static let solfege = [LKey("Đô"), LKey("Đô♯"), LKey("Rê"), LKey("Rê♯"), LKey("Mi"), LKey("Fa"), LKey("Fa♯"), LKey("Sol"), LKey("Sol♯"), LKey("La"), LKey("La♯"), LKey("Si")]

    public static func pitchClass(_ note: Int) -> Int { ((note % 12) + 12) % 12 }

    public static func isBlack(_ note: Int) -> Bool { [1, 3, 6, 8, 10].contains(pitchClass(note)) }

    public static func name(_ note: Int, naming: NoteNaming = .letters) -> String {
        naming == .letters ? letters[pitchClass(note)] : tr(solfege[pitchClass(note)])
    }

    public static func nameWithOctave(_ note: Int) -> String { "\(name(note))\(note / 12 - 1)" }
}
