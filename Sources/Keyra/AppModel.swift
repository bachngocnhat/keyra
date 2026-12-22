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
    /// Where a key press came from, so the same note held twice is released correctly.
    private enum Source: Hashable { case midi, mouse }

    // MARK: State

    var screen: Screen = .today {
        didSet {
            guard screen != oldValue else { return }
            onNote = nil
            releaseAll()
            stopPlayback()
            focusRange = nil
            baseNote = 60
            feedback = nil
        }
    }
    private(set) var midiSources: [String] = []
    private(set) var lastMIDINote: (note: Int, velocity: Int)?
    private(set) var toast: Toast?
    var showsConnection = false
    /// Recent key presses, drawn as little notes rising from the piano.
    private(set) var sparks: [Spark] = []
    private(set) var baseNote = 60
    /// Set when a piece needs keys outside the chosen keyboard size.
    private(set) var focusRange: ClosedRange<Int>?
    private(set) var feedback: (note: Int, correct: Bool)?
    var errorMessage: String?
    private(set) var data: PlayerData
    private(set) var soundName = Instrument.builtIn[0].name

    private(set) var isRecording = false
    private(set) var playingID: String?
    var loopsPlayback = false
    private(set) var groove: Groove?
    private(set) var isCapturingAudio = false

    /// The visible exercise or game receives key presses here.
    @ObservationIgnored var onNote: ((PlayedNote) -> Void)?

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
    var splitsKeyboard = false {
        didSet { audio.splitNote = splitsKeyboard ? 60 : nil }
    }
    var bpm = 80.0 {
        didSet { if bpm != oldValue, let groove { startGroove(groove) } }
    }

    private var held: [Source: Set<Int>] = [:]
    /// Notes sounding because the app is playing something.
    private var playbackNotes: Set<Int> = []
    private var hidesPlayback = false
    private var recorder = NoteRecorder()
    private var journal = NoteRecorder(keepLast: 300)
    /// When overdubbing, the take being played underneath.
    private var overdubBase: Take?
    private var recordingStart = 0.0

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let audio = AudioEngine()
    @ObservationIgnored private let midi = MIDIInput()
    @ObservationIgnored private var started = false
    @ObservationIgnored private var canSave = true
    @ObservationIgnored private var lastNoteTime = 0.0
    @ObservationIgnored private var playback: Task<Void, Never>?
    @ObservationIgnored private var grooveTask: Task<Void, Never>?
    @ObservationIgnored private var feedbackReset: Task<Void, Never>?
    @ObservationIgnored private var toastReset: Task<Void, Never>?
    @ObservationIgnored private var sparkCount = 0
    @ObservationIgnored private var pendingSave: Task<Void, Never>?

    static var now: Double { ProcessInfo.processInfo.systemUptime }

    init() {
        let defaults = UserDefaults.standard
        naming = NoteNaming(rawValue: defaults.string(forKey: "naming") ?? "") ?? .letters
        keyCount = defaults.object(forKey: "keyCount") as? Int ?? 25
        latencyMs = defaults.double(forKey: "latencyMs")
        volume = defaults.object(forKey: "volume") as? Double ?? 0.8
        reverb = defaults.object(forKey: "reverb") as? Double ?? 0.3
        echo = defaults.double(forKey: "echo")
        appearance = Appearance(rawValue: defaults.string(forKey: "appearance") ?? "") ?? .system

        var loaded = PlayerData()
        var loadError: String?
        do { loaded = try Store.load() } catch {
            loadError = "Không đọc được dữ liệu đã lưu, nên lần này app sẽ không ghi đè lên nó: \(error.localizedDescription)"
        }
        data = loaded
        canSave = loadError == nil
        errorMessage = loadError
    }

    func start() {
        guard !started else { return }
        started = true
        NSApp.appearance = appearance.nsAppearance
        audio.setVolume(volume)
        audio.setReverb(reverb)
        audio.setEcho(echo)
        attempt("Không khởi động được âm thanh") {
            try audio.start()
            try audio.loadRhythmSection()
            let program = defaults.integer(forKey: "program")
            try audio.loadBuiltIn(program: program)
            soundName = Instrument.builtIn.first { $0.program == program }?.name ?? "Piano"
        }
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
                self?.errorMessage = "macOS không mở được kết nối MIDI (mã \(status)). Hãy khởi động lại app, nếu vẫn lỗi thì khởi động lại máy."
            }
        }
        midi.start()
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.audio.stopCapture()
                self?.saveNow()
            }
        }
    }

    var hasMIDI: Bool { !midiSources.isEmpty }
    var connection: Connection { !hasMIDI ? .none : lastMIDINote == nil ? .found : .working }

    func rescanMIDI() { midi.reconnect() }

    private func sourcesChanged(to names: [String]) {
        releaseAll()
        guard names != midiSources else { return }
        let added = names.filter { !midiSources.contains($0) }
        let removed = midiSources.filter { !names.contains($0) }
        midiSources = names
        if !added.isEmpty {
            lastMIDINote = nil
            show(Toast(isGood: true, title: "Đã kết nối \(added.joined(separator: ", "))", detail: "Nhấn thử một phím trên đàn nhé."))
        } else if !removed.isEmpty {
            if names.isEmpty { lastMIDINote = nil }
            show(Toast(isGood: false, title: "Đã ngắt \(removed.joined(separator: ", "))", detail: "Cắm lại cáp để chơi tiếp."))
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
    var pressed: Set<Int> { hidesPlayback ? userHeld : userHeld.union(playbackNotes) }
    var userHeld: Set<Int> { held.values.reduce(into: []) { $0.formUnion($1) } }
    /// Without a real keyboard, clicks stay down so chords can be built one key at a time.
    var latchesMouse: Bool { !hasMIDI && screen.needsHeldChords }

    var keyRange: ClosedRange<Int> {
        if let focusRange { return focusRange }
        return keyCount == 25 ? baseNote...(baseNote + 24) : PianoLayout.range(forKeyCount: keyCount)
    }

    func name(_ note: Int) -> String { Note.name(note, naming: naming) }

    // MARK: Input

    func mouseDown(_ note: Int, velocity: Int) {
        if latchesMouse, held[.mouse]?.contains(note) == true {
            handle(.off(note: note), from: .mouse, at: Self.now)
        } else {
            handle(.on(note: note, velocity: velocity), from: .mouse, at: Self.now)
        }
    }

    func mouseUp(_ note: Int) {
        if !latchesMouse { handle(.off(note: note), from: .mouse, at: Self.now) }
    }

    private func handle(_ event: NoteEvent, from source: Source, at time: Double) {
        let before = userHeld
        switch event {
        case let .on(note, velocity):
            held[source, default: []].insert(note)
            audio.noteOn(note, velocity: velocity)
            record(event, at: time)
            addSpark(note)
            // Pauses longer than ten seconds do not count as practice.
            let gap = min(max(time - lastNoteTime, 0), 10)
            lastNoteTime = time
            data.updateDay { $0.seconds += gap }
            scheduleSave()
            onNote?(PlayedNote(note: note, velocity: velocity, time: time))
        case let .off(note):
            held[source]?.remove(note)
            guard before.contains(note), !userHeld.contains(note) else { return }
            if !playbackNotes.contains(note) { audio.noteOff(note) }
            record(event, at: time)
        case let .pedal(down):
            audio.setPedal(down)
        }
    }

    private func record(_ event: NoteEvent, at time: Double) {
        journal.handle(event, at: time)
        if isRecording { recorder.handle(event, at: time) }
    }

    func releaseMouse() { release(.mouse) }

    private func release(_ source: Source) {
        for note in held[source] ?? [] { handle(.off(note: note), from: source, at: Self.now) }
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
        if correct { data.noteStats[pitch, default: NoteStat()].correct += 1 } else { data.noteStats[pitch, default: NoteStat()].wrong += 1 }
        feedback = (note, correct)
        feedbackReset?.cancel()
        feedbackReset = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            if !Task.isCancelled { self?.feedback = nil }
        }
        scheduleSave()
    }

    /// Counts one finished question, round or piece of the current screen.
    func count() {
        let key = screen.rawValue
        data.updateDay { $0.counts[key, default: 0] += 1 }
        scheduleSave()
    }

    func complete(_ id: String) {
        data.completed.insert(id)
        count()
    }

    func submit(score: Int) {
        data.scores[screen.rawValue] = max(best, score)
        count()
    }

    var best: Int { data.scores[screen.rawValue] ?? 0 }

    func saveWeakness(_ weakness: [Int: Int]) {
        data.weakness = weakness
        scheduleSave()
    }

    // MARK: Playback

    func play(_ piece: Piece, bpm: Double) { play(piece.recorded(bpm: bpm), id: piece.id) }

    /// `hidden` plays without lighting up the keys, for ear training.
    func play(_ notes: [RecordedNote], id: String, loops: Bool = false, hidden: Bool = false,
              then finish: (() -> Void)? = nil) {
        stopPlayback()
        guard !notes.isEmpty else { return }
        var events: [(time: Double, event: NoteEvent)] = []
        for note in notes {
            events.append((note.start, .on(note: note.note, velocity: note.velocity)))
            events.append((note.start + note.duration, .off(note: note.note)))
        }
        // Offs first at equal times so repeated notes sound again.
        func order(_ event: NoteEvent) -> Int { if case .off = event { 0 } else { 1 } }
        events.sort { ($0.time, order($0.event)) < ($1.time, order($1.event)) }
        let length = events.last?.time ?? 0

        playingID = id
        hidesPlayback = hidden
        playback = Task { [weak self] in
            var begin = ContinuousClock.now
            repeat {
                for item in events {
                    try? await Task.sleep(until: begin + .seconds(item.time), clock: .continuous)
                    guard !Task.isCancelled, let self else { return }
                    switch item.event {
                    case let .on(note, velocity):
                        self.playbackNotes.insert(note)
                        self.audio.noteOn(note, velocity: velocity)
                    case let .off(note):
                        self.endPlaybackNote(note)
                    case .pedal:
                        break
                    }
                }
                begin = begin + .seconds(length)
            } while loops && !Task.isCancelled
            self?.playingID = nil
            finish?()
        }
    }

    func stopPlayback() {
        playback?.cancel()
        playback = nil
        for note in playbackNotes { endPlaybackNote(note) }
        playingID = nil
        endCapture()
    }

    private func endPlaybackNote(_ note: Int) {
        playbackNotes.remove(note)
        if !userHeld.contains(note) { audio.noteOff(note) }
    }

    func startGroove(_ groove: Groove) {
        stopGroove()
        self.groove = groove
        let interval = 60 / bpm / Double(groove.stepsPerBeat)
        let begin = ContinuousClock.now
        grooveTask = Task { [weak self] in
            var step = 0
            while !Task.isCancelled {
                try? await Task.sleep(until: begin + .seconds(Double(step) * interval), clock: .continuous)
                guard !Task.isCancelled, let self else { return }
                for note in groove.pattern[step % groove.pattern.count] { self.audio.drum(note) }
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

    // MARK: Studio

    func toggleRecording(over base: Take? = nil) {
        if isRecording {
            isRecording = false
            finishRecording()
            return
        }
        stopPlayback()
        recorder = NoteRecorder()
        overdubBase = base
        recordingStart = Self.now
        isRecording = true
        if let base { play(base.notes, id: base.id.uuidString) }
    }

    private func finishRecording() {
        let now = Self.now
        guard let base = overdubBase else {
            addTake(recorder.notes(at: now), prefix: "Bản ghi")
            return
        }
        overdubBase = nil
        stopPlayback()
        let layer = recorder.notes(at: now, origin: recordingStart)
        guard !layer.isEmpty else { return }
        let merged = (base.notes + layer).sorted { $0.start < $1.start }
        data.takes.insert(Take(name: "\(base.name) + lớp mới", notes: merged), at: 0)
        scheduleSave()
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
        data.takes.insert(Take(name: "\(prefix) \(time)", notes: notes), at: 0)
        scheduleSave()
    }

    func update(_ take: Take, _ change: (inout Take) -> Void) {
        guard let index = data.takes.firstIndex(where: { $0.id == take.id }) else { return }
        change(&data.takes[index])
        scheduleSave()
    }

    func delete(_ take: Take) {
        if playingID == take.id.uuidString { stopPlayback() }
        data.takes.removeAll { $0.id == take.id }
        scheduleSave()
    }

    func importMIDI() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.midi]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        attempt("Không mở được file MIDI") {
            let notes = try MIDIFile.read(Data(contentsOf: url))
            data.takes.insert(Take(name: url.deletingPathExtension().lastPathComponent, notes: notes), at: 0)
            scheduleSave()
        }
    }

    func exportMIDI(_ take: Take) {
        guard let url = askWhereToSave(take, extension: "mid") else { return }
        attempt("Không xuất được file") { try MIDIFile.data(for: take.notes).write(to: url, options: .atomic) }
    }

    /// Plays the take once in real time while writing what is heard.
    func exportAudio(_ take: Take) {
        guard let url = askWhereToSave(take, extension: "m4a") else { return }
        stopPlayback()
        attempt("Không xuất được âm thanh") {
            // `play` ends any running capture, so start capturing right after it.
            play(take.notes, id: take.id.uuidString) { [weak self] in
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(1.5))  // let the reverb ring out
                    self?.endCapture()
                }
            }
            try audio.startCapture(to: url)
            isCapturingAudio = true
        }
    }

    private func endCapture() {
        guard isCapturingAudio else { return }
        audio.stopCapture()
        isCapturingAudio = false
    }

    private func askWhereToSave(_ take: Take, extension fileExtension: String) -> URL? {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = take.name
            .replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: ".") + "." + fileExtension
        return panel.runModal() == .OK ? panel.url : nil
    }

    // MARK: Sound

    func select(_ instrument: Instrument) {
        attempt("Không đổi được âm thanh") {
            try audio.loadBuiltIn(program: instrument.program)
            soundName = instrument.name
            defaults.set(instrument.program, forKey: "program")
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

    /// Assigns the chosen files, in name order, to the white keys from C4 upwards.
    func chooseKeySounds() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.audio]
        panel.message = "Chọn nhiều file. File đầu gán cho C4, các file sau lần lượt vào phím trắng kế tiếp."
        guard panel.runModal() == .OK else { return }
        let files = panel.urls.sorted { $0.lastPathComponent < $1.lastPathComponent }
        let whites = (60...108).filter { !Note.isBlack($0) }
        attempt("Không mở được file âm thanh") {
            try audio.setPads(Dictionary(uniqueKeysWithValues: zip(whites, files)), volume: volume)
            soundName = "Tiếng riêng (\(min(files.count, whites.count)))"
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

    private func saveNow() {
        pendingSave = nil
        guard canSave else { return }
        attempt("Không lưu được dữ liệu") { try Store.save(data) }
    }

    private func attempt(_ message: String, _ work: () throws -> Void) {
        do { try work() } catch { errorMessage = "\(message): \(error.localizedDescription)" }
    }
}
