import AVFoundation

/// Plays notes, bass and drums through Apple's sampler, using the General MIDI sounds built into macOS by default.
final class AudioEngine {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private let bass = AVAudioUnitSampler()
    private let drums = AVAudioUnitSampler()
    private let mixer = AVAudioMixerNode()
    private let echoUnit = AVAudioUnitDelay()
    private let reverbUnit = AVAudioUnitReverb()
    private var pads: [Int: AVAudioPlayer] = [:]
    private var capture: AVAudioFile?

    /// Notes below this play the bass sound; nil turns the split off.
    var splitNote: Int?

    private static let systemBank = URL(
        fileURLWithPath: "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")
    private static let melodicBank: UInt8 = 0x79
    private static let percussionBank: UInt8 = 0x78

    init() {
        for node in [sampler, bass, drums, mixer, echoUnit, reverbUnit] as [AVAudioNode] { engine.attach(node) }
        engine.connect(sampler, to: mixer, format: nil)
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
        if !engine.isRunning { try engine.start() }
    }

    func loadRhythmSection() throws {
        try bass.loadSoundBankInstrument(at: Self.systemBank, program: 33, bankMSB: Self.melodicBank, bankLSB: 0)
        try drums.loadSoundBankInstrument(at: Self.systemBank, program: 0, bankMSB: Self.percussionBank, bankLSB: 0)
    }

    func setVolume(_ value: Double) {
        engine.mainMixerNode.outputVolume = Float(value)
        for player in pads.values { player.volume = Float(value) }
    }

    func setReverb(_ value: Double) { reverbUnit.wetDryMix = Float(value * 60) }
    func setEcho(_ value: Double) { echoUnit.wetDryMix = Float(value * 50) }

    func loadBuiltIn(program: Int) throws {
        try sampler.loadSoundBankInstrument(at: Self.systemBank, program: UInt8(program),
                                            bankMSB: Self.melodicBank, bankLSB: 0)
        pads = [:]
    }

    /// `.sf2`/`.dls` files are instrument banks; any other audio file is pitched across the keys.
    func loadFile(_ url: URL) throws {
        if ["sf2", "dls"].contains(url.pathExtension.lowercased()) {
            try sampler.loadSoundBankInstrument(at: url, program: 0, bankMSB: Self.melodicBank, bankLSB: 0)
        } else {
            try sampler.loadAudioFiles(at: [url])
        }
        pads = [:]
    }

    /// Gives single keys their own sound; other keys keep the current instrument.
    func setPads(_ files: [Int: URL], volume: Double) throws {
        var players: [Int: AVAudioPlayer] = [:]
        for (note, url) in files {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = Float(volume)
            player.prepareToPlay()
            players[note] = player
        }
        pads = players
    }

    func noteOn(_ note: Int, velocity: Int) {
        if let pad = pads[note] {
            pad.currentTime = 0
            pad.play()
            return
        }
        try? start()  // the engine stops when the output device changes
        let target = splitNote.map { note < $0 } == true ? bass : sampler
        target.startNote(UInt8(note), withVelocity: UInt8(velocity), onChannel: 0)
    }

    func noteOff(_ note: Int) {
        sampler.stopNote(UInt8(note), onChannel: 0)
        bass.stopNote(UInt8(note), onChannel: 0)
    }

    func setPedal(_ down: Bool) {
        sampler.sendController(64, withValue: down ? 127 : 0, onChannel: 0)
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

    func stopCapture() {
        guard capture != nil else { return }
        engine.mainMixerNode.removeTap(onBus: 0)
        capture = nil
    }
}
