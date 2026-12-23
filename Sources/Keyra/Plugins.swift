import AppKit
import AVFoundation
import CoreAudioKit
import KeyraCore
import Observation

/// Instrument plug-ins (Audio Units): finding them, opening one, its own window, and remembering the choice.
@MainActor
@Observable
final class Plugins {
    struct Item: Identifiable, Hashable {
        let id: PluginID
        let name: String
        let manufacturer: String
        let version: String
        let isV3: Bool
        let hasOwnWindow: Bool

        static func == (lhs: Item, rhs: Item) -> Bool { lhs.id == rhs.id }
        func hash(into hasher: inout Hasher) { hasher.combine(id) }
    }

    /// Installed instruments, Apple's own last.
    private(set) var items: [Item] = []
    /// The plug-in now playing, if any.
    private(set) var current: Item?
    /// Set while a plug-in is being opened, which can take a few seconds.
    private(set) var loading: Item?
    private(set) var problem: String?
    /// Sounds the plug-in comes with, for a quick pick without its own window.
    private(set) var presets: [String] = []
    private(set) var presetIndex: Int?
    /// Extra delay the plug-in adds, in milliseconds.
    private(set) var latencyMs = 0.0
    var showsPanel = false

    @ObservationIgnored private unowned let model: AppModel
    @ObservationIgnored private let audio: AudioEngine
    @ObservationIgnored private let stateFile: URL
    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private var editor: NSWindow?
    @ObservationIgnored private var editorObserver: NSObjectProtocol?
    @ObservationIgnored private var registrationObserver: NSObjectProtocol?

    static let savedKey = "plugin"
    /// Off for the snapshot mode, so trying a plug-in there leaves the real choice alone.
    @ObservationIgnored var remembers = true

    init(model: AppModel, audio: AudioEngine, dataDirectory: URL) {
        self.model = model
        self.audio = audio
        stateFile = dataDirectory.appending(path: "plugin-state.plist")
        refresh()
        // Installing or removing a plug-in while the app is open updates the list by itself.
        registrationObserver = NotificationCenter.default.addObserver(
            forName: AVAudioUnitComponentManager.registrationsChangedNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    var installed: [Item] { items.filter { !$0.id.isApple } }
    var builtIn: [Item] { items.filter { $0.id.isApple } }

    func refresh() {
        let wanted = AudioComponentDescription(componentType: kAudioUnitType_MusicDevice, componentSubType: 0,
                                               componentManufacturer: 0, componentFlags: 0, componentFlagsMask: 0)
        // Apple's sampler and MIDI synth make no sound until given a sound bank, so only its DLS synth is offered.
        let silent: Set<String> = ["samp", "msyn"]
        items = AVAudioUnitComponentManager.shared().components(matching: wanted).compactMap { component in
            let description = component.audioComponentDescription
            let id = PluginID(type: description.componentType, subtype: description.componentSubType,
                              manufacturer: description.componentManufacturer)
            if id.isApple, silent.contains(PluginID.text(id.subtype)) { return nil }
            return Item(id: id, name: component.name, manufacturer: component.manufacturerName,
                        version: component.versionString,
                        isV3: description.componentFlags & AudioComponentFlags.isV3AudioUnit.rawValue != 0,
                        hasOwnWindow: component.hasCustomView)
        }
        .sorted { ($0.id.isApple ? 1 : 0, $0.manufacturer, $0.name) < ($1.id.isApple ? 1 : 0, $1.manufacturer, $1.name) }
    }

    // MARK: Choosing

    /// Opens `item` and plays the keyboard through it; `state` restores earlier settings.
    func use(_ item: Item, state: [String: Any]? = nil) async {
        guard loading == nil else { return }
        loading = item
        problem = nil
        defer { loading = nil }
        let description = AudioComponentDescription(componentType: item.id.type, componentSubType: item.id.subtype,
                                                    componentManufacturer: item.id.manufacturer, componentFlags: 0, componentFlagsMask: 0)
        do {
            let (unit, inProcess) = try await AudioEngine.makePlugin(description)
            if let state { unit.auAudioUnit.fullStateForDocument = state }
            closeEditor()
            try audio.usePlugin(unit, inProcess: inProcess)
            current = item
            model.soundName = item.name
            if remembers { defaults.set(item.id.saved, forKey: Self.savedKey) }
            readPresets(unit.auAudioUnit)
            latencyMs = unit.auAudioUnit.latency * 1000
            if state == nil { saveState() }
        } catch {
            problem = L("Không mở được \(item.name): \(error.localizedDescription)")
        }
    }

    /// Back to the app's own sounds; the sound menu calls this before loading one of them.
    func forget() {
        closeEditor()
        current = nil
        presets = []
        presetIndex = nil
        latencyMs = 0
        if remembers { defaults.removeObject(forKey: Self.savedKey) }
    }

    /// At launch: opens the plug-in chosen last time, with its settings.
    func restoreSaved() async {
        guard let text = defaults.string(forKey: Self.savedKey), let id = PluginID(saved: text) else { return }
        guard let item = items.first(where: { $0.id == id }) else {
            defaults.removeObject(forKey: Self.savedKey)
            model.errorMessage = L("Không tìm thấy plug-in đã chọn lần trước, có thể nó đã bị gỡ. Keyra dùng tiếng piano có sẵn.")
            return
        }
        await use(item, state: savedState())
        if current == nil {
            defaults.removeObject(forKey: Self.savedKey)
            model.errorMessage = L("Không mở được plug-in \(item.name). Keyra dùng tiếng piano có sẵn. Bạn có thể chọn lại trong Plug-in nhạc cụ.")
        }
    }

    // MARK: Sounds and settings

    private func readPresets(_ unit: AUAudioUnit) {
        let factory = unit.factoryPresets ?? []
        presets = factory.map(\.name)
        presetIndex = unit.currentPreset.flatMap { current in factory.firstIndex { $0.number == current.number } }
    }

    /// `index` counts in `presets`.
    func choosePreset(_ index: Int) {
        guard let unit = audio.pluginUnit?.auAudioUnit, let preset = unit.factoryPresets?[safe: index] else { return }
        unit.currentPreset = preset
        presetIndex = index
        saveState()
    }

    /// A short C major arpeggio and chord, to hear the sound without a keyboard.
    func playSample() {
        let notes = [60, 64, 67, 72].enumerated().map { RecordedNote(note: $0.element, velocity: 80, start: Double($0.offset) * 0.25, duration: 0.5) }
            + [60, 64, 67, 72].map { RecordedNote(note: $0, velocity: 90, start: 1.1, duration: 1.4) }
        model.play(notes, id: "plugin-sample")
    }

    /// Keeps the plug-in's settings, such as the sound picked in its own window, for next time.
    func saveState() {
        guard remembers, let state = audio.pluginUnit?.auAudioUnit.fullStateForDocument,
              let data = try? PropertyListSerialization.data(fromPropertyList: state, format: .binary, options: 0) else { return }
        try? FileManager.default.createDirectory(at: stateFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: stateFile, options: .atomic)
    }

    private func savedState() -> [String: Any]? {
        guard let data = try? Data(contentsOf: stateFile) else { return nil }
        return try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
    }

    // MARK: The plug-in's own window

    var hasEditor: Bool { editor != nil }

    func openEditor() {
        if let editor {
            editor.makeKeyAndOrderFront(nil)
            return
        }
        guard let unit = audio.pluginUnit, let item = current else { return }
        unit.auAudioUnit.requestViewController { [weak self] controller in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.showEditor(controller, for: unit, title: item.name) }
            }
        }
    }

    private func showEditor(_ controller: NSViewController?, for unit: AVAudioUnit, title: String) {
        guard audio.pluginUnit === unit else { return }
        var controller = controller
        // Plug-ins without a window of their own get the standard list of controls, when macOS can make one.
        if controller == nil, audio.pluginRunsInProcess {
            let generic = AUGenericView(audioUnit: unit.audioUnit)
            let holder = NSViewController()
            generic.frame.size = NSSize(width: max(generic.frame.width, 420), height: max(generic.frame.height, 200))
            holder.view = generic
            controller = holder
        }
        guard let controller else {
            problem = L("Plug-in này không có bảng điều khiển. Hãy chọn tiếng trong danh sách bên dưới.")
            return
        }
        let size = controller.preferredContentSize.width > 10 ? controller.preferredContentSize : controller.view.frame.size
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size.width > 10 ? size : NSSize(width: 640, height: 420)),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.contentViewController = controller
        window.title = title
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)
        editor = window
        editorObserver = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.editorClosed() }
        }
    }

    private func editorClosed() {
        saveState()
        if let unit = audio.pluginUnit?.auAudioUnit { readPresets(unit) }
        if let editorObserver { NotificationCenter.default.removeObserver(editorObserver) }
        editorObserver = nil
        editor = nil
    }

    private func closeEditor() {
        guard let editor else { return }
        editor.close()
    }

    /// Opens the folder plug-ins are installed in, to check an installation.
    func showFolder() {
        let folders = ["/Library/Audio/Plug-Ins/Components", NSHomeDirectory() + "/Library/Audio/Plug-Ins/Components"]
        let folder = folders.first { FileManager.default.fileExists(atPath: $0) } ?? folders[0]
        NSWorkspace.shared.open(URL(fileURLWithPath: folder))
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

extension Plugins {
    /// Development aid, `KEYRA_PLUGIN_CHECK=1 swift run Keyra`: opens every instrument plug-in, plays a chord
    /// through it into a file, prints how loud it came out, and quits. The saved choice is put back afterwards.
    func runCheck() async {
        let saved = defaults.string(forKey: Self.savedKey)
        print("plugin check: \(items.count) instrument plug-ins")
        for item in items {
            await use(item)
            guard current == item else {
                print("plugin check: \(item.name) (\(item.id)) failed to open: \(problem ?? "")")
                continue
            }
            do {
                try audio.startMeter()
                for note in [60, 64, 67] { audio.noteOn(note, velocity: 100, by: .playback) }
                try await Task.sleep(for: .seconds(1.2))
                for note in [60, 64, 67] { audio.noteOff(note, by: .playback) }
                try await Task.sleep(for: .seconds(0.3))
                let peak = audio.stopMeter()
                let hasView = await withCheckedContinuation { continuation in
                    audio.pluginUnit?.auAudioUnit.requestViewController { continuation.resume(returning: $0 != nil) }
                        ?? continuation.resume(returning: false)
                }
                print("plugin check: own window \(hasView)")
                print("plugin check: \(item.name) (\(item.id)) v3=\(item.isV3) inProcess=\(audio.pluginRunsInProcess) presets=\(presets.count) latency=\(latencyMs)ms peak=\(peak)")
            } catch {
                print("plugin check: \(item.name) error \(error)")
            }
        }
        forget()
        if let saved { defaults.set(saved, forKey: Self.savedKey) }
    }
}
