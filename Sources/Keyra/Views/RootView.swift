import KeyraCore
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var targets: [Int: String] = [:]

    var body: some View {
        NavigationSplitView {
            List(selection: Binding(get: { model.screen }, set: { if let next = $0 { model.screen = next } })) {
                ForEach(Screen.sections, id: \.title) { section in
                    Section(section.title) {
                        ForEach(section.screens) { screen in
                            HStack(spacing: 10) {
                                IconTile(screen: screen)
                                Text(screen.title)
                            }
                            .padding(.vertical, 2)
                            .tag(screen)
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
            .safeAreaInset(edge: .top) {
                HStack(spacing: 8) {
                    MascotView().frame(width: 44, height: 44)
                    Text("Keyra").font(.system(size: 24, weight: .bold, design: .rounded)).foregroundStyle(Palette.violet.gradient)
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .safeAreaInset(edge: .bottom) {
                ConnectionTile().padding(12)
            }
        } detail: {
            VStack(spacing: 0) {
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .entrance()
                    .id(model.screen)
                    .overlay(alignment: .bottom) { NoteSparks().frame(height: 130).padding(.horizontal, 32) }
                    .overlay(alignment: .top) { ToastView() }
                PianoCase { PianoView(targets: targets) }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 18)
            }
            .onPreferenceChange(TargetsKey.self) { targets = $0 }
            .background { AppBackground(palette: model.screen.palette) }
            .tint(model.tint)
            .navigationTitle(model.screen.title)
            .toolbar { toolbar }
        }
        .sheet(isPresented: Binding(get: { model.showsConnection }, set: { model.showsConnection = $0 })) { ConnectionPanel() }
        .alert("Keyra", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK") {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    @ViewBuilder private var content: some View {
        switch model.screen {
        case .today: TodayView()
        case .roadmap: RoadmapView()
        case .stats: StatsView()
        case .findNote: FindNoteView()
        case .staff: StaffView()
        case .exercises: PieceBrowser(pieces: Library.exercises)
        case .scales: ScalesView()
        case .songs: SongsView()
        case .rhythm: RhythmView()
        case .chords: ChordsView()
        case .progressions: ProgressionsView()
        case .circle: CircleView()
        case .freePlay: FreePlayView()
        case .ear: EarView()
        case .theory: TheoryView()
        case .fallingNotes: FallingNotesView()
        case .shooter: ShooterView()
        case .echo: EchoView()
        case .chordTower: ChordTowerView()
        case .scaleRace: ScaleRaceView()
        case .dynamics: DynamicsView()
        case .studio: StudioView()
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup {
            ConnectionButton()
            Button("Xuống một quãng tám", systemImage: "chevron.left") { model.shiftOctave(-12) }
            Button("Lên một quãng tám", systemImage: "chevron.right") { model.shiftOctave(12) }
            Menu {
                ForEach(Instrument.builtIn, id: \.self) { instrument in
                    Button(instrument.name) { model.select(instrument) }
                }
                Divider()
                Button("Một file cho cả đàn…") { model.chooseSoundFile() }
                Button("Mỗi phím một file…") { model.chooseKeySounds() }
            } label: {
                Label(model.soundName, systemImage: "pianokeys").labelStyle(.titleAndIcon)
            }
            Menu {
                ForEach(Groove.all) { groove in Button(groove.title) { model.startGroove(groove) } }
                Divider()
                Button("Tắt") { model.stopGroove() }
            } label: {
                Label(model.groove?.title ?? "Nhịp", systemImage: "metronome").labelStyle(.titleAndIcon)
            }
            Stepper("\(Int(model.bpm)) BPM", value: Binding(get: { model.bpm }, set: { model.bpm = $0 }), in: 40...200, step: 5)
            Button(model.isRecording ? "Dừng ghi" : "Ghi", systemImage: model.isRecording ? "stop.circle.fill" : "record.circle") {
                model.toggleRecording()
            }
            .labelStyle(.titleAndIcon)
            .tint(model.isRecording ? .red : nil)
            SettingsLink { Label("Cài đặt", systemImage: "gearshape") }
        }
    }
}

/// Lets each screen tell the shared keyboard which keys to outline.
struct TargetsKey: PreferenceKey {
    static let defaultValue: [Int: String] = [:]
    static func reduce(value: inout [Int: String], nextValue: () -> [Int: String]) {
        value.merge(nextValue()) { $1 }
    }
}

extension Color {
    /// Warm off-white in light mode, charcoal in dark mode, so both key colours stand out.
    static let canvas = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1)
            : NSColor(red: 0.965, green: 0.96, blue: 0.945, alpha: 1)
    })
}

struct Stat: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 26, weight: .bold, design: .rounded)).monospacedDigit()
            Text(title).font(.callout).foregroundStyle(.secondary)
        }
        .frame(minWidth: 74)
        .card(padding: 11, radius: 18)
    }
}

/// The body of the piano: dark lacquer, a brass name plate and a strip of red felt.
struct PianoCase<Keys: View>: View {
    @ViewBuilder let keys: Keys

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("K E Y R A").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color(hex: 0xE3BE72))
                HStack {
                    Spacer()
                    ConnectionLight()
                }
            }
            .frame(height: 26)
            Rectangle().fill(Color(hex: 0x9E2436)).frame(height: 5)
            keys.frame(height: 184)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
        .background(LinearGradient(colors: [Color(hex: 0x3A3444), Color(hex: 0x17141D)], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.3), radius: 16, y: 8)
    }
}

extension View {
    /// Receives every key press while this view is the current exercise.
    func onPianoKey(_ action: @escaping (PlayedNote) -> Void) -> some View { modifier(PianoKeyReceiver(action: action)) }
}

private struct PianoKeyReceiver: ViewModifier {
    @Environment(AppModel.self) private var model
    let action: (PlayedNote) -> Void

    func body(content: Content) -> some View { content.onAppear { model.onNote = action } }
}

struct Heading: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(.system(size: 38, weight: .bold, design: .rounded)).multilineTextAlignment(.center)
            Text(detail).font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
    }
}

struct MainButton: View {
    @Environment(AppModel.self) private var model
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, action: action).buttonStyle(PillButtonStyle(palette: model.screen.palette))
    }
}

/// The songbird reacting to the latest key press.
struct Companion: View {
    @Environment(AppModel.self) private var model
    var size = 110.0

    var body: some View {
        MascotView(mood: model.feedback.map { $0.correct ? .happy : .sad } ?? .calm).frame(width: size, height: size)
    }
}
