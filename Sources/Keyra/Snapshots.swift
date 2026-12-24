import AppKit
import KeyraCore
import SwiftUI

/// Development aid: `KEYRA_SNAPSHOTS=<folder> swift run Keyra` draws every screen into an off-screen
/// window, writes one PNG per screen, and quits. Uses sample data and never touches the real save folder.
@MainActor
enum Snapshots {
    private static var activity: NSObjectProtocol?
    /// With `KEYRA_SNAPSHOT_DEMO=1` the new games open in the middle of a round, so their drawing can be checked.
    nonisolated static let showsDemo = ProcessInfo.processInfo.environment["KEYRA_SNAPSHOT_DEMO"] != nil
    /// `KEYRA_COURSE=course-3` or `course-3a` opens that lesson or piece of the course.
    nonisolated static let coursePage = ProcessInfo.processInfo.environment["KEYRA_COURSE"]

    static var folder: URL? {
        ProcessInfo.processInfo.environment["KEYRA_SNAPSHOTS"].map { URL(fileURLWithPath: $0, isDirectory: true) }
    }

    static func run(into folder: URL) {
        print("snapshot: writing to \(folder.path)")
        // Without a visible window macOS would nap the app and stretch every wait.
        activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "Drawing snapshots")
        let model = AppModel(dataDirectory: FileManager.default.temporaryDirectory.appending(path: "KeyraSnapshots-\(UUID().uuidString)"))
        model.useSampleData(sampleData())
        // `KEYRA_IMPORT=/path/score.musicxml` adds a score to “Your scores”, as `import-sample`.
        if let path = ProcessInfo.processInfo.environment["KEYRA_IMPORT"] {
            try? FileManager.default.createDirectory(at: model.scoresFolder, withIntermediateDirectories: true)
            try? FileManager.default.copyItem(at: URL(fileURLWithPath: path), to: model.scoresFolder.appending(path: "sample.musicxml"))
            model.courseImports = AppModel.loadImports(from: model.scoresFolder)
        }
        // Only for this run; the saved choice is left alone.
        if let code = ProcessInfo.processInfo.environment["KEYRA_LANGUAGE"], let language = Language(rawValue: code) {
            Localization.language = language
        }
        if let appearance = ProcessInfo.processInfo.environment["KEYRA_APPEARANCE"] {
            NSApp.appearance = NSAppearance(named: appearance == "dark" ? .darkAqua : .aqua)
        }
        let only = ProcessInfo.processInfo.environment["KEYRA_SCREENS"]?.split(separator: ",").map(String.init)
        let screens = Screen.allCases.filter { only?.contains($0.rawValue) ?? true }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        if ProcessInfo.processInfo.environment["KEYRA_SNAPSHOT_MASCOT"] != nil {
            // The cat in every mood on light and dark, and the app icon at full size.
            let sheet = VStack(spacing: 0) {
                ForEach([Color.white, Color(hex: 0x1E1B2E)], id: \.self) { background in
                    VStack(spacing: 10) {
                        ForEach([Array(Mood.allCases.prefix(5)), Array(Mood.allCases.suffix(5))], id: \.self) { row in
                            HStack(spacing: 20) {
                                ForEach(row, id: \.self) { mood in
                                    VStack(spacing: 2) {
                                        MascotView(mood: mood, isAnimated: false).frame(width: 180, height: 180)
                                        Text(mood.rawValue).font(.caption).foregroundStyle(.gray)
                                    }
                                }
                            }
                        }
                        HStack(spacing: 20) {
                            ForEach([0.0, 1.2, 2.4, 3.6], id: \.self) { phase in
                                MascotView(mood: .calm, isAnimated: false, walk: phase).frame(width: 90, height: 90)
                            }
                            MascotView(mood: .calm, isAnimated: false).frame(width: 40, height: 40)
                        }
                    }
                    .padding(20).background(background)
                }
            }
            for (name, view, scale) in [("mascot", AnyView(sheet), 2.0), ("icon", AnyView(AppIconView().frame(width: 1024, height: 1024)), 1.0),
                                       ("launch", AnyView(LaunchView(done: {}, isStill: true).frame(width: 1000, height: 640)), 1.0)] {
                let renderer = ImageRenderer(content: view)
                renderer.scale = scale
                if let tiff = renderer.nsImage?.tiffRepresentation, let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
                    try? png.write(to: folder.appending(path: "\(name).png"))
                }
            }
            NSApp.terminate(nil)
            return
        }

        if ProcessInfo.processInfo.environment["KEYRA_SNAPSHOT_HANDS"] != nil {
            // Several chords and both hands side by side, to check the hand drawing.
            let cases: [(Chord, Int, Chord.Hand)] = [
                (Chord(root: 60, quality: .major), 0, .right), (Chord(root: 62, quality: .major), 0, .right),
                (Chord(root: 63, quality: .minor), 1, .right), (Chord(root: 60, quality: .major), 0, .left),
                (Chord(root: 67, quality: .major), 2, .left), (Chord(root: 66, quality: .minor), 0, .left),
            ]
            let grid = VStack(spacing: 10) {
                ForEach(0..<3) { row in
                    HStack(spacing: 10) {
                        ForEach(0..<2) { column in
                            let item = cases[row * 2 + column]
                            HandView(notes: item.0.notes(inversion: item.1), fingers: item.0.fingers(inversion: item.1, hand: item.2), hand: item.2)
                                .frame(width: 380, height: 220).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
            }
            .padding(10).background(Color.gray.opacity(0.2))
            let renderer = ImageRenderer(content: grid)
            renderer.scale = 1
            if let tiff = renderer.nsImage?.tiffRepresentation, let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
                try? png.write(to: folder.appending(path: "hands.png"))
            }
            NSApp.terminate(nil)
            return
        }

        if let id = ProcessInfo.processInfo.environment["KEYRA_SNAPSHOT_REVIEW"], let score = Course.scores[id] {
            // A made-up run of a course piece, a little rushed in places and loud everywhere, to check the review sheet.
            var played: [RecordedNote] = []
            for (index, note) in score.notes.enumerated() {
                guard let pitch = note.pitch, !note.isTiedFromPrevious, index % 11 != 5 else { continue }
                let shift = score.bar(at: note.start) == 1 ? -0.22 : (index % 7 == 3 ? 0.18 : 0.02)
                played.append(RecordedNote(note: pitch, velocity: note.staff == .upper ? 78 + index % 9 : 88 + index % 5,
                                           start: (note.start + shift) * 0.75, duration: note.length * 0.75 * (index % 5 == 0 ? 0.4 : 0.9)))
            }
            played.append(RecordedNote(note: 61, velocity: 70, start: 2.1 * 0.75, duration: 0.2))
            let review = RunReview(score: score, hand: .both, played: played, secondsPerBeat: 0.75)
            let renderer = ImageRenderer(content: RunReviewView(score: score, review: review, isStill: true).environment(model)
                .background(Color(nsColor: .windowBackgroundColor)))
            renderer.scale = 1
            if let tiff = renderer.nsImage?.tiffRepresentation, let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
                try? png.write(to: folder.appending(path: "review.png"))
            }
            NSApp.terminate(nil)
            return
        }
        // `KEYRA_SNAPSHOT_PANEL=metronome` or `settings` draws that panel alone.
        if let name = ProcessInfo.processInfo.environment["KEYRA_SNAPSHOT_PANEL"] {
            let panel: AnyView = name == "settings" ? AnyView(SettingsView().frame(height: 820)) : AnyView(MetronomePanel())
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 860), styleMask: [.titled], backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: .darkAqua)
            window.contentView = NSHostingView(rootView: panel.environment(model).background(Color(nsColor: .windowBackgroundColor)))
            window.layoutIfNeeded()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                if let view = window.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.cacheDisplay(in: view.bounds, to: rep)
                    try? rep.representation(using: .png, properties: [:])?.write(to: folder.appending(path: "\(name).png"))
                }
                NSApp.terminate(nil)
            }
            return
        }
        // `KEYRA_SNAPSHOT_JOURNAL=course-2a` draws that piece's notebook page, with its progress chart.
        if let id = ProcessInfo.processInfo.environment["KEYRA_SNAPSHOT_JOURNAL"], let score = Course.scores[id] {
            let renderer = ImageRenderer(content: JournalPage(score: score, log: model.data.journal[id]).frame(width: 460).padding(18)
                .environment(model).background(Color(nsColor: .windowBackgroundColor)))
            renderer.scale = 2
            if let tiff = renderer.nsImage?.tiffRepresentation, let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
                try? png.write(to: folder.appending(path: "journal.png"))
            }
            NSApp.terminate(nil)
            return
        }
        // `KEYRA_SESSION=20` starts a 20-minute practice session; `done` shows its last card.
        if let value = ProcessInfo.processInfo.environment["KEYRA_SESSION"] {
            model.startSession(minutes: Int(value) ?? 20)
            if value == "done", var run = model.session {
                run.index = run.steps.count - 1
                model.session = run
                model.nextSessionStep()
            }
        }

        if coursePage == "pdf" {
            // `KEYRA_COURSE=pdf` writes the notebook and the certificate as PDF files, as saving them would.
            let pieces = Course.lessons.flatMap(\.pieces).filter { model.data.journal[$0.id] != nil }
            writePDF(notebookPages(pieces: pieces, journal: model.data.journal, stars: model.data.stars), to: folder.appending(path: "notebook.pdf"))
            let lessons = Course.lessons
            writePDF([AnyView(CertificatePage(name: "Keyra", stars: 87, total: lessons.flatMap(\.pieces).count * 3, lessons: lessons.count,
                                              date: .now, scale: 1))], to: folder.appending(path: "certificate.pdf"))
            NSApp.terminate(nil)
            return
        }

        // `KEYRA_SNAPSHOT_SIZE=1920x1050` draws a larger window.
        let custom = ProcessInfo.processInfo.environment["KEYRA_SNAPSHOT_SIZE"]?.split(separator: "x").compactMap { Double($0) }
        let size = custom?.count == 2 ? NSSize(width: custom![0], height: custom![1]) : NSSize(width: 1280, height: 820)
        let window = OffscreenWindow(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: AnyView(RootView().environment(model)))
        window.contentView = host
        window.title = "Keyra"
        // On a screen, so the window server draws it, but behind the desktop picture, so nobody sees it.
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) - 1)
        window.setFrameOrigin(NSScreen.main?.visibleFrame.origin ?? .zero)
        window.orderFrontRegardless()

        Task { @MainActor in
            for screen in screens {
                model.screen = screen
                print("snapshot: \(screen.rawValue)")
                // Let the entrance animation and any layout settle.
                try? await Task.sleep(for: .milliseconds(900))
                let url = folder.appending(path: "\(screen.rawValue).png")
                if ProcessInfo.processInfo.environment["KEYRA_RENDERER"] == "image" {
                    // Works with the screen locked, but AppKit controls and scroll views come out blank.
                    let renderer = ImageRenderer(content: ScreenDetail().environment(model)
                        .environment(\.colorScheme, ProcessInfo.processInfo.environment["KEYRA_APPEARANCE"] == "dark" ? .dark : .light)
                        .frame(width: size.width - 210, height: size.height - 52))
                    renderer.scale = 1
                    if let image = renderer.nsImage, let tiff = image.tiffRepresentation,
                       let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
                        try? png.write(to: url)
                    }
                    continue
                }
                // Captures just this window, even though other windows cover it.
                let capture = Process()
                capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                capture.arguments = ["-x", "-o", "-l", "\(window.windowNumber)", url.path]
                try? capture.run()
                capture.waitUntilExit()
            }
            if only?.contains("plugins") == true { await capturePlugins(model: model, into: folder) }
            NSApp.terminate(nil)
        }
    }

    /// The plug-in guide, before and after choosing macOS's own synth as a plug-in.
    private static func capturePlugins(model: AppModel, into folder: URL) async {
        model.plugins.remembers = false
        let window = OffscreenWindow(contentRect: NSRect(x: 0, y: 0, width: 680, height: 700), styleMask: [.titled],
                                     backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: PluginPanel().environment(model))
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) - 1)
        window.setFrameOrigin(NSScreen.main?.visibleFrame.origin ?? .zero)
        window.orderFrontRegardless()
        func shoot(_ name: String) async {
            try? await Task.sleep(for: .milliseconds(900))
            let capture = Process()
            capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            capture.arguments = ["-x", "-o", "-l", "\(window.windowNumber)", folder.appending(path: "\(name).png").path]
            try? capture.run()
            capture.waitUntilExit()
        }
        print("snapshot: plugins")
        await shoot("plugins")
        if let synth = model.plugins.builtIn.first {
            await model.plugins.use(synth)
            window.setContentSize(NSSize(width: 680, height: 1180))
            await shoot("plugins-chosen")
        }
    }

    /// A learner a couple of weeks in, so every screen has something to show.
    static func sampleData() -> PlayerData {
        var data = PlayerData()
        let calendar = Calendar.current
        for offset in [0, 1, 2, 3, 5, 6, 9] {
            let date = calendar.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            data.updateDay(date) { day in
                day.seconds = Double([540, 900, 1260, 300, 720, 1500, 600][offset % 7])
                day.counts = ["findNote": 12, "exercises": 1, "chords": 3]
            }
        }
        for pitch in 0..<12 { data.noteStats[pitch] = NoteStat(correct: 20 + pitch * 7, wrong: [2, 9, 1, 6, 3, 1, 11, 2, 5, 3, 8, 1][pitch]) }
        data.weakness = [1: 3, 6: 2, 10: 1]
        data.completed = ["five-right", "five-left", "twinkle", "thumb-under"]
        data.scores = ["fallingNotes": 1240, "shooter": 320, "echo": 5, "chordTower": 14, "scaleRace": 860, "dynamics": 9, "fireflies": 1520, "frog": 240, "mountain": 780, "heartbeat": 410]
        // A few tries of one piece: wrong notes in bar 2, rushing in bar 3, getting better.
        if let piece = Course.scores["course-2a"] {
            var log = PieceLog()
            for (round, skill) in [0.55, 0.7, 0.8, 0.9].enumerated() {
                var practice = ScorePractice(score: piece, hand: .both, mode: .timed)
                var played: [RecordedNote] = []
                for (index, target) in practice.targets.enumerated() {
                    let bar = piece.bar(at: target.start)
                    if Double(index % 10) / 10 >= skill { continue }
                    if bar == 1, index % 2 == 0 { practice.press(target.pitch + 2, atBeat: target.start) }
                    let beat = target.start + (bar == 2 ? -0.25 * (1 - skill) * 2 : 0.03)
                    practice.press(target.pitch, atBeat: beat)
                    played.append(RecordedNote(note: target.pitch, velocity: 70, start: beat, duration: 0.8))
                }
                practice.expire(atBeat: piece.length + 1)
                let review = RunReview(score: piece, hand: .both, played: played, secondsPerBeat: 1)
                log.record(practice, score: piece, tempo: 0.8, hand: .both, isSection: false, stars: practice.stars(tempo: 0.8),
                           review: review, on: calendar.date(byAdding: .day, value: round - 4, to: Date()) ?? Date())
            }
            data.journal["course-2a"] = log
        }
        data.stars = ["course-1a": 3, "course-1b": 2, "course-2a": 2, "course-2b": 1, "course-3a": 1]
        data.finishedPiece("twinkle", on: calendar.date(byAdding: .day, value: -4, to: Date()) ?? Date())
        data.finishedPiece("five-right", on: calendar.date(byAdding: .day, value: -2, to: Date()) ?? Date())
        let melody = [60, 64, 67, 72, 67, 64, 62, 65, 69, 72, 71, 67]
        data.takes = [
            Take(name: "Ý tưởng buổi sáng", notes: melody.enumerated().map { RecordedNote(note: $0.element, velocity: 80, start: Double($0.offset) * 0.4, duration: 0.35) }),
            Take(name: "Bản ghi giai điệu", notes: melody.reversed().enumerated().map { RecordedNote(note: $0.element - 12, velocity: 70, start: Double($0.offset) * 0.5, duration: 0.45) }),
        ]
        return data
    }
}

/// Stays exactly where it is put.
private final class OffscreenWindow: NSWindow {
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}
