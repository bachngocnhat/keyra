import AppKit
import KeyraCore
import Observation

enum Screen: String, CaseIterable, Identifiable {
    case today, findNote, scale, chords, fallingNotes, studio

    var id: Self { self }

    var title: String {
        switch self {
        case .today: "Hôm nay"
        case .findNote: "Tìm nốt"
        case .scale: "Âm giai Đô trưởng"
        case .chords: "Hợp âm"
        case .fallingNotes: "Nốt rơi"
        case .studio: "Phòng thu"
        }
    }

    var icon: String {
        switch self {
        case .today: "sun.max"
        case .findNote: "scope"
        case .scale: "stairs"
        case .chords: "hand.raised.fingers.spread"
        case .fallingNotes: "gamecontroller"
        case .studio: "record.circle"
        }
    }
}

enum Appearance: String, CaseIterable {
    case system, light, dark

    var title: String {
        switch self {
        case .system: "Theo máy"
        case .light: "Sáng"
        case .dark: "Tối"
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

struct Instrument: Hashable {
    let name: String
    let program: Int

    static let builtIn = [
        Instrument(name: "Piano", program: 0),
        Instrument(name: "Piano điện", program: 4),
        Instrument(name: "Organ", program: 19),
        Instrument(name: "Guitar", program: 24),
        Instrument(name: "Dàn dây", program: 48),
    ]
}

@MainActor
@Observable
final class AppModel {
    /// Where a key press came from, so the same note held twice is released correctly.
    private enum Source: Hashable { case midi, computer, mouse }

    // MARK: State

    var screen: Screen = .today {
        didSet {
            guard screen != oldValue else { return }
            releaseAll()
            stopPlayback()
            baseNote = 60
            game = nil
            feedback = nil
        }
    }
    private(set) var midiSources: [String] = []
    private(set) var baseNote = 60
    private(set) var feedback: (note: Int, correct: Bool)?
    var errorMessage: String?

    var quiz: NoteQuiz
    var scale = SequenceLesson.cMajorRightHand
    private(set) var game: FallingNotesGame?
    private(set) var gameStart = 0.0
    private(set) var isRecording = false
    private(set) var playingTake: UUID?
    private(set) var saved: SavedData
    private(set) var soundName = Instrument.builtIn[0].name

    // MARK: Settings

    var naming: NoteNaming { didSet { defaults.set(naming.rawValue, forKey: "naming") } }
    var keyCount: Int { didSet { defaults.set(keyCount, forKey: "keyCount"); baseNote = 60 } }
    var latencyMs: Double { didSet { defaults.set(latencyMs, forKey: "latencyMs") } }
    var volume: Double {
        didSet { defaults.set(volume, forKey: "volume"); audio.volume = Float(volume) }
    }
    var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: "appearance"); NSApp.appearance = appearance.nsAppearance }
    }
    var includeBlackKeys = false {
        didSet { quiz = NoteQuiz(includeBlackKeys: includeBlackKeys, weakness: saved.weakness) }
    }

    private var held: [Source: Set<Int>] = [:]
    /// Notes sounding because a take is being played back.
    private var playbackNotes: Set<Int> = []
    private var heldKeyCodes: [UInt16: Int] = [:]
    private var recorder = NoteRecorder()
    private var journal = NoteRecorder(keepLast: 300)

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let audio = AudioEngine()
    @ObservationIgnored private let midi = MIDIInput()
    @ObservationIgnored private var started = false
    @ObservationIgnored private var canSave = true
    @ObservationIgnored private var playback: Task<Void, Never>?
    @ObservationIgnored private var feedbackReset: Task<Void, Never>?

    static var now: Double { ProcessInfo.processInfo.systemUptime }

    init() {
        let defaults = UserDefaults.standard
        naming = NoteNaming(rawValue: defaults.string(forKey: "naming") ?? "") ?? .letters
        keyCount = defaults.object(forKey: "keyCount") as? Int ?? 25
        latencyMs = defaults.double(forKey: "latencyMs")
        volume = defaults.object(forKey: "volume") as? Double ?? 0.8
        appearance = Appearance(rawValue: defaults.string(forKey: "appearance") ?? "") ?? .system

        var data = SavedData()
        var loadError: String?
        do { data = try Store.load() } catch {
            loadError = "Không đọc được dữ liệu đã lưu, nên lần này app sẽ không ghi đè lên nó: \(error.localizedDescription)"
        }
        saved = data
        quiz = NoteQuiz(includeBlackKeys: false, weakness: data.weakness)
        canSave = loadError == nil
        errorMessage = loadError
    }

    func start() {
        guard !started else { return }
        started = true
        NSApp.appearance = appearance.nsAppearance
        audio.volume = Float(volume)
        attempt("Không khởi động được âm thanh") {
            try audio.start()
            try audio.loadBuiltIn(program: 0)
        }
        midi.onEvent = { [weak self] event, time in
            MainActor.assumeIsolated { self?.handle(event, from: .midi, at: time) }
        }
        midi.onSourcesChanged = { [weak self] names in
            MainActor.assumeIsolated {
                self?.release(.midi)
                self?.midiSources = names
            }
        }
        midi.start()
        listenToComputerKeyboard()
    }

    var pressed: Set<Int> { held.values.reduce(into: playbackNotes) { $0.formUnion($1) } }
    var inputName: String { midiSources.isEmpty ? "Bàn phím máy tính" : midiSources.joined(separator: ", ") }

    /// The visible keyboard range; always keeps the computer-keyboard octave on screen.
    var keyRange: ClosedRange<Int> {
        let range = PianoLayout.range(forKeyCount: keyCount)
        guard keyCount == 25 else { return range }
        return baseNote...(baseNote + 24)
    }

    func name(_ note: Int) -> String { Note.name(note, naming: naming) }

    // MARK: Input

    func mouseDown(_ note: Int) { handle(.on(note: note, velocity: 90), from: .mouse, at: Self.now) }
    func mouseUp(_ note: Int) { handle(.off(note: note), from: .mouse, at: Self.now) }

    private func handle(_ event: NoteEvent, from source: Source, at time: Double) {
        let before = userHeld
        switch event {
        case let .on(note, velocity):
            held[source, default: []].insert(note)
            audio.noteOn(note, velocity: velocity)
            record(event, at: time)
            practise(note, at: time)
        case let .off(note):
            held[source]?.remove(note)
            guard before.contains(note), !userHeld.contains(note) else { return }
            if !playbackNotes.contains(note) { audio.noteOff(note) }
            record(event, at: time)
        }
    }

    private var userHeld: Set<Int> { held.values.reduce(into: []) { $0.formUnion($1) } }

    private func record(_ event: NoteEvent, at time: Double) {
        journal.handle(event, at: time)
        if isRecording { recorder.handle(event, at: time) }
    }

    private func release(_ source: Source) {
        for note in held[source] ?? [] { handle(.off(note: note), from: source, at: Self.now) }
        if source == .computer { heldKeyCodes = [:] }
    }

    private func releaseAll() {
        for source in [Source.midi, .computer, .mouse] { release(source) }
    }

    private func listenToComputerKeyboard() {
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            MainActor.assumeIsolated { self?.handleKey(event) ?? false } ? nil : event
        }
        // Key-up events are lost when the app goes to the background.
        NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.releaseAll() }
        }
    }

    /// Returns true when the key was used for playing.
    private func handleKey(_ event: NSEvent) -> Bool {
        let code = event.keyCode
        if event.type == .keyUp {
            guard let note = heldKeyCodes.removeValue(forKey: code) else { return false }
            handle(.off(note: note), from: .computer, at: event.timestamp)
            return true
        }
        guard event.modifierFlags.isDisjoint(with: [.command, .control, .option]),
              !(NSApp.keyWindow?.firstResponder is NSTextView) else { return false }
        if code == ComputerKeyMap.octaveDownKey || code == ComputerKeyMap.octaveUpKey {
            if !event.isARepeat { shiftOctave(code == ComputerKeyMap.octaveUpKey ? 12 : -12) }
            return true
        }
        if heldKeyCodes[code] != nil { return true }
        guard let note = ComputerKeyMap.note(forKeyCode: code, baseNote: baseNote) else { return false }
        if event.isARepeat { return true }
        heldKeyCodes[code] = note
        handle(.on(note: note, velocity: 90), from: .computer, at: event.timestamp)
        return true
    }

    func shiftOctave(_ semitones: Int) {
        let next = baseNote + semitones
        // The falling notes are laid out for the current octave.
        if let game, !game.isFinished { return }
        let limits = keyCount == 25 ? 24...108 : PianoLayout.range(forKeyCount: keyCount)
        if limits.contains(next), limits.contains(next + 24) { baseNote = next }
    }

    // MARK: Practice

    private func practise(_ note: Int, at time: Double) {
        switch screen {
        case .findNote:
            show(note, correct: quiz.answer(note))
            saved.weakness = quiz.weakness
            save()
        case .scale:
            if !scale.isFinished { show(note, correct: scale.answer(note)) }
        case .fallingNotes:
            guard game != nil, let result = game?.hit(note, at: time - gameStart - latencyMs / 1000) else {
                if game != nil { show(note, correct: false) }
                return
            }
            show(note, correct: result != .missed)
            finishGameIfNeeded()
        case .today, .chords, .studio:
            break
        }
    }

    private func show(_ note: Int, correct: Bool) {
        feedback = (note, correct)
        feedbackReset?.cancel()
        feedbackReset = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            if !Task.isCancelled { self?.feedback = nil }
        }
    }

    func restartQuiz() { quiz = NoteQuiz(includeBlackKeys: includeBlackKeys, weakness: saved.weakness) }

    func startGame(bpm: Double) {
        baseNote = 60
        game = FallingNotesGame(notes: FallingNotesGame.randomMelody(count: 32), bpm: bpm)
        gameStart = Self.now
    }

    func updateGame() {
        guard let current = game, !current.isFinished else { return }
        var next = current
        next.expire(at: Self.now - gameStart - latencyMs / 1000)
        if next != current { game = next; finishGameIfNeeded() }
    }

    func stopGame() { game = nil }

    private func finishGameIfNeeded() {
        guard let game, game.isFinished, game.score > saved.bestGameScore else { return }
        saved.bestGameScore = game.score
        save()
    }

    // MARK: Studio

    func toggleRecording() {
        if isRecording {
            isRecording = false
            addTake(recorder.notes(at: Self.now), prefix: "Bản ghi")
        } else {
            stopPlayback()
            recorder = NoteRecorder()
            isRecording = true
        }
    }

    /// Saves the last five minutes, even if recording was never started.
    func saveJournal() {
        let notes = journal.notes(at: Self.now)
        if notes.isEmpty {
            errorMessage = "Bạn chưa chơi nốt nào trong 5 phút vừa qua."
        } else {
            addTake(notes, prefix: "Ý tưởng")
        }
    }

    private func addTake(_ notes: [RecordedNote], prefix: String) {
        guard !notes.isEmpty else { return }
        let time = Date().formatted(date: .numeric, time: .shortened)
        saved.takes.insert(Take(name: "\(prefix) \(time)", notes: notes), at: 0)
        save()
    }

    func delete(_ take: Take) {
        if playingTake == take.id { stopPlayback() }
        saved.takes.removeAll { $0.id == take.id }
        save()
    }

    func play(_ take: Take) {
        play(take.notes, id: take.id)
    }

    func play(chord notes: [Int]) {
        play(notes.map { RecordedNote(note: $0, velocity: 85, start: 0, duration: 1.2) }, id: UUID())
    }

    private func play(_ notes: [RecordedNote], id: UUID) {
        stopPlayback()
        var events: [(time: Double, event: NoteEvent)] = []
        for note in notes {
            events.append((note.start, .on(note: note.note, velocity: note.velocity)))
            events.append((note.start + note.duration, .off(note: note.note)))
        }
        // Offs first at equal times so repeated notes sound again.
        func order(_ event: NoteEvent) -> Int { if case .off = event { 0 } else { 1 } }
        events.sort { ($0.time, order($0.event)) < ($1.time, order($1.event)) }

        playingTake = id
        let begin = ContinuousClock.now
        playback = Task { [weak self] in
            for item in events {
                try? await Task.sleep(until: begin + .seconds(item.time), clock: .continuous)
                guard !Task.isCancelled, let self else { return }
                switch item.event {
                case let .on(note, velocity):
                    self.playbackNotes.insert(note)
                    self.audio.noteOn(note, velocity: velocity)
                case let .off(note):
                    self.endPlaybackNote(note)
                }
            }
            self?.playingTake = nil
        }
    }

    func stopPlayback() {
        playback?.cancel()
        playback = nil
        for note in playbackNotes { endPlaybackNote(note) }
        playingTake = nil
    }

    private func endPlaybackNote(_ note: Int) {
        playbackNotes.remove(note)
        if !userHeld.contains(note) { audio.noteOff(note) }
    }

    func export(_ take: Take) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = take.name
            .replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: ".") + ".mid"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        attempt("Không xuất được file") { try MIDIFile.data(for: take.notes).write(to: url, options: .atomic) }
    }

    // MARK: Sound

    func select(_ instrument: Instrument) {
        attempt("Không đổi được âm thanh") {
            try audio.loadBuiltIn(program: instrument.program)
            soundName = instrument.name
        }
    }

    func chooseSoundFile() {
        let panel = NSOpenPanel()
        panel.message = "Chọn SoundFont (.sf2, .dls) hoặc một file âm thanh (.wav, .aif, .mp3, .m4a)"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        attempt("Không mở được file âm thanh") {
            try audio.loadFile(url)
            soundName = url.deletingPathExtension().lastPathComponent
        }
    }

    private func save() {
        guard canSave else { return }
        attempt("Không lưu được dữ liệu") { try Store.save(saved) }
    }

    private func attempt(_ message: String, _ work: () throws -> Void) {
        do { try work() } catch { errorMessage = "\(message): \(error.localizedDescription)" }
    }
}
