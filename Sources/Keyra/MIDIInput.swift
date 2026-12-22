import CoreMIDI
import Foundation
import KeyraCore

/// Listens to every connected MIDI source and follows devices being plugged in or removed.
/// Callbacks are delivered on the main queue.
final class MIDIInput {
    var onEvent: ((NoteEvent, _ time: Double) -> Void)?
    var onSourcesChanged: (([String]) -> Void)?

    private var client = MIDIClientRef()
    private var port = MIDIPortRef()
    private var connected: [MIDIEndpointRef] = []

    func start() {
        guard client == 0 else { return }
        MIDIClientCreateWithBlock("Keyra" as CFString, &client) { [weak self] message in
            guard message.pointee.messageID == .msgSetupChanged else { return }
            DispatchQueue.main.async { self?.reconnect() }
        }
        MIDIInputPortCreateWithProtocol(client, "Input" as CFString, ._1_0, &port) { [weak self] list, _ in
            let now = ProcessInfo.processInfo.systemUptime
            let events = Self.events(in: list)
            guard !events.isEmpty else { return }
            DispatchQueue.main.async { events.forEach { self?.onEvent?($0, now) } }
        }
        reconnect()
    }

    private func reconnect() {
        connected.forEach { MIDIPortDisconnectSource(port, $0) }
        connected = (0..<MIDIGetNumberOfSources()).map { MIDIGetSource($0) }.filter { $0 != 0 }
        connected.forEach { MIDIPortConnectSource(port, $0, nil) }
        onSourcesChanged?(connected.map(Self.name))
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
