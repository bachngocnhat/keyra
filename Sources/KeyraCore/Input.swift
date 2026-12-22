public enum NoteEvent: Equatable, Sendable {
    case on(note: Int, velocity: Int)
    case off(note: Int)
    case pedal(down: Bool)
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
        case 0xB where note == 64: return .pedal(down: velocity >= 64)
        default: return nil
        }
    }
}
