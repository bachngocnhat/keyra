public enum NoteEvent: Equatable, Sendable {
    case on(note: Int, velocity: Int)
    case off(note: Int)
}

public enum MIDIParser {
    /// Decodes one 32-bit Universal MIDI Packet word carrying a MIDI 1.0 channel message.
    public static func event(fromWord word: UInt32) -> NoteEvent? {
        guard word >> 28 == 0x2 else { return nil }
        let status = (word >> 20) & 0xF
        let note = Int((word >> 8) & 0x7F)
        let velocity = Int(word & 0x7F)
        switch status {
        case 0x9: return velocity == 0 ? .off(note: note) : .on(note: note, velocity: velocity)
        case 0x8: return .off(note: note)
        default: return nil
        }
    }
}

/// Physical key positions (macOS virtual key codes), so Vietnamese input methods don't interfere.
public enum ComputerKeyMap {
    public static let octaveDownKey: UInt16 = 6  // Z
    public static let octaveUpKey: UInt16 = 7    // X

    /// A W S E D F T G Y H U J K O L P ; ' map to consecutive semitones starting at C.
    private static let keyCodes: [UInt16] = [0, 13, 1, 14, 2, 3, 17, 5, 16, 4, 32, 38, 40, 31, 37, 35, 41, 39]
    private static let labels = ["A", "W", "S", "E", "D", "F", "T", "G", "Y", "H", "U", "J", "K", "O", "L", "P", ";", "'"]

    public static func note(forKeyCode code: UInt16, baseNote: Int) -> Int? {
        keyCodes.firstIndex(of: code).map { baseNote + $0 }
    }

    public static func label(forNote note: Int, baseNote: Int) -> String? {
        let offset = note - baseNote
        return labels.indices.contains(offset) ? labels[offset] : nil
    }
}
