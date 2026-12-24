import AVFoundation
import KeyraCore
import os

/// Plays notes, bass and drums through Apple's sampler, using the General MIDI sounds built into macOS by default.
/// The main sound can instead come from an instrument plug-in (Audio Unit) the learner installed.
///
/// Notes can be started and stopped from any thread, so key presses from the MIDI thread sound
/// without waiting for the main thread. Everything else is called on the main thread.
final class AudioEngine: @unchecked Sendable {
    /// What the note methods read and change, guarded by `live`.
    private struct Live {
        var holders = SoundHolders()
        var splitNote: Int?
        var pads: [Int: AVAudioPlayer] = [:]
        /// Plays the main sound instead of the sampler while set.
        var plugin: AVAudioUnitMIDIInstrument?
        /// A second sound played with the main one, such as strings under the piano.
        var hasLayer = false
        /// The app's own playing (accompaniment, demos) uses its own sound while set.
        var hasBacking = false
        /// Keys from the MIDI keyboard stay silent here, because the piano makes its own sound.
        var keyboardIsSilent = false
    }

    private let live = OSAllocatedUnfairLock(uncheckedState: Live())

    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private let bass = AVAudioUnitSampler()
    private let drums = AVAudioUnitSampler()
    private let layerSampler = AVAudioUnitSampler()
    private let backingSampler = AVAudioUnitSampler()
    private let mixer = AVAudioMixerNode()
    private let echoUnit = AVAudioUnitDelay()
    private let reverbUnit = AVAudioUnitReverb()
    private var capture: AVAudioFile?
    /// The plug-in in use, if any. Main thread.
    private(set) var pluginUnit: AVAudioUnit?

    /// Notes below this play the bass sound; nil turns the split off.
    var splitNote: Int? {
        get { live.withLockUnchecked { $0.splitNote } }
        set { live.withLockUnchecked { $0.splitNote = newValue } }
    }

    private static let systemBank = URL(
        fileURLWithPath: "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")
    private static let melodicBank: UInt8 = 0x79
    private static let percussionBank: UInt8 = 0x78

    init() {
        for node in [sampler, bass, drums, layerSampler, backingSampler, mixer, echoUnit, reverbUnit] as [AVAudioNode] { engine.attach(node) }
        engine.connect(sampler, to: mixer, format: nil)
        engine.connect(layerSampler, to: mixer, format: nil)
        engine.connect(backingSampler, to: mixer, format: nil)
        engine.connect(bass, to: mixer, format: nil)
        engine.connect(mixer, to: echoUnit, format: nil)
        engine.connect(echoUnit, to: reverbUnit, format: nil)
        engine.connect(reverbUnit, to: engine.mainMixerNode, format: nil)
        engine.connect(drums, to: engine.mainMixerNode, format: nil)
        reverbUnit.loadFactoryPreset(.mediumHall)
        echoUnit.delayTime = 0.3
        echoUnit.feedback = 25
        echoUnit.wetDryMix = 0
        reverbUnit.wetDryMix = 0
    }

    func start() throws {
        guard !engine.isRunning else { return }
        useSmallBuffer()
        try engine.start()
    }

    /// Asks the output device for a shorter buffer than the usual 512 frames, so a key sounds sooner.
    /// 256 frames is about 5 ms; smaller risks crackles with reverb on slower Macs. Failing is harmless.
    private func useSmallBuffer() {
        guard let unit = engine.outputNode.audioUnit else { return }
        var frames: UInt32 = 256
        AudioUnitSetProperty(unit, kAudioDevicePropertyBufferFrameSize, kAudioUnitScope_Global, 0,
                             &frames, UInt32(MemoryLayout<UInt32>.size))
    }

    func loadRhythmSection() throws {
        try bass.loadSoundBankInstrument(at: Self.systemBank, program: 33, bankMSB: Self.melodicBank, bankLSB: 0)
        try drums.loadSoundBankInstrument(at: Self.systemBank, program: 0, bankMSB: Self.percussionBank, bankLSB: 0)
    }

    func setVolume(_ value: Double) {
        engine.mainMixerNode.outputVolume = Float(value)
        live.withLockUnchecked { for player in $0.pads.values { player.volume = Float(value) } }
    }

    func setReverb(_ value: Double) { reverbUnit.wetDryMix = Float(value * 60) }
    func setEcho(_ value: Double) { echoUnit.wetDryMix = Float(value * 50) }

    func loadBuiltIn(program: Int) throws {
        removePlugin()
        try sampler.loadSoundBankInstrument(at: Self.systemBank, program: UInt8(program),
                                            bankMSB: Self.melodicBank, bankLSB: 0)
        live.withLockUnchecked { $0.pads = [:] }
    }

    /// Adds a second built-in sound under every note, at `level` of the main one; nil takes it away.
    func setLayer(program: Int?, level: Double = 0.6) throws {
        if let program {
            try layerSampler.loadSoundBankInstrument(at: Self.systemBank, program: UInt8(program), bankMSB: Self.melodicBank, bankLSB: 0)
            layerSampler.volume = Float(level)
        }
        live.withLockUnchecked { $0.hasLayer = program != nil }
    }

    /// Gives what the app plays (the other hand, demos, backing parts) its own built-in sound; nil uses the main one.
    func setBacking(program: Int?) throws {
        if let program {
            try backingSampler.loadSoundBankInstrument(at: Self.systemBank, program: UInt8(program), bankMSB: Self.melodicBank, bankLSB: 0)
        }
        live.withLockUnchecked { $0.hasBacking = program != nil }
    }

    /// For a digital piano with its own speakers: its keys are heard from the piano, and the app only listens.
    var keyboardIsSilent: Bool {
        get { live.withLockUnchecked { $0.keyboardIsSilent } }
        set { live.withLockUnchecked { $0.keyboardIsSilent = newValue } }
    }

    /// `.sf2`/`.dls` files are instrument banks; any other audio file is pitched across the keys.
    func loadFile(_ url: URL) throws {
        removePlugin()
        if ["sf2", "dls"].contains(url.pathExtension.lowercased()) {
            try sampler.loadSoundBankInstrument(at: url, program: 0, bankMSB: Self.melodicBank, bankLSB: 0)
        } else {
            try sampler.loadAudioFiles(at: [url])
        }
        live.withLockUnchecked { $0.pads = [:] }
    }

    /// Gives single keys their own sound; other keys keep the current instrument.
    func setPads(_ files: [Int: URL], volume: Double) throws {
        removePlugin()
        var players: [Int: AVAudioPlayer] = [:]
        for (note, url) in files {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = Float(volume)
            player.prepareToPlay()
            players[note] = player
        }
        live.withLockUnchecked { $0.pads = players }
    }

    /// Any thread. The sampler calls only queue a MIDI event, so holding the lock around them is cheap,
    /// and it keeps a start and a stop from different threads in order.
    func noteOn(_ note: Int, velocity: Int, by source: SoundSource) {
        live.withLockUnchecked { live in
            live.holders.start(note, by: source)
            if let pad = live.pads[note] {
                pad.currentTime = 0
                pad.play()
                return
            }
            try? start()  // the engine stops when the output device changes
            if source == .playback, live.hasBacking {
                backingSampler.startNote(UInt8(note), withVelocity: UInt8(velocity), onChannel: 0)
                return
            }
            let target = live.splitNote.map { note < $0 } == true ? bass : live.plugin ?? sampler
            target.startNote(UInt8(note), withVelocity: UInt8(velocity), onChannel: 0)
            if live.hasLayer, target !== bass {
                layerSampler.startNote(UInt8(note), withVelocity: UInt8(velocity), onChannel: 0)
            }
        }
    }

    /// Any thread. The note keeps sounding while another source still holds it.
    func noteOff(_ note: Int, by source: SoundSource) {
        live.withLockUnchecked { live in
            guard live.holders.stop(note, by: source) else { return }
            sampler.stopNote(UInt8(note), onChannel: 0)
            bass.stopNote(UInt8(note), onChannel: 0)
            layerSampler.stopNote(UInt8(note), onChannel: 0)
            backingSampler.stopNote(UInt8(note), onChannel: 0)
            live.plugin?.stopNote(UInt8(note), onChannel: 0)
        }
    }

    /// Any thread.
    func setPedal(_ down: Bool) {
        live.withLockUnchecked { live in
            (live.plugin ?? sampler).sendController(64, withValue: down ? 127 : 0, onChannel: 0)
            layerSampler.sendController(64, withValue: down ? 127 : 0, onChannel: 0)
        }
    }

    // MARK: Plug-ins

    enum PluginError: LocalizedError {
        case notAnInstrument

        var errorDescription: String? { L("Đây không phải plug-in nhạc cụ.") }
    }

    /// Opens a plug-in in its own process first, where a crash cannot take the app down and
    /// macOS does not ask for it to be signed by the same developer; then in this process.
    static func makePlugin(_ description: AudioComponentDescription) async throws -> (unit: AVAudioUnit, inProcess: Bool) {
        do {
            return (try await AVAudioUnit.instantiate(with: description, options: .loadOutOfProcess), false)
        } catch {
            return (try await AVAudioUnit.instantiate(with: description, options: []), true)
        }
    }

    /// Main thread. Only a plug-in in this process can show the standard list of controls.
    private(set) var pluginRunsInProcess = false

    /// Main thread. Plays the main sound through `unit` from now on.
    func usePlugin(_ unit: AVAudioUnit, inProcess: Bool) throws {
        guard let instrument = unit as? AVAudioUnitMIDIInstrument else { throw PluginError.notAnInstrument }
        try start()
        removePlugin()
        engine.attach(unit)
        engine.connect(unit, to: mixer, format: nil)
        pluginUnit = unit
        pluginRunsInProcess = inProcess
        live.withLockUnchecked { live in
            live.plugin = instrument
            live.pads = [:]
        }
    }

    /// Main thread. Goes back to the sampler.
    func removePlugin() {
        guard let unit = pluginUnit else { return }
        let instrument = live.withLockUnchecked { live in
            defer { live.plugin = nil }
            return live.plugin
        }
        // All notes off, so nothing hangs when the plug-in is opened again.
        instrument?.sendController(123, withValue: 0, onChannel: 0)
        engine.detach(unit)
        pluginUnit = nil
    }

    /// Any thread. Sounds a key press from the keyboard straight away.
    func play(_ event: NoteEvent) {
        if keyboardIsSilent, case .on = event { return }
        if keyboardIsSilent, case .pedal = event { return }
        switch event {
        case let .on(note, velocity): noteOn(note, velocity: velocity, by: .keyboard)
        case let .off(note): noteOff(note, by: .keyboard)
        case let .pedal(down): setPedal(down)
        }
    }

    func drum(_ note: Int) {
        try? start()
        drums.startNote(UInt8(note), withVelocity: 90, onChannel: 0)
    }

    /// Records everything the app plays into an `.m4a` file.
    func startCapture(to url: URL) throws {
        try start()
        let node = engine.mainMixerNode
        let format = node.outputFormat(forBus: 0)
        let file = try AVAudioFile(forWriting: url, settings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: format.sampleRate,
            AVNumberOfChannelsKey: format.channelCount,
        ])
        capture = file
        node.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
            try? file.write(from: buffer)
        }
    }

    /// Development aid: the loudest sample the app plays between `startMeter` and `stopMeter`.
    private let meter = OSAllocatedUnfairLock(initialState: Float(0))

    func startMeter() throws {
        try start()
        meter.withLock { $0 = 0 }
        let node = engine.mainMixerNode
        node.installTap(onBus: 0, bufferSize: 1024, format: node.outputFormat(forBus: 0)) { [meter] buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let peak = UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)).map(abs).max() ?? 0
            meter.withLock { $0 = max($0, peak) }
        }
    }

    func stopMeter() -> Float {
        engine.mainMixerNode.removeTap(onBus: 0)
        return meter.withLock { $0 }
    }

    func stopCapture() {
        guard capture != nil else { return }
        engine.mainMixerNode.removeTap(onBus: 0)
        capture = nil
    }
}
