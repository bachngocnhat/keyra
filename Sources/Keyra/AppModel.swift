import AppKit
import KeyraCore
import Observation
import UniformTypeIdentifiers

struct PlayedNote {
    let note: Int
    let velocity: Int
    let time: Double
}

/// How far the connection to a real keyboard has got.
enum Connection {
    case none
    /// macOS sees the keyboard, but no key has been pressed yet.
    case found
    /// At least one key press has arrived.
    case working
}

struct Toast: Equatable {
    let isGood: Bool
    let title: String
    let detail: String
}

struct Spark: Equatable {
    let id: Int
    let note: Int
    let time: Double
}

@MainActor
@Observable
final class AppModel {
    // MARK: State

    var screen: Screen = .today {
        didSet {
            guard screen != oldValue else { return }
            flushProgress()
            releaseAll()
            stopPlayback()
            focusRange = nil
            baseNote = 60
            feedback = nil
        }
    }
    private(set) var midiSources: [String] = []
    /// Only the connection panel reads this, so it can change on every key press.
    private(set) var lastMIDINote: (note: Int, velocity: Int)? { didSet { refreshConnection() } }
    /// Stored, and only set when it really changes, so the connection light is not redrawn on every key press.
    private(set) var connection = Connection.none
    private(set) var toast: Toast?
    var showsConnection = false
    var showsMetronome = false
    /// Recent key presses, drawn as little notes rising from the piano.
    private(set) var sparks: [Spark] = []
    private(set) var baseNote = 60
    /// Set when a piece needs keys outside the chosen keyboard size.
    private(set) var focusRange: ClosedRange<Int>?
    private(set) var feedback: (note: Int, correct: Bool)?
    var errorMessage: String?
    private(set) var data: PlayerData
    var soundName = Instrument.builtIn[0].name
    /// Recordings as pieces to practise, rebuilt only when the recordings change.
    private(set) var takePieces: [Piece] = []
    /// Scores the player brought in as MusicXML, kept in the data folder.
    var courseImports: [Score] = []
    @ObservationIgnored let scoresFolder: URL
    /// MIDI and MusicXML files opened in Falling Notes, kept in the data folder.
    var songFiles: [FallingSong] = []
    @ObservationIgnored let songsFolder: URL
    /// True while a game round fills the screen, so the cat steps off the keyboard.
    var isRoundPlaying = false
    /// The practice session under way, if any.
    var session: SessionRun?
    /// Asks the course screen to open something; `courseRequestID` changes each time.
    @ObservationIgnored var courseRequest: CourseRequest?
    private(set) var courseRequestID = 0
    /// Changes each time `open(_:on:)` asks for a piece, so a screen already showing can follow.
    private(set) var pieceRequestID = 0
    @ObservationIgnored private var requestedPiece: String?

    /// Screens that want key presses, newest last. Only the newest one hears them,
    /// so a short task like the latency test can borrow the keys and give them back.
    @ObservationIgnored private var listeners: [(id: UUID, action: (PlayedNote) -> Void)] = []

    // MARK: Settings

    var naming: NoteNaming { didSet { defaults.set(naming.rawValue, forKey: "naming") } }
    var keyCount: Int { didSet { defaults.set(keyCount, forKey: "keyCount"); baseNote = 60 } }
    var latencyMs: Double { didSet { defaults.set(latencyMs, forKey: "latencyMs") } }
    var volume: Double { didSet { defaults.set(volume, forKey: "volume"); audio.setVolume(volume) } }
    var reverb: Double { didSet { defaults.set(reverb, forKey: "reverb"); audio.setReverb(reverb) } }
    var echo: Double { didSet { defaults.set(echo, forKey: "echo"); audio.setEcho(echo) } }
    var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: "appearance"); NSApp.appearance = appearance.nsAppearance }
    }
    var language: Language {
        didSet { defaults.set(language.rawValue, forKey: "language"); Localization.language = language }
    }
    /// A second built-in sound played under every note, by General MIDI program.
    var layerProgram: Int? {
        didSet { defaults.set(layerProgram ?? -1, forKey: "layerProgram"); applySounds() }
    }
    /// The built-in sound for what the app plays (the other hand, demos); nil keeps the main sound.
    var backingProgram: Int? {
        didSet { defaults.set(backingProgram ?? -1, forKey: "backingProgram"); applySounds() }
    }
    /// The digital piano sounds its own keys; the app only listens and grades.
    var usesPianoSound = UserDefaults.standard.bool(forKey: "usesPianoSound") {
        didSet { defaults.set(usesPianoSound, forKey: "usesPianoSound"); audio.keyboardIsSilent = usesPianoSound }
    }
    /// The course piece open now, so a sound chosen for it is remembered with it.
    private(set) var soundPieceID: String?
    var splitsKeyboard = false {
        didSet { audio.splitNote = splitsKeyboard ? 60 : nil }
    }
    var bpm = 80.0 {
        didSet { if bpm != oldValue, let groove { startGroove(groove) } }
    }

    private var held = HeldKeys()
    /// The cat's feelings about what happens at the piano.
    private(set) var cat = CatMind(now: ProcessInfo.processInfo.systemUptime)
    /// The key the cat last saw pressed, which it walks to.
    private(set) var catSpot: Int?
    /// What the player plays during a performance, for listening back.
    @ObservationIgnored private var take: TakeRecorder?

    @ObservationIgnored let playback: Playback
    @ObservationIgnored private(set) var studio: Studio!
    @ObservationIgnored private(set) var plugins: Plugins!
    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let audio: AudioEngine
    @ObservationIgnored private let midi = MIDIInput()
    @ObservationIgnored private let store: DataStore
    @ObservationIgnored private var started = false
    @ObservationIgnored private var canSave = true
    @ObservationIgnored private var practiceTimer = PracticeTimer()
    /// Progress from key presses, added to `data` every few seconds instead of on every key,
    /// because each change to `data` makes every screen that shows progress work again.
    @ObservationIgnored private var pendingSeconds = 0.0
    @ObservationIgnored private var pendingStats: [Int: NoteStat] = [:]
    @ObservationIgnored private var pendingWeakness: [Int: Int]?
    @ObservationIgnored private var pendingCounts: [String: Int] = [:]
    /// Time from a key press on the keyboard until the keyboard on screen has drawn it.
    @ObservationIgnored private(set) var drawLatency = LatencyMeter()
    @ObservationIgnored private var undrawnKeyTime: Double?
    @ObservationIgnored private var feedbackReset: Task<Void, Never>?
    @ObservationIgnored private var toastReset: Task<Void, Never>?
    @ObservationIgnored private var sparkCount = 0
    @ObservationIgnored private var pendingSave: Task<Void, Never>?

    static var now: Double { ProcessInfo.processInfo.systemUptime }

    /// `dataDirectory` is for development: the snapshot mode keeps its sample data out of the real folder.
    init(dataDirectory: URL = URL.applicationSupportDirectory.appending(path: "Keyra")) {
        store = DataStore(directory: dataDirectory)
        scoresFolder = dataDirectory.appending(path: "scores")
        songsFolder = dataDirectory.appending(path: "songs")
        let defaults = UserDefaults.standard
        Self.copySettingsFromSwiftRun(into: defaults)
        naming = NoteNaming(rawValue: defaults.string(forKey: "naming") ?? "") ?? .letters
        keyCount = defaults.object(forKey: "keyCount") as? Int ?? 25
        latencyMs = defaults.double(forKey: "latencyMs")
        volume = defaults.object(forKey: "volume") as? Double ?? 0.8
        reverb = defaults.object(forKey: "reverb") as? Double ?? 0.3
        echo = defaults.double(forKey: "echo")
        let layer = defaults.object(forKey: "layerProgram") as? Int ?? -1
        layerProgram = layer >= 0 ? layer : nil
        let backing = defaults.object(forKey: "backingProgram") as? Int ?? -1
        backingProgram = backing >= 0 ? backing : nil
        appearance = Appearance(rawValue: defaults.string(forKey: "appearance") ?? "") ?? .system
        let language = Language(rawValue: defaults.string(forKey: "language") ?? "") ?? Self.firstLanguage()
        self.language = language
        Localization.language = language

        let audio = AudioEngine()
        self.audio = audio
        playback = Playback(audio: audio)

        var loaded = PlayerData()
        var loadError: String?
        do { loaded = try store.load() } catch {
            loadError = L("Không đọc được dữ liệu đã lưu, nên lần này app sẽ không ghi đè lên nó: \(error.localizedDescription)")
        }
        data = loaded
        takePieces = Self.pieces(from: loaded.takes)
        courseImports = Self.loadImports(from: scoresFolder)
        songFiles = Self.loadSongFiles(from: songsFolder)
        canSave = loadError == nil
        errorMessage = loadError

        studio = Studio(model: self, audio: audio)
        plugins = Plugins(model: self, audio: audio, dataDirectory: dataDirectory)
        playback.onStop = { [unowned self] in studio.endCapture() }
        store.onError = { [weak self] error in
            MainActor.assumeIsolated { self?.errorMessage = L("Không lưu được dữ liệu: \(error.localizedDescription)") }
        }
    }

    /// Vietnamese for anyone who reads it, since the app was written in it; otherwise the Mac's language.
    private static func firstLanguage() -> Language {
        let preferred = Locale.preferredLanguages
        return preferred.contains { $0.hasPrefix("vi") } ? .vi : Language.preferred(preferred)
    }

    /// `swift run` keeps settings under the name "Keyra"; the packaged app uses its bundle id.
    /// Copies them over once, so switching to the app keeps the player's choices.
    private static func copySettingsFromSwiftRun(into defaults: UserDefaults) {
        guard let id = Bundle.main.bundleIdentifier, id != "Keyra", !defaults.bool(forKey: "copiedSwiftRunSettings"),
              let old = UserDefaults.standard.persistentDomain(forName: "Keyra") else { return }
        let keys = ["naming", "keyCount", "latencyMs", "volume", "reverb", "echo", "appearance", "program", "language"]
        for key in keys where defaults.object(forKey: key) == nil {
            if let value = old[key] { defaults.set(value, forKey: key) }
        }
        defaults.set(true, forKey: "copiedSwiftRunSettings")
    }

    func start() {
        guard !started else { return }
        started = true
        NSApp.appearance = appearance.nsAppearance
        audio.setVolume(volume)
        audio.setReverb(reverb)
        audio.setEcho(echo)
        attempt(L("Không khởi động được âm thanh")) {
            try audio.start()
            try audio.loadRhythmSection()
            let program = defaults.integer(forKey: "program")
            try audio.loadBuiltIn(program: program)
            soundName = Instrument.builtIn.first { $0.program == program }?.name ?? L("Piano")
        }
        applySounds()
        audio.keyboardIsSilent = usesPianoSound
        Task { await plugins.restoreSaved() }
        // The sound starts on CoreMIDI's thread; the screen catches up on the main thread.
        midi.onEventImmediately = { [audio] event in audio.play(event) }
        midi.onEvent = { [weak self] event, time in
            MainActor.assumeIsolated {
                if case let .on(note, velocity) = event { self?.lastMIDINote = (note, velocity) }
                self?.handle(event, from: .midi, at: time)
            }
        }
        midi.onSourcesChanged = { [weak self] names in
            MainActor.assumeIsolated {
                self?.sourcesChanged(to: names)
            }
        }
        midi.onFailure = { [weak self] status in
            MainActor.assumeIsolated {
                self?.errorMessage = L("macOS không mở được kết nối MIDI (mã \(status)). Hãy khởi động lại app, nếu vẫn lỗi thì khởi động lại máy.")
            }
        }
        midi.start()
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.audio.stopCapture()
                self?.plugins.saveState()
                self?.saveBeforeQuitting()
            }
        }
    }

    var hasMIDI: Bool { !midiSources.isEmpty }

    private func refreshConnection() {
        let next: Connection = !hasMIDI ? .none : lastMIDINote == nil ? .found : .working
        if next != connection { connection = next }
    }

    func rescanMIDI() { midi.reconnect() }

    private func sourcesChanged(to names: [String]) {
        releaseAll()
        guard names != midiSources else { return }
        let added = names.filter { !midiSources.contains($0) }
        let removed = midiSources.filter { !names.contains($0) }
        midiSources = names
        refreshConnection()
        if !added.isEmpty {
            lastMIDINote = nil
            show(Toast(isGood: true, title: L("Đã kết nối \(added.joined(separator: ", "))"), detail: L("Nhấn thử một phím trên đàn nhé.")))
        } else if !removed.isEmpty {
            if names.isEmpty { lastMIDINote = nil }
            show(Toast(isGood: false, title: L("Đã ngắt \(removed.joined(separator: ", "))"), detail: L("Cắm lại cáp để chơi tiếp.")))
        }
    }

    private func show(_ next: Toast) {
        toast = next
        toastReset?.cancel()
        toastReset = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { self?.toast = nil }
        }
    }

    private func addSpark(_ note: Int) {
        sparkCount += 1
        let id = sparkCount
        sparks.append(Spark(id: id, note: note, time: Self.now))
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.3))
            self?.sparks.removeAll { $0.id == id }
        }
    }
    var pressed: Set<Int> { playback.isHidden ? userHeld : userHeld.union(playback.notes) }
    var userHeld: Set<Int> { held.all }
    /// Without a real keyboard, clicks stay down so chords can be built one key at a time.
    var latchesMouse: Bool { !hasMIDI && screen.needsHeldChords }

    var keyRange: ClosedRange<Int> {
        if let focusRange { return focusRange }
        return keyCount == 25 ? baseNote...(baseNote + 24) : PianoLayout.range(forKeyCount: keyCount)
    }

    func name(_ note: Int) -> String { Note.name(note, naming: naming) }

    // MARK: Input

    func mouseDown(_ note: Int, velocity: Int) {
        if latchesMouse, held.contains(note, from: .mouse) {
            handle(.off(note: note), from: .mouse, at: Self.now)
        } else {
            handle(.on(note: note, velocity: velocity), from: .mouse, at: Self.now)
        }
    }

    func mouseUp(_ note: Int) {
        if !latchesMouse { handle(.off(note: note), from: .mouse, at: Self.now) }
    }

    private func handle(_ event: NoteEvent, from source: InputSource, at time: Double) {
        switch event {
        // Keyboard notes were already sounded on the MIDI thread; only mouse clicks are sounded here.
        case let .on(note, velocity):
            held.press(note, from: source)
            if source == .mouse { audio.noteOn(note, velocity: velocity, by: .mouse) }
            if source == .midi, undrawnKeyTime == nil { undrawnKeyTime = time }
            take?.handle(event, at: time)
            cat.noticed(at: time)
            catSpot = note
            listeners.last?.action(PlayedNote(note: note, velocity: velocity, time: time))
            studio.record(event, at: time)
            addSpark(note)
            let gap = practiceTimer.notePlayed(at: time)
            if gap > 0 {
                pendingSeconds += gap
                scheduleSave()
            }
        case let .off(note):
            if source == .mouse, held.contains(note, from: .mouse) { audio.noteOff(note, by: .mouse) }
            guard held.release(note, from: source) else { return }
            take?.handle(event, at: time)
            studio.record(event, at: time)
        case .pedal:
            take?.handle(event, at: time)
        }
    }

    /// Starts recording what is played from `time`, for `finishTake()`.
    func startTake(at time: Double) { take = TakeRecorder(start: time) }

    /// The notes played since `startTake`, timed from its start.
    func finishTake() -> [RecordedNote] {
        defer { take = nil }
        return take?.finished(at: Self.now) ?? []
    }

    /// Called by the on-screen keyboard each time it draws pressed keys.
    func keysDrawn() {
        guard let time = undrawnKeyTime else { return }
        undrawnKeyTime = nil
        drawLatency.record((Self.now - time) * 1000)
    }

    /// Starts sending key presses to `action`, until `stopListening(_:)` is called with the returned id.
    func listen(_ action: @escaping (PlayedNote) -> Void) -> UUID {
        let id = UUID()
        listeners.append((id, action))
        return id
    }

    func stopListening(_ id: UUID) { listeners.removeAll { $0.id == id } }

    func releaseMouse() { release(.mouse) }

    private func release(_ source: InputSource) {
        for note in held.notes(from: source) {
            // Also silences keyboard notes whose release will never arrive, for example after unplugging.
            if source == .midi { audio.noteOff(note, by: .keyboard) }
            handle(.off(note: note), from: source, at: Self.now)
        }
    }

    private func releaseAll() {
        release(.midi)
        release(.mouse)
    }

    func shiftOctave(_ semitones: Int) {
        let next = baseNote + semitones
        if keyCount == 25, focusRange == nil, next >= 24, next + 24 <= 108 { baseNote = next }
    }

    /// Makes sure every note of a piece is on screen.
    func focus(on notes: [Int]) {
        focusRange = nil
        baseNote = 60
        guard let low = notes.min(), let high = notes.max(), !(keyRange.contains(low) && keyRange.contains(high)) else { return }
        let bottom = low / 12 * 12
        let top = max((high + 11) / 12 * 12, bottom + 24)
        focusRange = max(bottom, 21)...min(top, 108)
    }

    // MARK: Progress

    /// Shows and remembers whether a key press was right. `expected` is the note asked for.
    func mark(_ note: Int, correct: Bool, expected: Int? = nil) {
        let pitch = Note.pitchClass(expected ?? note)
        if correct { pendingStats[pitch, default: NoteStat()].correct += 1 } else { pendingStats[pitch, default: NoteStat()].wrong += 1 }
        feedback = (note, correct)
        cat.heard(correct: correct, at: Self.now)
        feedbackReset?.cancel()
        feedbackReset = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            if !Task.isCancelled { self?.feedback = nil }
        }
        scheduleSave()
    }

    /// The cat's face right now.
    func catMood(at time: Double? = nil) -> Mood { cat.mood(at: time ?? Self.now, isListening: playingID != nil) }

    /// A piece or round is over: the cat cheers, or looks thoughtful when it went badly.
    func celebrate(stars: Int) { cat.finished(stars: stars, at: Self.now) }

    func petCat() { cat.petted(at: Self.now) }

    /// Counts one finished question, round or piece of the current screen.
    func count() {
        pendingCounts[screen.rawValue, default: 0] += 1
        scheduleSave()
    }

    /// Counts a finished practice session for today.
    func countSession() {
        pendingCounts[SessionRun.countKey, default: 0] += 1
        scheduleSave()
    }

    func complete(_ id: String) {
        cat.finished(stars: 2, at: Self.now)
        flushProgress()
        data.completed.insert(id)
        data.finishedPiece(id)
        count()
    }

    /// Writes a try into the piece's notebook page.
    func log(_ practice: ScorePractice, score: Score, tempo: Double, hand: Hand, isSection: Bool, stars: Int, review: RunReview? = nil) {
        data.journal[score.id, default: PieceLog()].record(practice, score: score, tempo: tempo, hand: hand,
                                                          isSection: isSection, stars: stars, review: review)
        scheduleSave()
    }

    /// Keeps the best result for a course piece.
    func saveStars(_ stars: Int, for id: String) {
        guard stars > (data.stars[id] ?? 0) else { return }
        data.stars[id] = stars
        scheduleSave()
    }

    /// Opens a piece from somewhere else, for example a review on the Today screen.
    func open(_ piece: Piece, on screen: Screen) {
        self.screen = screen
        requestedPiece = piece.id
        pieceRequestID += 1
    }

    func openCourse(_ request: CourseRequest) {
        courseRequest = request
        courseRequestID += 1
        screen = .course
    }

    /// Read once by the course screen.
    func takeCourseRequest() -> CourseRequest? {
        defer { courseRequest = nil }
        return courseRequest
    }

    /// Read once by the piece list of the next screen.
    func takeRequestedPiece() -> String? {
        defer { requestedPiece = nil }
        return requestedPiece
    }

    func submit(score: Int) {
        data.scores[screen.rawValue] = max(best, score)
        count()
    }

    var best: Int { data.scores[screen.rawValue] ?? 0 }

    /// Keeps the best Falling Notes round of a song. True when something improved.
    @discardableResult
    func saveSong(_ id: String, result: SongBest) -> Bool {
        let old = data.songBests[id]
        let merged = old.map { $0.merged(with: result) } ?? result
        guard merged != old else { return false }
        data.songBests[id] = merged
        scheduleSave()
        return true
    }

    /// Remembers the fastest even tempo of a finger exercise.
    func saveDrillTempo(_ id: String, bpm: Int) {
        guard bpm > (data.drillTempo[id] ?? 0) else { return }
        data.drillTempo[id] = bpm
        scheduleSave()
    }

    func saveWeakness(_ weakness: [Int: Int]) {
        pendingWeakness = weakness
        scheduleSave()
    }

    /// The latest weakness per pitch class, including answers not yet added to `data`.
    var weakness: [Int: Int] { pendingWeakness ?? data.weakness }

    /// Adds what key presses have collected to `data`.
    private func flushProgress() {
        guard pendingSeconds > 0 || !pendingStats.isEmpty || pendingWeakness != nil || !pendingCounts.isEmpty else { return }
        let seconds = pendingSeconds, stats = pendingStats, weakness = pendingWeakness, counts = pendingCounts
        pendingSeconds = 0
        pendingStats = [:]
        pendingWeakness = nil
        pendingCounts = [:]
        // One change to `data`, so screens update once.
        var next = data
        next.updateDay { day in
            day.seconds += seconds
            for (key, count) in counts { day.counts[key, default: 0] += count }
        }
        for (pitch, stat) in stats {
            next.noteStats[pitch, default: NoteStat()].correct += stat.correct
            next.noteStats[pitch, default: NoteStat()].wrong += stat.wrong
        }
        if let weakness { next.weakness = weakness }
        data = next
    }

    // MARK: Playback

    var playingID: String? { playback.playingID }
    var groove: Groove? { playback.groove }

    func play(_ piece: Piece, bpm: Double) { play(piece.recorded(bpm: bpm), id: piece.id) }

    /// `hidden` plays without lighting up the keys, for ear training.
    func play(_ notes: [RecordedNote], id: String, loops: Bool = false, hidden: Bool = false,
              then finish: (() -> Void)? = nil) {
        playback.play(notes, id: id, loops: loops, hidden: hidden, then: finish)
    }

    func stopPlayback() { playback.stop() }
    func strike(_ note: RecordedNote) { playback.strike(note.note, velocity: note.velocity, duration: note.duration) }
    func layer(_ notes: [RecordedNote]) { playback.layer(notes) }
    func startGroove(_ groove: Groove) { playback.startGroove(groove, bpm: bpm) }
    func stopGroove() { playback.stopGroove() }
    func click(accent: Bool) { playback.click(accent: accent) }

    // MARK: Recordings

    /// The only way recordings change, so every change is saved.
    func changeTakes(_ change: (inout [Take]) -> Void) {
        change(&data.takes)
        takePieces = Self.pieces(from: data.takes)
        scheduleSave()
    }

    private static func pieces(from takes: [Take]) -> [Piece] {
        takes.map { Piece(id: $0.id.uuidString, title: $0.name, recorded: $0.notes) }
    }

    // MARK: Sound

    func select(_ instrument: Instrument) {
        attempt(L("Không đổi được âm thanh")) {
            try audio.loadBuiltIn(program: instrument.program)
            plugins.forget()
            soundName = instrument.name
            if let piece = soundPieceID {
                // Chosen while a piece is open: that piece keeps it, the everyday sound stays as it was.
                var sounds = defaults.dictionary(forKey: "pieceSounds") as? [String: Int] ?? [:]
                sounds[piece] = instrument.program
                defaults.set(sounds, forKey: "pieceSounds")
            } else {
                defaults.set(instrument.program, forKey: "program")
            }
        }
    }

    /// The sound remembered for a piece, if one was chosen while it was open.
    func pieceSound(_ id: String) -> Instrument? {
        guard let program = (defaults.dictionary(forKey: "pieceSounds") as? [String: Int])?[id] else { return nil }
        return Instrument.builtIn.first { $0.program == program }
    }

    /// A course piece opens: its remembered sound comes back. nil when it closes, back to the everyday sound.
    func openSoundPiece(_ id: String?) {
        guard id != soundPieceID else { return }
        let before = soundPieceID.flatMap(pieceSound)
        soundPieceID = id
        guard plugins.current == nil else { return }
        if let id, let sound = pieceSound(id) {
            attempt(L("Không đổi được âm thanh")) {
                try audio.loadBuiltIn(program: sound.program)
                soundName = sound.name
            }
        } else if before != nil {
            let program = defaults.integer(forKey: "program")
            attempt(L("Không đổi được âm thanh")) {
                try audio.loadBuiltIn(program: program)
                soundName = Instrument.builtIn.first { $0.program == program }?.name ?? L("Piano")
            }
        }
    }

    /// The piece's screen went away; a screen opened since keeps its own sound.
    func closeSoundPiece(_ id: String) {
        if soundPieceID == id { openSoundPiece(nil) }
    }

    /// Forgets the sound chosen for the open piece; it plays with the everyday sound again.
    func forgetPieceSound() {
        guard let piece = soundPieceID else { return }
        var sounds = defaults.dictionary(forKey: "pieceSounds") as? [String: Int] ?? [:]
        sounds[piece] = nil
        defaults.set(sounds, forKey: "pieceSounds")
        let program = defaults.integer(forKey: "program")
        attempt(L("Không đổi được âm thanh")) {
            try audio.loadBuiltIn(program: program)
            soundName = Instrument.builtIn.first { $0.program == program }?.name ?? L("Piano")
        }
    }

    private func applySounds() {
        guard started else { return }
        attempt(L("Không đổi được âm thanh")) {
            try audio.setLayer(program: layerProgram)
            try audio.setBacking(program: backingProgram)
        }
    }

    func chooseSoundFile() {
        let panel = NSOpenPanel()
        panel.message = L("Chọn SoundFont (.sf2, .dls) hoặc một file âm thanh (.wav, .aif, .mp3, .m4a)")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        attempt(L("Không mở được file âm thanh")) {
            try audio.loadFile(url)
            plugins.forget()
            soundName = url.deletingPathExtension().lastPathComponent
        }
    }

    /// Assigns the chosen files, in name order, to the white keys from C4 upwards.
    func chooseKeySounds() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.audio]
        panel.message = L("Chọn nhiều file. File đầu gán cho C4, các file sau lần lượt vào phím trắng kế tiếp.")
        guard panel.runModal() == .OK else { return }
        let files = panel.urls.sorted { $0.lastPathComponent < $1.lastPathComponent }
        let whites = (60...108).filter { !Note.isBlack($0) }
        attempt(L("Không mở được file âm thanh")) {
            try audio.setPads(Dictionary(uniqueKeysWithValues: zip(whites, files)), volume: volume)
            plugins.forget()
            soundName = L("Tiếng riêng (\(min(files.count, whites.count)))")
        }
    }

    // MARK: Saving

    /// Waits a moment so a run of notes is written once.
    private func scheduleSave() {
        guard pendingSave == nil else { return }
        pendingSave = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            self?.saveNow()
        }
    }

    /// Hands a copy to the store, which writes it in the background.
    private func saveNow() {
        pendingSave = nil
        flushProgress()
        guard canSave else { return }
        store.save(data)
    }

    private func saveBeforeQuitting() {
        pendingSave?.cancel()
        pendingSave = nil
        flushProgress()
        guard canSave else { return }
        try? store.saveNow(data)
    }

    /// The folder with progress, recordings, imported scores and songs.
    var dataFolder: URL { store.directory }

    /// Writes any change still waiting, so a backup has everything.
    func saveEverythingNow() throws {
        pendingSave?.cancel()
        pendingSave = nil
        flushProgress()
        guard canSave else { return }
        try store.saveNow(data)
    }

    /// Reads the data folder again, after a restore replaced it.
    func reloadFromDisk() throws {
        pendingSave?.cancel()
        pendingSave = nil
        let loaded = try store.load()
        data = loaded
        takePieces = Self.pieces(from: loaded.takes)
        courseImports = Self.loadImports(from: scoresFolder)
        songFiles = Self.loadSongFiles(from: songsFolder)
        canSave = true
    }

    /// Replaces everything, without saving. Only for the snapshot mode's sample data.
    func useSampleData(_ sample: PlayerData) {
        canSave = false
        data = sample
        takePieces = Self.pieces(from: sample.takes)
    }

    func attempt(_ message: String, _ work: () throws -> Void) {
        do { try work() } catch { errorMessage = "\(message): \(error.localizedDescription)" }
    }
}
