import AppKit
import KeyraCore
import Observation
import UniformTypeIdentifiers

/// Recording, overdubbing, the idea journal, and moving takes in and out of the app.
@MainActor
@Observable
final class Studio {
    private(set) var isRecording = false
    private(set) var isCapturingAudio = false
    var loopsPlayback = false

    @ObservationIgnored private unowned let model: AppModel
    @ObservationIgnored private let audio: AudioEngine
    @ObservationIgnored private var recorder = NoteRecorder()
    @ObservationIgnored private var journal = NoteRecorder(keepLast: 300)
    /// When overdubbing, the take being played underneath.
    @ObservationIgnored private var overdubBase: Take?
    @ObservationIgnored private var recordingStart = 0.0

    init(model: AppModel, audio: AudioEngine) {
        self.model = model
        self.audio = audio
    }

    private var playback: Playback { model.playback }

    /// Every key press and release passes through here.
    func record(_ event: NoteEvent, at time: Double) {
        journal.handle(event, at: time)
        if isRecording { recorder.handle(event, at: time) }
    }

    func toggleRecording(over base: Take? = nil) {
        if isRecording {
            isRecording = false
            finishRecording()
            return
        }
        model.stopPlayback()
        recorder = NoteRecorder()
        overdubBase = base
        recordingStart = AppModel.now
        isRecording = true
        if let base { playback.play(base.notes, id: base.id.uuidString) }
    }

    private func finishRecording() {
        let now = AppModel.now
        guard let base = overdubBase else {
            addTake(recorder.notes(at: now), prefix: L("Bản ghi"))
            return
        }
        overdubBase = nil
        model.stopPlayback()
        let layer = recorder.notes(at: now, origin: recordingStart)
        guard !layer.isEmpty else { return }
        let merged = (base.notes + layer).sorted { $0.start < $1.start }
        model.changeTakes { $0.insert(Take(name: L("\(base.name) + lớp mới"), notes: merged), at: 0) }
    }

    /// Saves the last five minutes, even if recording was never started.
    func saveJournal() {
        let notes = journal.notes(at: AppModel.now)
        if notes.isEmpty {
            model.errorMessage = L("Bạn chưa chơi nốt nào trong 5 phút vừa qua.")
        } else {
            addTake(notes, prefix: L("Ý tưởng"))
        }
    }

    private func addTake(_ notes: [RecordedNote], prefix: String) {
        guard !notes.isEmpty else { return }
        let time = Date().formatted(date: .numeric, time: .shortened)
        model.changeTakes { $0.insert(Take(name: "\(prefix) \(time)", notes: notes), at: 0) }
    }

    func update(_ take: Take, _ change: (inout Take) -> Void) {
        model.changeTakes { takes in
            guard let index = takes.firstIndex(where: { $0.id == take.id }) else { return }
            change(&takes[index])
        }
    }

    func delete(_ take: Take) {
        if playback.playingID == take.id.uuidString { model.stopPlayback() }
        model.changeTakes { $0.removeAll { $0.id == take.id } }
    }

    func importMIDI() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.midi]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.attempt(L("Không mở được file MIDI")) {
            let notes = try MIDIFile.read(Data(contentsOf: url))
            model.changeTakes { $0.insert(Take(name: url.deletingPathExtension().lastPathComponent, notes: notes), at: 0) }
        }
    }

    func exportMIDI(_ take: Take) {
        guard let url = askWhereToSave(take, extension: "mid") else { return }
        model.attempt(L("Không xuất được file")) { try MIDIFile.data(for: take.notes).write(to: url, options: .atomic) }
    }

    /// Plays the take once in real time while writing what is heard.
    func exportAudio(_ take: Take) {
        guard let url = askWhereToSave(take, extension: "m4a") else { return }
        model.stopPlayback()
        model.attempt(L("Không xuất được âm thanh")) {
            // `play` ends any running capture, so start capturing right after it.
            playback.play(take.notes, id: take.id.uuidString) { [weak self] in
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(1.5))  // let the reverb ring out
                    self?.endCapture()
                }
            }
            try audio.startCapture(to: url)
            isCapturingAudio = true
        }
    }

    func endCapture() {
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
}
