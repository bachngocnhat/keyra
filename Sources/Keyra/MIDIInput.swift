import CoreMIDI
import Foundation
import KeyraCore

/// Listens to every connected MIDI source and follows devices being plugged in or removed.
/// Callbacks are delivered on the main queue.
final class MIDIInput {
    var onEvent: ((NoteEvent, _ time: Double) -> Void)?
    /// Called on CoreMIDI's own thread as soon as an event arrives, before `onEvent`.
    /// Must be safe to call from any thread; used to start the sound without waiting for the main thread.
    var onEventImmediately: (@Sendable (NoteEvent) -> Void)?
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
            // Read both clocks together, then date each packet by its own stamp.
            let hostNow = mach_absolute_time()
            let uptimeNow = ProcessInfo.processInfo.systemUptime
            let events = Self.events(in: list) { stamp in
                MIDIClock.time(stamp: stamp, hostNow: hostNow, uptimeNow: uptimeNow, secondsPerTick: Self.secondsPerTick)
            }
            guard !events.isEmpty else { return }
            if let immediate = self?.onEventImmediately { events.forEach { immediate($0.event) } }
            DispatchQueue.main.async { events.forEach { self?.onEvent?($0.event, $0.time) } }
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

    private static let secondsPerTick: Double = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return Double(info.numer) / Double(info.denom) / 1_000_000_000
    }()

    private static func events(in list: UnsafePointer<MIDIEventList>,
                               time: (MIDITimeStamp) -> Double) -> [(event: NoteEvent, time: Double)] {
        let wordsOffset = MemoryLayout<MIDIEventPacket>.offset(of: \MIDIEventPacket.words)!
        var events: [(event: NoteEvent, time: Double)] = []
        for packet in list.unsafeSequence() {
            let packetTime = time(packet.pointee.timeStamp)
            // Packets have variable length: read the words in place instead of copying the struct.
            let words = UnsafeRawPointer(packet).advanced(by: wordsOffset)
            for index in 0..<Int(packet.pointee.wordCount) {
                let word = words.loadUnaligned(fromByteOffset: index * 4, as: UInt32.self)
                if let event = MIDIParser.event(fromWord: word) { events.append((event, packetTime)) }
            }
        }
        return events
    }
}
