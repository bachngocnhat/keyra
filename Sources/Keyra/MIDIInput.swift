import CoreMIDI
import Foundation
import KeyraCore

/// Listens to every connected MIDI source and follows devices being plugged in or removed.
/// Callbacks are delivered on the main queue.
final class MIDIInput {
    var onEvent: ((NoteEvent, _ time: Double) -> Void)?
    /// Names of the connected keyboards, empty when there are none.
    var onSourcesChanged: (([String]) -> Void)?
    /// Called with a system error code when macOS refuses to set up MIDI.
    var onFailure: ((OSStatus) -> Void)?

    private var client = MIDIClientRef()
    private var port = MIDIPortRef()
    private var connected: [MIDIEndpointRef] = []

    func start() {
        guard client == 0 else { return }
        var status = MIDIClientCreateWithBlock("Keyra" as CFString, &client) { [weak self] message in
            guard message.pointee.messageID == .msgSetupChanged else { return }
            DispatchQueue.main.async { self?.reconnect() }
        }
        guard status == noErr else { onFailure?(status); return }
        status = MIDIInputPortCreateWithProtocol(client, "Input" as CFString, ._1_0, &port) { [weak self] list, _ in
            let now = ProcessInfo.processInfo.systemUptime
            let events = Self.events(in: list)
            guard !events.isEmpty else { return }
            DispatchQueue.main.async { events.forEach { self?.onEvent?($0, now) } }
        }
        guard status == noErr else { onFailure?(status); return }
        reconnect()
    }

    /// Looks for keyboards again; also runs by itself whenever a device is plugged in or removed.
    func reconnect() {
        guard port != 0 else { return }
        connected.forEach { MIDIPortDisconnectSource(port, $0) }
        connected = (0..<MIDIGetNumberOfSources()).map { MIDIGetSource($0) }.filter { $0 != 0 }
        connected.forEach { MIDIPortConnectSource(port, $0, nil) }
        onSourcesChanged?(connected.filter(Self.isKeyboard).map(Self.name))
    }

    /// The IAC bus is a link between apps on this Mac, not a device someone plugged in.
    private static func isKeyboard(_ source: MIDIEndpointRef) -> Bool {
        var isOffline: Int32 = 0
        MIDIObjectGetIntegerProperty(source, kMIDIPropertyOffline, &isOffline)
        var owner: Unmanaged<CFString>?
        MIDIObjectGetStringProperty(source, kMIDIPropertyDriverOwner, &owner)
        let driver = owner.map { $0.takeRetainedValue() as String } ?? ""
        return isOffline == 0 && !driver.contains("IAC")
    }

    private static func name(of source: MIDIEndpointRef) -> String {
        var value: Unmanaged<CFString>?
        MIDIObjectGetStringProperty(source, kMIDIPropertyDisplayName, &value)
        return value.map { $0.takeRetainedValue() as String } ?? "MIDI"
    }

    private static func events(in list: UnsafePointer<MIDIEventList>) -> [NoteEvent] {
        let wordsOffset = MemoryLayout<MIDIEventPacket>.offset(of: \MIDIEventPacket.words)!
        var events: [NoteEvent] = []
        for packet in list.unsafeSequence() {
            // Packets have variable length: read the words in place instead of copying the struct.
            let words = UnsafeRawPointer(packet).advanced(by: wordsOffset)
            for index in 0..<Int(packet.pointee.wordCount) {
                let word = words.loadUnaligned(fromByteOffset: index * 4, as: UInt32.self)
                if let event = MIDIParser.event(fromWord: word) { events.append(event) }
            }
        }
        return events
    }
}
