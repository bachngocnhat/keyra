import AVFoundation

/// Plays notes through Apple's sampler, using the General MIDI sounds built into macOS by default.
final class AudioEngine {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private static let systemBank = URL(
        fileURLWithPath: "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")

    init() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
    }

    func start() throws {
        if !engine.isRunning { try engine.start() }
    }

    var volume: Float {
        get { engine.mainMixerNode.outputVolume }
        set { engine.mainMixerNode.outputVolume = newValue }
    }

    func loadBuiltIn(program: Int) throws {
        try loadBank(Self.systemBank, program: program)
    }

    /// `.sf2`/`.dls` files are instrument banks; any other audio file is pitched across the keys.
    func loadFile(_ url: URL) throws {
        if ["sf2", "dls"].contains(url.pathExtension.lowercased()) {
            try loadBank(url, program: 0)
        } else {
            try sampler.loadAudioFiles(at: [url])
        }
    }

    private func loadBank(_ url: URL, program: Int) throws {
        try sampler.loadSoundBankInstrument(at: url, program: UInt8(program),
                                            bankMSB: 0x79, bankLSB: 0)
    }

    func noteOn(_ note: Int, velocity: Int) {
        try? start()  // the engine stops when the output device changes
        sampler.startNote(UInt8(note), withVelocity: UInt8(velocity), onChannel: 0)
    }

    func noteOff(_ note: Int) {
        sampler.stopNote(UInt8(note), onChannel: 0)
    }
}
