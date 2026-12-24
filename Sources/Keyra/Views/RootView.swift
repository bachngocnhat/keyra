import KeyraCore
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationSplitView {
            List(selection: Binding(get: { model.screen }, set: { if let next = $0 { model.screen = next } })) {
                ForEach(Screen.sections, id: \.title) { section in
                    Section {
                        ForEach(section.screens) { screen in
                            HStack(spacing: 10) {
                                IconTile(screen: screen)
                                Text(screen.title)
                            }
                            .padding(.vertical, 2)
                            .tag(screen)
                        }
                    } header: {
                        Text(section.title)
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(section.screens[0].palette.start)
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
            ScreenDetail()
            .navigationTitle(model.screen.title)
            .toolbar { toolbar }
        }
        .sheet(isPresented: Binding(get: { model.showsConnection }, set: { model.showsConnection = $0 })) { ConnectionPanel() }
        .sheet(isPresented: Binding(get: { model.showsMetronome }, set: { model.showsMetronome = $0 })) { MetronomePanel() }
        .sheet(isPresented: Binding(get: { model.plugins.showsPanel }, set: { model.plugins.showsPanel = $0 })) { PluginPanel().environment(model) }
        .alert("Keyra", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK") {}
        } message: {
            Text(model.errorMessage ?? "")
        }
        // Everything is built again in the new language, and dates and numbers follow it.
        .id(model.language)
        .environment(\.locale, Locale(identifier: model.language.rawValue))
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup {
            ConnectionButton()
            Button(L("Xuống một quãng tám"), systemImage: "chevron.left") { model.shiftOctave(-12) }
            Button(L("Lên một quãng tám"), systemImage: "chevron.right") { model.shiftOctave(12) }
            Menu {
                if model.soundPieceID != nil {
                    Text(L("Tiếng chọn lúc này được nhớ riêng cho bài đang mở"))
                }
                ForEach(Instrument.builtIn, id: \.self) { instrument in
                    Button(instrument.name) { model.select(instrument) }
                }
                Divider()
                Menu(L("Chồng thêm tiếng")) {
                    Picker(L("Chồng thêm tiếng"), selection: Binding(get: { model.layerProgram ?? -1 },
                                                                    set: { model.layerProgram = $0 >= 0 ? $0 : nil })) {
                        Text(L("Không")).tag(-1)
                        ForEach(Instrument.builtIn, id: \.self) { Text($0.name).tag($0.program) }
                    }
                    .pickerStyle(.inline).labelsHidden()
                }
                Menu(L("Tiếng khi app chơi (đệm, nghe mẫu)")) {
                    Picker(L("Tiếng khi app chơi (đệm, nghe mẫu)"), selection: Binding(get: { model.backingProgram ?? -1 },
                                                                                      set: { model.backingProgram = $0 >= 0 ? $0 : nil })) {
                        Text(L("Giống tiếng chính")).tag(-1)
                        ForEach(Instrument.builtIn, id: \.self) { Text($0.name).tag($0.program) }
                    }
                    .pickerStyle(.inline).labelsHidden()
                }
                Toggle(L("Dùng tiếng của đàn (app chỉ nghe và chấm)"), isOn: Binding(get: { model.usesPianoSound },
                                                                                   set: { model.usesPianoSound = $0 }))
                if let piece = model.soundPieceID, model.pieceSound(piece) != nil {
                    Button(L("Bỏ tiếng riêng của bài này")) { model.forgetPieceSound() }
                }
                Divider()
                Button(L("Một file cho cả đàn…")) { model.chooseSoundFile() }
                Button(L("Mỗi phím một file…")) { model.chooseKeySounds() }
                Divider()
                Button(L("Plug-in nhạc cụ (Audio Unit)…")) { model.plugins.showsPanel = true }
                if model.plugins.current != nil {
                    Button(L("Mở bảng điều khiển của plug-in")) { model.plugins.openEditor() }
                }
            } label: {
                Label(model.soundName, systemImage: "pianokeys").labelStyle(.titleAndIcon)
            }
            Menu {
                ForEach(Groove.all) { groove in Button(groove.title) { model.startGroove(groove) } }
                Divider()
                Button(L("Máy đếm nhịp luyện tập…")) { model.showsMetronome = true }
                Button(L("Tắt")) { model.stopGroove(); model.playback.stopMetronome() }
            } label: {
                Label(model.groove?.title ?? L("Nhịp"), systemImage: "metronome").labelStyle(.titleAndIcon)
            }
            Stepper("\(Int(model.bpm)) BPM", value: Binding(get: { model.bpm }, set: { model.bpm = $0 }), in: 40...200, step: 5)
            Button(model.studio.isRecording ? L("Dừng ghi") : L("Ghi"), systemImage: model.studio.isRecording ? "stop.circle.fill" : "record.circle") {
                model.studio.toggleRecording()
            }
            .labelStyle(.titleAndIcon)
            .tint(model.studio.isRecording ? .red : nil)
            SettingsLink { Label(L("Cài đặt"), systemImage: "gearshape") }
        }
    }
}

/// The open screen above the shared keyboard, on its coloured page.
struct ScreenDetail: View {
    @Environment(AppModel.self) private var model
    @AppStorage("showsCat") private var showsCat = true
    @State private var targets: [Int: String] = [:]
    /// The cat steps off while a game round is playing, so the notes fall right onto the keys.
    private var catIsOut: Bool { showsCat && !model.isRoundPlaying }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                // During a session, its steps stay in sight above every screen, except over a game round.
                if model.session?.isFinished == false, !model.isRoundPlaying {
                    SessionBar().padding(.horizontal, 24).padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                if model.screen.hasBanner {
                    ScreenBanner().padding(.horizontal, 24).padding(.top, 16).padding(.bottom, 4)
                }
                content.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            // Room for the cat, so it never sits on top of the screen's content.
            .padding(.bottom, catIsOut ? StrollingCat.size - StrollingCat.overlap : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .entrance()
            .id(model.screen)
            .overlay(alignment: .bottom) { NoteSparks().frame(height: 130).padding(.horizontal, 32) }
            .overlay(alignment: .top) { ToastView() }
            .overlay { SessionDoneCard() }
            PianoCase { PianoView(targets: targets) }
                // The cat lives on top of the keyboard.
                .overlay(alignment: .top) {
                    if catIsOut {
                        StrollingCat().padding(.horizontal, 24).offset(y: -StrollingCat.size + StrollingCat.overlap)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 18)
        }
        .onPreferenceChange(TargetsKey.self) { targets = $0 }
        .background { AppBackground(palette: model.screen.palette) }
        .tint(model.tint)
    }

    @ViewBuilder private var content: some View {
        switch model.screen {
        case .today: TodayView()
        case .roadmap: RoadmapView()
        case .course: CourseView()
        case .stats: StatsView()
        case .findNote: FindNoteView()
        case .staff: StaffView()
        case .exercises: PieceBrowser(pieces: Library.exercises, levels: Library.exerciseLevels)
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
        case .fireflies: FireflyView()
        case .frog: FrogView()
        case .mountain: MountainView()
        case .heartbeat: HeartbeatView()
        case .studio: StudioView()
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

/// A small score tile with its own colour and icon, chosen from the title.
struct Stat: View {
    let title: String
    let value: String

    private var style: (icon: String, palette: Palette) {
        switch title {
        case "Đúng": ("checkmark", Palette(start: Color(hex: 0x2FBF71), end: Color(hex: 0x16936B)))
        case "Sai": ("xmark", Palette.coral)
        case "Chuỗi", "Liên tiếp": ("flame.fill", Palette.amber)
        case "Chính xác", "Độ đều": ("scope", Palette.sky)
        case "Điểm": ("star.fill", Palette(start: Color(hex: 0xF7B500), end: Color(hex: 0xEE7A16)))
        case "Cấp": ("bolt.fill", Palette.orchid)
        case "Mạng": ("heart.fill", Palette.flamingo)
        case "Vòng": ("repeat", Palette.aqua)
        case "Nốt mỗi giây": ("speedometer", Palette.lime)
        case "Đom đóm": ("sparkle", Palette.dusk)
        case "Bước nhảy": ("arrow.up.forward", Palette.pond)
        case "Độ cao": ("mountain.2.fill", Palette.peak)
        default: ("music.note", Palette.violet)
        }
    }

    var body: some View {
        let style = style
        HStack(spacing: 10) {
            Image(systemName: style.icon)
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(Color.white)
                .frame(width: 34, height: 34)
                .background(style.palette.gradient, in: Circle())
                .shadow(color: style.palette.end.opacity(0.4), radius: 4, y: 2)
            VStack(alignment: .leading, spacing: 0) {
                Text(value).font(.system(size: 24, weight: .heavy, design: .rounded)).monospacedDigit()
                    .foregroundStyle(style.palette.end)
                Text(tr(title)).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 16)
        .padding(.vertical, 8)
        .frame(minWidth: 110, alignment: .leading)
        .background(.background, in: Capsule())
        .overlay(Capsule().stroke(style.palette.start.opacity(0.25), lineWidth: 1.5))
        .shadow(color: style.palette.end.opacity(0.15), radius: 8, y: 4)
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
                    CatSwitch()
                    Spacer()
                    ConnectionLight()
                }
            }
            .frame(height: 26)
            // A rainbow felt strip instead of the usual red.
            Rectangle().fill(LinearGradient(colors: [Draw.coral, Draw.sun, Draw.mint, Draw.sky, Draw.grape, Draw.coral],
                                            startPoint: .leading, endPoint: .trailing)).frame(height: 5)
            keys.frame(height: 184)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
        .background(LinearGradient(colors: [Color(hex: 0x3A3444), Color(hex: 0x17141D)], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.3), radius: 16, y: 8)
    }
}

/// Shows or hides the cat that sits on the keyboard.
struct CatSwitch: View {
    @AppStorage("showsCat") private var showsCat = true

    var body: some View {
        Button {
            withAnimation(.snappy) { showsCat.toggle() }
        } label: {
            Image(systemName: showsCat ? "cat.fill" : "cat")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(showsCat ? Color(hex: 0xE3BE72) : Color.white.opacity(0.4))
                .frame(width: 26, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 2)
        .help(showsCat ? L("Ẩn mèo trên đàn") : L("Cho mèo ra đàn"))
        .accessibilityLabel(showsCat ? L("Ẩn mèo trên đàn") : L("Cho mèo ra đàn"))
    }
}

extension View {
    /// Receives every key press while this view is the current exercise.
    func onPianoKey(_ action: @escaping (PlayedNote) -> Void) -> some View { modifier(PianoKeyReceiver(action: action)) }
}

private struct PianoKeyReceiver: ViewModifier {
    @Environment(AppModel.self) private var model
    let action: (PlayedNote) -> Void
    @State private var id: UUID?

    func body(content: Content) -> some View {
        content
            .onAppear {
                // Appearing twice must not leave a stale listener behind.
                if let id { model.stopListening(id) }
                id = model.listen(action)
            }
            .onDisappear {
                if let id { model.stopListening(id) }
                id = nil
            }
    }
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

/// The cat reacting to the latest key press.
struct Companion: View {
    @Environment(AppModel.self) private var model
    var size = 110.0

    var body: some View {
        // Checked a few times a second, so a passing reaction ends and a long quiet sends it to sleep.
        TimelineView(.periodic(from: .now, by: 0.25)) { _ in
            MascotView(mood: model.catMood()).frame(width: size, height: size)
        }
        .onTapGesture { model.petCat() }
    }
}
