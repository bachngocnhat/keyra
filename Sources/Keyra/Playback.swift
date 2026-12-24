import KeyraCore
import Observation

/// Plays pieces and recordings, and runs the drum groove.
@MainActor
@Observable
final class Playback {
    /// Id of what is playing, nil when silent.
    private(set) var playingID: String?
    private(set) var groove: Groove?
    /// Notes sounding because the app is playing something.
    private(set) var notes: Set<Int> = []
    /// True while playing for ear training, so the keys do not give the answer away.
    private(set) var isHidden = false

    /// Runs whenever playback is stopped by hand.
    @ObservationIgnored var onStop: () -> Void = {}

    @ObservationIgnored private let audio: AudioEngine
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var layers: [Task<Void, Never>] = []
    @ObservationIgnored private var grooveTask: Task<Void, Never>?
    @ObservationIgnored private var strikes: [Int: Task<Void, Never>] = [:]
    @ObservationIgnored private var strikeNotes: [Int: Int] = [:]
    @ObservationIgnored private var strikeID = 0

    init(audio: AudioEngine) { self.audio = audio }

    /// `hidden` plays without lighting up the keys, for ear training.
    func play(_ recorded: [RecordedNote], id: String, loops: Bool = false, hidden: Bool = false,
              then finish: (() -> Void)? = nil) {
        stop()
        let events = PlaybackSchedule.events(for: recorded)
        guard let length = events.last?.time else { return }
        playingID = id
        isHidden = hidden
        task = Task { [weak self] in
            var begin = ContinuousClock.now
            repeat {
                for item in events {
                    try? await Task.sleep(until: begin + .seconds(item.time), clock: .continuous)
                    guard !Task.isCancelled, let self else { return }
                    switch item.event {
                    case let .on(note, velocity):
                        self.notes.insert(note)
                        self.audio.noteOn(note, velocity: velocity, by: .playback)
                    case let .off(note):
                        self.end(note)
                    case .pedal:
                        break
                    }
                }
                begin = begin + .seconds(length)
            } while loops && !Task.isCancelled
            guard !Task.isCancelled else { return }
            self?.playingID = nil
            finish?()
        }
    }

    /// Plays notes on top of whatever is playing, without stopping it; `stop` ends them too.
    func layer(_ recorded: [RecordedNote]) {
        let events = PlaybackSchedule.events(for: recorded)
        guard !events.isEmpty else { return }
        layers.removeAll { $0.isCancelled }
        if layers.count > 16 { layers.removeFirst().cancel() }
        layers.append(Task { [weak self] in
            let begin = ContinuousClock.now
            for item in events {
                try? await Task.sleep(until: begin + .seconds(item.time), clock: .continuous)
                guard !Task.isCancelled, let self else { return }
                switch item.event {
                case let .on(note, velocity):
                    self.notes.insert(note)
                    self.audio.noteOn(note, velocity: velocity, by: .playback)
                case let .off(note):
                    self.end(note)
                case .pedal:
                    break
                }
            }
        })
    }

    /// Sounds one note now and lets it go after `duration` seconds, for games that keep their own clock.
    /// Unlike `layer`, nothing is ever cut short to make room, so no note is left hanging.
    func strike(_ note: Int, velocity: Int, duration: Double) {
        notes.insert(note)
        audio.noteOn(note, velocity: velocity, by: .playback)
        strikeID += 1
        let id = strikeID
        strikes[id] = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard let self else { return }
            self.strikes[id] = nil
            // A later strike of the same key keeps it sounding.
            if !Task.isCancelled { self.release(note, unless: id) }
        }
        strikeNotes[id] = note
    }

    private func release(_ note: Int, unless id: Int) {
        strikeNotes[id] = nil
        guard !strikeNotes.values.contains(note) else { return }
        end(note)
    }

    func stop() {
        task?.cancel()
        task = nil
        for layer in layers { layer.cancel() }
        layers = []
        for strike in strikes.values { strike.cancel() }
        strikes = [:]
        strikeNotes = [:]
        for note in notes { end(note) }
        playingID = nil
        onStop()
    }

    private func end(_ note: Int) {
        notes.remove(note)
        // The engine keeps the note sounding if the player is holding it.
        audio.noteOff(note, by: .playback)
    }

    func startGroove(_ next: Groove, bpm: Double) {
        stopGroove()
        stopMetronome()
        groove = next
        let interval = 60 / bpm / Double(next.stepsPerBeat)
        let begin = ContinuousClock.now
        grooveTask = Task { [weak self] in
            var step = 0
            while !Task.isCancelled {
                try? await Task.sleep(until: begin + .seconds(Double(step) * interval), clock: .continuous)
                guard !Task.isCancelled, let self else { return }
                for note in next.pattern[step % next.pattern.count] { self.audio.drum(note) }
                step += 1
            }
        }
    }

    func stopGroove() {
        grooveTask?.cancel()
        grooveTask = nil
        groove = nil
    }

    func click(accent: Bool) { audio.drum(accent ? 76 : 77) }

    // MARK: Practice metronome

    /// Where the practice metronome is, for the screen: nil while it is off.
    private(set) var metronome: MetronomePlan.Tick?
    @ObservationIgnored private var metronomeTask: Task<Void, Never>?

    /// Runs until stopped: beats, smaller clicks, a climbing tempo and silent bars, as `plan` says.
    func startMetronome(_ plan: MetronomePlan) {
        stopMetronome()
        stopGroove()
        metronomeTask = Task { [weak self] in
            var random = SystemRandomNumberGenerator()
            let begin = ContinuousClock.now
            var start = 0.0
            var bar = 0
            var lastMuted = false
            while !Task.isCancelled {
                let muted = plan.isMuted(bar: bar, afterMuted: lastMuted, random: &random)
                for tick in plan.ticks(ofBar: bar, from: start, isMuted: muted) {
                    try? await Task.sleep(until: begin + .seconds(tick.time), clock: .continuous)
                    guard !Task.isCancelled, let self else { return }
                    if tick.isBeat { self.metronome = tick }
                    guard !tick.isMuted else { continue }
                    // Accent on the bar, plain beats, and softer side-stick clicks in between.
                    self.audio.drum(tick.isDownbeat ? 76 : tick.isBeat ? 77 : 37)
                }
                start += plan.length(ofBar: bar)
                lastMuted = muted
                bar += 1
            }
        }
    }

    func stopMetronome() {
        metronomeTask?.cancel()
        metronomeTask = nil
        metronome = nil
    }
}
