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

/// Turns CoreMIDI packet timestamps into the app's clock (`ProcessInfo.systemUptime`).
public enum MIDIClock {
    /// - Parameters:
    ///   - stamp: the packet's host-time stamp; 0 means "now".
    ///   - hostNow: host time when the packet list was received.
    ///   - uptimeNow: `systemUptime` read at the same moment as `hostNow`.
    ///   - secondsPerTick: length of one host-time tick.
    public static func time(stamp: UInt64, hostNow: UInt64, uptimeNow: Double, secondsPerTick: Double) -> Double {
        guard stamp != 0, stamp <= hostNow else { return uptimeNow }
        let age = Double(hostNow - stamp) * secondsPerTick
        // A stamp older than a second is not trustworthy, for example from a driver with its own clock.
        return age < 1 ? uptimeNow - age : uptimeNow
    }
}
