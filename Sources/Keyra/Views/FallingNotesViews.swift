import KeyraCore
import SwiftUI

/// A shelf of songs in the Falling Notes library.
struct SongShelf: Identifiable {
    let id: String
    let title: String
    let songs: [FallingSong]
}

/// Falling Notes: pick a song and a level, then play the notes as they reach the line above the keys.
struct FallingNotesView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("falling.song") private var songID = "twinkle"
    @AppStorage("falling.difficulty") private var difficultyName = FallingDifficulty.easy.rawValue
    @AppStorage("falling.names") private var showsNames = true
    @AppStorage("falling.fingers") private var showsFingers = true
    @AppStorage("falling.staff") private var showsStaff = true
    @State private var hand = Hand.both
    @State private var tempo = 1.0
    @State private var shelves: [SongShelf] = []
    @State private var openShelves: Set<String> = ["songs"]
    @State private var search = ""
    @State private var round: FallingRound?
    @State private var result: RoundResult?
    @State private var isDropTarget = false
    /// A–B practice: the bars to repeat, from 0, and whether each good loop goes a little faster.
    @State private var loops = false
    @State private var loopFrom = 0
    @State private var loopTo = 3
    @AppStorage("falling.speedsUp") private var speedsUp = true

    private var difficulty: FallingDifficulty { FallingDifficulty(rawValue: difficultyName) ?? .easy }
    private var songs: [FallingSong] { shelves.flatMap(\.songs) }
    private var song: FallingSong? { songs.first { $0.id == songID } ?? songs.first }

    var body: some View {
        Group {
            if let round {
                FallingStage(round: round, showsNames: showsNames, showsFingers: showsFingers, showsStaff: showsStaff) { finished in
                    self.round = nil
                    if let finished { result = finished }
                }
                .id(round.id)
            } else {
                // The library on the left as its own panel, the setup filling the rest, both from the left edge.
                HStack(alignment: .top, spacing: 24) {
                    library
                        .frame(width: 320)
                        .background {
                            RoundedRectangle(cornerRadius: 24).fill(Color.black.opacity(0.16))
                                .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(0.07)) }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                    ScrollView {
                        setup
                            .frame(maxWidth: 980, alignment: .leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.trailing, 24).padding(.vertical, 4)
                    }
                    .scrollIndicators(.never)
                }
                .padding(.leading, 24).padding(.top, 16).padding(.bottom, 12)
                // Drop a MIDI or MusicXML file anywhere to play it.
                .dropDestination(for: URL.self) { urls, _ in
                    let opened = model.openSongFiles(urls)
                    guard let first = opened.first else { return false }
                    refreshShelves(select: first)
                    return true
                } isTargeted: { isDropTarget = $0 }
                .overlay { if isDropTarget { dropHint } }
            }
        }

        .onAppear {
            if shelves.isEmpty { shelves = Self.shelves(model) }
            resetLoop()
            if let shelf = shelves.first(where: { $0.songs.contains { $0.id == songID } }) { openShelves.insert(shelf.id) }
            if let snapshot = ProcessInfo.processInfo.environment["KEYRA_FALLING"], Snapshots.folder != nil { showSnapshot(snapshot) }
        }
    }

    // MARK: Library

    private var dropHint: some View {
        RoundedRectangle(cornerRadius: 26)
            .strokeBorder(model.screen.palette.start, style: StrokeStyle(lineWidth: 3, dash: [10, 8]))
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26))
            .overlay {
                Label(L("Thả file MIDI hoặc MusicXML để chơi"), systemImage: "arrow.down.doc.fill")
                    .font(.title2.bold())
            }
            .padding(12)
            .allowsHitTesting(false)
    }

    private var library: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField(L("Tìm bài"), text: $search).textFieldStyle(.plain)
                    if !search.isEmpty {
                        Button { search = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                Button {
                    if let first = model.chooseSongFiles().first { refreshShelves(select: first) }
                } label: {
                    Image(systemName: "folder.badge.plus").font(.system(size: 14, weight: .semibold))
                        .frame(width: 34, height: 30)
                        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .help(L("Mở file MIDI hoặc MusicXML"))
                .accessibilityLabel(L("Mở file MIDI hoặc MusicXML"))
            }
            .padding(.horizontal, 14).padding(.top, 14)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(shelves) { shelf in
                        let found = search.isEmpty ? shelf.songs : shelf.songs.filter { $0.title.localizedCaseInsensitiveContains(search) }
                        if !found.isEmpty {
                            shelfHeader(shelf, count: found.count)
                            if openShelves.contains(shelf.id) || !search.isEmpty {
                                ForEach(found) { item in songRow(item) }
                            }
                        }
                    }
                }
                .padding(.horizontal, 14).padding(.bottom, 14).padding(.top, 2)
            }
            .scrollIndicators(.never)
        }
    }

    private func shelfHeader(_ shelf: SongShelf, count: Int) -> some View {
        let isOpen = openShelves.contains(shelf.id)
        return Button {
            withAnimation(.snappy) { if isOpen { openShelves.remove(shelf.id) } else { openShelves.insert(shelf.id) } }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).rotationEffect(.degrees(isOpen ? 90 : 0))
                Text(shelf.title).font(.headline).lineLimit(1)
                Spacer()
                Text("\(count)").font(.caption.bold()).monospacedDigit().foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .padding(.top, 8)
        }
        .buttonStyle(.plain)
    }

    private func songRow(_ item: FallingSong) -> some View {
        let isSelected = item.id == song?.id
        let best = model.data.songBests[item.id]
        return Button {
            songID = item.id
            resetLoop()
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(.headline).lineLimit(1)
                    if !item.detail.isEmpty { Text(item.detail).font(.caption).lineLimit(1).opacity(0.75) }
                }
                Spacer(minLength: 4)
                SongStars(stars: best?.stars ?? 0, size: 11)
            }
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .padding(.horizontal, 12).padding(.vertical, 9)
            .background {
                if isSelected { RoundedRectangle(cornerRadius: 14).fill(model.screen.palette.gradient) } else { RoundedRectangle(cornerRadius: 14).fill(.background) }
            }
            .shadow(color: .black.opacity(isSelected ? 0.16 : 0.05), radius: 6, y: 2)
        }
        .buttonStyle(CardButtonStyle())
        .contextMenu {
            if item.id.hasPrefix(AppModel.songFilePrefix) {
                Button(L("Xoá khỏi danh sách"), systemImage: "trash") {
                    model.removeSongFile(item)
                    refreshShelves(select: nil)
                }
            }
        }
    }

    private func refreshShelves(select song: FallingSong?) {
        shelves = Self.shelves(model)
        if let song {
            songID = song.id
            resetLoop()
            openShelves.insert("files")
            search = ""
        }
    }

    // MARK: Setup

    @ViewBuilder private var setup: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let result { ResultCard(result: result, replay: { start() }, next: nextDifficulty(after: result)) }
            if let song {
                HeroCard(palette: model.screen.palette, artwork: model.screen.artwork) {
                    Text(song.title).font(.system(size: 34, weight: .bold, design: .rounded)).lineLimit(2)
                    if !song.detail.isEmpty { Text(song.detail).font(.title3) }
                    HStack(spacing: 14) {
                        Button(L("Chơi"), systemImage: "play.fill") { start() }
                            .buttonStyle(PillButtonStyle(palette: model.screen.palette, isInverted: true))
                            .keyboardShortcut(.return, modifiers: [])
                        Button(model.playingID == "falling-preview" ? L("Dừng") : L("Nghe thử"),
                               systemImage: model.playingID == "falling-preview" ? "stop.fill" : "headphones") { preview(song) }
                            .buttonStyle(PillButtonStyle(palette: model.screen.palette))
                        if let best = model.data.songBests[song.id] {
                            SongStars(stars: best.stars, size: 18)
                            Label(L("Kỷ lục \(best.score)"), systemImage: "crown.fill").font(.headline)
                        }
                    }
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                Text(L("Mức độ")).font(.title3.bold())
                HStack(spacing: 10) {
                    ForEach(FallingDifficulty.allCases) { level in difficultyTile(level) }
                }
                Text(difficulty.detail).foregroundStyle(.secondary)
            }
            // Who plays, how fast and what the notes show, in one panel that wraps when the window is narrow.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 28) { handOption; tempoOption; Spacer(minLength: 0); showOptions }
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 28) { handOption; tempoOption }
                    HStack(spacing: 24) { showOptions }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 18))
            if let song { loopSettings(song) }
        }
    }

    private var handOption: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("Bạn chơi")).font(.headline)
            Picker(L("Bạn chơi"), selection: $hand) { ForEach(Hand.allCases, id: \.self) { Text($0.title).tag($0) } }
                .pickerStyle(.segmented).labelsHidden().frame(width: 260)
            Text(L("App chơi phần còn lại cho bạn nghe.")).font(.caption).foregroundStyle(.secondary)
        }
    }

    private var tempoOption: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("Tốc độ \(percent(tempo))")).font(.headline)
            Slider(value: $tempo, in: 0.5...1.5, step: 0.05).frame(width: 200)
        }
    }

    @ViewBuilder private var showOptions: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(L("Hiện tên nốt trên nốt rơi"), isOn: $showsNames).fixedSize()
            Toggle(L("Hiện số ngón"), isOn: $showsFingers).fixedSize()
            Toggle(L("Hiện khuông nhạc phía trên"), isOn: $showsStaff).fixedSize()
                .disabled(song?.score == nil)
                .help(song?.score == nil ? L("Bài này không có bản nhạc viết sẵn.") : L("Đọc nốt trên khuông trong lúc nốt rơi xuống."))
        }
    }

    /// Repeating a few bars until they sit well, a little faster each time they go well.
    private func loopSettings(_ song: FallingSong) -> some View {
        let last = song.barCount - 1
        return VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: $loops.animation(.snappy)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Luyện một đoạn (A–B)")).font(.headline)
                    Text(L("Lặp lại vài ô nhịp khó cho đến khi bấm Dừng.")).font(.caption).foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            if loops {
                HStack(spacing: 22) {
                    Stepper(L("Từ ô nhịp \(loopFrom + 1)"), value: $loopFrom, in: 0...max(last, 0))
                        .onChange(of: loopFrom) { if loopTo < loopFrom { loopTo = loopFrom } }
                    Stepper(L("đến ô nhịp \(loopTo + 1)"), value: $loopTo, in: loopFrom...max(last, loopFrom))
                    Text(L("\(loopTo - loopFrom + 1) ô nhịp / \(song.barCount)")).foregroundStyle(.secondary).monospacedDigit()
                }
                Toggle(L("Nhanh dần: mỗi vòng đúng từ 90% thì tăng 5% tốc độ"), isOn: $speedsUp)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 18))
    }

    private func resetLoop() {
        loops = false
        loopFrom = 0
        loopTo = min(3, max((song?.barCount ?? 1) - 1, 0))
    }

    private func difficultyTile(_ level: FallingDifficulty) -> some View {
        let isSelected = level == difficulty
        let icons = ["hand.raised.fill", "tortoise.fill", "figure.walk", "hare.fill", "bolt.fill"]
        return Button { difficultyName = level.rawValue } label: {
            VStack(spacing: 6) {
                Image(systemName: icons[FallingDifficulty.allCases.firstIndex(of: level)!]).font(.system(size: 20, weight: .semibold))
                Text(level.title).font(.headline).lineLimit(1)
                Text(level.waits ? L("Không giới hạn") : percent(level.speed)).font(.caption).opacity(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 86)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background {
                if isSelected { RoundedRectangle(cornerRadius: 16).fill(model.screen.palette.gradient) } else { RoundedRectangle(cornerRadius: 16).fill(.background) }
            }
            .shadow(color: .black.opacity(isSelected ? 0.18 : 0.05), radius: 6, y: 2)
        }
        .buttonStyle(CardButtonStyle())
    }

    private func nextDifficulty(after result: RoundResult) -> (() -> Void)? {
        guard result.stars == 3, let index = FallingDifficulty.allCases.firstIndex(of: result.difficulty),
              index + 1 < FallingDifficulty.allCases.count, result.difficulty != .wait else { return nil }
        return {
            difficultyName = FallingDifficulty.allCases[index + 1].rawValue
            start()
        }
    }

    // MARK: Actions

    private func start() {
        guard let whole = song else { return }
        let loop = loops ? LoopPlan(bars: loopFrom...max(loopTo, loopFrom), speedsUp: speedsUp) : nil
        let song = loop.map { whole.section($0.bars) } ?? whole
        let game = FallingNotesGame(song: song, hand: hand, difficulty: difficulty, tempo: tempo)
        guard !game.items.isEmpty else {
            model.errorMessage = L("Bài này không có nốt nào cho \(hand.title.lowercased()).")
            return
        }
        model.stopPlayback()
        model.focus(on: song.notes.map(\.note))
        result = nil
        round = FallingRound(song: song, game: game, difficulty: difficulty, hand: hand, tempo: tempo, loop: loop)
    }

    private func preview(_ song: FallingSong) {
        if model.playingID == "falling-preview" { model.stopPlayback(); return }
        let game = FallingNotesGame(song: song, hand: .both, difficulty: .hard, tempo: tempo, leadIn: 0)
        let notes = game.items.map { RecordedNote(note: $0.note, velocity: 80, start: $0.time, duration: max($0.duration * 0.95, 0.08)) }
        model.focus(on: song.notes.map(\.note))
        model.play(notes + game.accompaniment, id: "falling-preview")
    }

    /// `KEYRA_FALLING=play`, `wait`, `loop`, `setup` or `result` shows a round in snapshots.
    private func showSnapshot(_ kind: String) {
        songID = "course-21a"
        if kind == "result" {
            result = RoundResult(songID: songID, title: song?.title ?? "", score: 18_640, stars: 3, accuracy: 0.97, perfect: 52, good: 9,
                                 missed: 2, wrong: 0, bestCombo: 48, difficulty: .normal, isNewBest: true)
            return
        }
        difficultyName = kind == "wait" ? FallingDifficulty.wait.rawValue : FallingDifficulty.normal.rawValue
        if kind == "setup" || kind == "loop" {
            loops = true
            loopFrom = 1
            loopTo = 2
            if kind == "setup" { return }
        }
        start()
    }

    static func shelves(_ model: AppModel) -> [SongShelf] {
        var shelves: [SongShelf] = []
        if !model.songFiles.isEmpty {
            shelves.append(SongShelf(id: "files", title: L("Mở từ file"), songs: model.songFiles))
        }
        shelves += [
            SongShelf(id: "songs", title: L("Bài hát"), songs: Library.songs.map { FallingSong(piece: $0, bpm: 96) }),
            SongShelf(id: "course", title: L("Khoá học piano"), songs: Course.lessons.flatMap { lesson in
                lesson.pieces.map { FallingSong(score: $0, title: tr($0.title), detail: L("Bài \(lesson.number): \(lesson.title)")) }
            }),
        ]
        if !model.courseImports.isEmpty {
            shelves.append(SongShelf(id: "imports", title: L("Bài bạn nhập"), songs: model.courseImports.map { FallingSong(score: $0, title: $0.title) }))
        }
        if !model.takePieces.isEmpty {
            shelves.append(SongShelf(id: "takes", title: L("Bản thu của bạn"), songs: model.takePieces.map { FallingSong(piece: $0, bpm: 120) }))
        }
        shelves += Library.exerciseLevels.map { level in
            SongShelf(id: level.id, title: level.title, songs: level.pieces.map { FallingSong(piece: $0, bpm: 80) })
        }
        shelves.append(SongShelf(id: "random", title: L("Ngẫu nhiên"), songs: [
            FallingSong(piece: FallingNotesGame.randomMelody(count: 32), bpm: 90),
        ]))
        return shelves
    }
}

/// One round being played.
struct FallingRound: Identifiable {
    let id = UUID()
    let song: FallingSong
    let game: FallingNotesGame
    let difficulty: FallingDifficulty
    let hand: Hand
    let tempo: Double
    let loop: LoopPlan?
}

/// Bars to play over and over.
struct LoopPlan {
    let bars: ClosedRange<Int>
    let speedsUp: Bool
}

/// How a finished round went.
struct RoundResult {
    let songID: String
    let title: String
    let score: Int
    let stars: Int
    let accuracy: Double
    let perfect: Int
    let good: Int
    let missed: Int
    let wrong: Int
    let bestCombo: Int
    let difficulty: FallingDifficulty
    let isNewBest: Bool
}

struct SongStars: View {
    let stars: Int
    var size = 14.0

    var body: some View {
        HStack(spacing: size * 0.15) {
            ForEach(0..<3) { index in
                Image(systemName: index < stars ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(index < stars ? Draw.sun : Color.secondary.opacity(0.5))
            }
        }
    }
}

private struct ResultCard: View {
    @Environment(AppModel.self) private var model
    let result: RoundResult
    let replay: () -> Void
    let next: (() -> Void)?

    var body: some View {
        HStack(spacing: 26) {
            VStack(spacing: 8) {
                SongStars(stars: result.stars, size: 38)
                Text("\(result.score)").font(.system(size: 44, weight: .heavy, design: .rounded)).monospacedDigit()
                if result.isNewBest {
                    Label(L("Kỷ lục mới!"), systemImage: "crown.fill").font(.headline).foregroundStyle(Draw.sun)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(result.title).font(.title2.bold()).lineLimit(1)
                Text(L("Mức \(result.difficulty.title) · đúng \(percent(result.accuracy))")).foregroundStyle(.secondary)
                HStack(spacing: 16) {
                    if result.difficulty.waits {
                        tally(L("Đúng"), result.perfect, Draw.mint)
                        tally(L("Bấm nhầm"), result.wrong, Draw.coral)
                    } else {
                        tally(L("Chuẩn"), result.perfect, Draw.sun)
                        tally(L("Tốt"), result.good, Draw.mint)
                        tally(L("Lỡ"), result.missed, Draw.coral)
                    }
                    tally(L("Chuỗi dài nhất"), result.bestCombo, Draw.sky)
                }
                HStack(spacing: 12) {
                    Button(L("Chơi lại"), systemImage: "arrow.counterclockwise", action: replay)
                        .buttonStyle(PillButtonStyle(palette: model.screen.palette))
                    if let next {
                        Button(L("Thử mức khó hơn"), systemImage: "arrow.up.right", action: next)
                            .buttonStyle(PillButtonStyle(palette: model.screen.palette))
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .card()
        .overlay { if result.stars >= 2 { Confetti().allowsHitTesting(false) } }
    }

    private func tally(_ title: String, _ value: Int, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(value)").font(.title2.bold()).monospacedDigit().foregroundStyle(color)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
    }
}

// MARK: - The stage

/// Plays a round: the falling notes, the score, and what the app plays alongside.
private struct FallingStage: View {
    @Environment(AppModel.self) private var model
    @State private var game: FallingNotesGame
    let song: FallingSong
    let difficulty: FallingDifficulty
    let hand: Hand
    let showsNames: Bool
    let showsFingers: Bool
    let showsStaff: Bool
    let done: (RoundResult?) -> Void

    /// The round's clock runs from `anchorClock` at `anchorNow`; it stands still while paused or waiting.
    @State private var anchorClock = 0.0
    @State private var anchorNow = AppModel.now
    @State private var isPaused = false
    /// Snapshots stop the clock without the pause card.
    @State private var isFrozen = false
    @State private var lastClock = -1.0
    @State private var nextBacking = 0
    @State private var effects: [HitEffect] = []
    @State private var shownMisses: Set<Int> = []
    /// A–B practice: which time round this is, the speed now, and how the last loop went.
    @State private var tempo: Double
    @State private var loopNumber = 1
    @State private var loopNews: String?
    let loop: LoopPlan?
    private let startTempo: Double

    init(round: FallingRound, showsNames: Bool, showsFingers: Bool, showsStaff: Bool, done: @escaping (RoundResult?) -> Void) {
        self.showsStaff = showsStaff
        _game = State(initialValue: round.game)
        song = round.song
        difficulty = round.difficulty
        hand = round.hand
        loop = round.loop
        startTempo = round.tempo
        _tempo = State(initialValue: round.tempo)
        self.showsNames = showsNames
        self.showsFingers = showsFingers
        self.done = done
    }

    private var latency: Double { model.latencyMs / 1000 }

    private func clock(at now: Double) -> Double { isPaused || isFrozen ? anchorClock : anchorClock + (now - anchorNow) }

    var body: some View {
        VStack(spacing: 0) {
            hud.padding(.horizontal, 24).padding(.vertical, 10)
            if showsStaff, let score = song.score { staff(score) }
            TimelineView(.animation(paused: isPaused)) { timeline in
                let now = AppModel.now
                let time = clock(at: now)
                Canvas { context, size in draw(at: time, now: now, in: &context, size: size) }
                    .preference(key: TargetsKey.self, value: targets(at: time))
                    .onChange(of: timeline.date) { tick() }
            }
            // Same inset as the keys below, so notes land on them.
            .padding(.horizontal, 12)
            .stage(model.screen.palette)
            .overlay { if isPaused { pauseCard } }
            .overlay(alignment: .top) {
                if let loopNews {
                    Text(loopNews).font(.title3.bold()).foregroundStyle(.white)
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(model.screen.palette.gradient, in: Capsule())
                        .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
                        .padding(.top, 40)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
        .onAppear {
            withAnimation(.snappy) { model.isRoundPlaying = true }
            if let snapshot = ProcessInfo.processInfo.environment["KEYRA_FALLING"], Snapshots.folder != nil { freezeForSnapshot(snapshot) }
        }
        .onDisappear {
            model.stopPlayback()
            withAnimation(.snappy) { model.isRoundPlaying = false }
        }
        .onPianoKey { played in
            guard !isPaused else { return }
            let time = clock(at: played.time) - latency
            let result = game.hit(played.note, at: time)
            model.mark(played.note, correct: result != nil)
            if let result, let item = game.items.filter({ $0.note == played.note && $0.result == result }).min(by: {
                abs($0.time - time) < abs($1.time - time)
            }) {
                effects.append(HitEffect(note: played.note, start: AppModel.now, result: result, isRight: item.isRight, offset: item.offset ?? 0))
            }
            effects.removeAll { AppModel.now - $0.start > 0.8 }
        }
    }

    // MARK: Heads-up display

    private var hud: some View {
        let time = clock(at: AppModel.now)
        let progress = min(max((time - game.leadIn) / max(game.end - game.leadIn, 0.1), 0), 1)
        return HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(song.title).font(.headline).lineLimit(1)
                HStack(spacing: 8) {
                    Text(difficulty.title).font(.caption.bold())
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(model.screen.palette.gradient, in: Capsule()).foregroundStyle(.white)
                    if let loop {
                        Label(L("Vòng \(loopNumber) · ô \(loop.bars.lowerBound + 1)–\(loop.bars.upperBound + 1) · \(percent(tempo))"),
                              systemImage: "repeat")
                            .font(.caption.bold()).lineLimit(1).fixedSize()
                    }
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.12))
                            Capsule().fill(model.screen.palette.gradient).frame(width: geometry.size.width * progress)
                        }
                    }
                    .frame(height: 6)
                }
            }
            .frame(maxWidth: 360)
            Spacer()
            hudValue(L("Điểm"), "\(game.score)")
            hudValue(L("Chuỗi"), "\(game.combo)", badge: game.multiplier > 1 ? "×\(game.multiplier)" : nil)
            hudValue(L("Chính xác"), game.items.contains { $0.result != nil } ? percent(game.accuracy) : "–")
            Button(isPaused ? L("Tiếp tục") : L("Tạm dừng"), systemImage: isPaused ? "play.fill" : "pause.fill") { togglePause() }
                .keyboardShortcut(.space, modifiers: [])
            Button(L("Dừng"), systemImage: "stop.fill") { quit() }
                .keyboardShortcut(.escape, modifiers: [])
        }
    }

    /// The written music moving along with the round, so the notes can be read as well as caught.
    private func staff(_ score: Score) -> some View {
        TimelineView(.animation(paused: isPaused || isFrozen)) { _ in
            let beat = (clock(at: AppModel.now) - game.leadIn) / game.beat + song.scoreOffset
            ScoreView(score: score, cursor: beat, focus: max(beat, song.scoreOffset), palette: model.screen.palette, lineGap: 6)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 12).padding(.bottom, 8)
    }

    private func hudValue(_ title: String, _ value: String, badge: String? = nil) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Text(value).font(.system(size: 24, weight: .heavy, design: .rounded)).monospacedDigit()
                if let badge {
                    Text(badge).font(.caption.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Draw.sun, in: Capsule()).foregroundStyle(Draw.ink)
                }
            }
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(minWidth: 70)
    }

    private var pauseCard: some View {
        VStack(spacing: 14) {
            Text(L("Tạm dừng")).font(.system(size: 30, weight: .bold, design: .rounded))
            HStack(spacing: 12) {
                Button(L("Tiếp tục"), systemImage: "play.fill") { togglePause() }
                    .buttonStyle(PillButtonStyle(palette: model.screen.palette, isInverted: true))
                Button(L("Chơi lại"), systemImage: "arrow.counterclockwise") { restart() }
                    .buttonStyle(PillButtonStyle(palette: model.screen.palette))
                Button(L("Chọn bài khác"), systemImage: "music.note.list") { quit() }
                    .buttonStyle(PillButtonStyle(palette: model.screen.palette))
            }
        }
        .padding(30)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26))
    }

    // MARK: Running

    private func tick() {
        guard !isPaused, !isFrozen else { return }
        let now = AppModel.now
        var time = clock(at: now)
        // Waiting rounds hold the clock on a note until it is played.
        if let wait = game.waitingTime(at: time) {
            anchorClock = wait
            anchorNow = now
            time = wait
        }
        let backing = game.accompaniment
        while nextBacking < backing.count, backing[nextBacking].start <= time {
            if backing[nextBacking].start > lastClock - 0.05 { model.strike(backing[nextBacking]) }
            nextBacking += 1
        }
        lastClock = time
        var next = game
        if next.expire(at: time - latency) > 0 {
            for item in next.items where item.result == .missed && !shownMisses.contains(item.id) {
                shownMisses.insert(item.id)
                effects.append(HitEffect(note: item.note, start: now, result: .missed, isRight: item.isRight, offset: 0))
            }
        }
        if next != game { game = next }
        if game.isFinished, time > game.end + 0.6 { finish() }
    }

    private func togglePause() {
        let now = AppModel.now
        if isPaused {
            anchorNow = now
            isPaused = false
        } else {
            anchorClock = clock(at: now)
            anchorNow = now
            isPaused = true
            model.stopPlayback()
        }
    }

    private func restart() {
        game = FallingNotesGame(song: song, hand: hand, difficulty: difficulty, tempo: tempo)
        anchorClock = 0
        anchorNow = AppModel.now
        lastClock = -1
        nextBacking = 0
        effects = []
        shownMisses = []
        isPaused = false
        model.stopPlayback()
    }

    private func quit() {
        model.stopPlayback()
        done(nil)
    }

    private func finish() {
        if loop != nil { nextLoop(); return }
        model.stopPlayback()
        let stars = game.stars
        let best = SongBest(score: game.score, stars: stars, accuracy: Int((game.accuracy * 100).rounded()))
        let oldScore = model.data.songBests[song.id]?.score ?? 0
        model.saveSong(song.id, result: best)
        model.submit(score: game.score)
        model.celebrate(stars: stars)
        done(RoundResult(songID: song.id, title: song.title, score: game.score, stars: stars, accuracy: game.accuracy,
                         perfect: game.count(.perfect), good: game.count(.good), missed: game.count(.missed), wrong: game.wrongPresses,
                         bestCombo: game.bestCombo, difficulty: difficulty, isNewBest: game.score > oldScore))
    }

    /// Starts the passage again, a little faster when the last time went well.
    private func nextLoop() {
        let accuracy = game.accuracy
        let ceiling = max(startTempo, 1)
        var news = L("Vòng \(loopNumber): đúng \(percent(accuracy))")
        if loop?.speedsUp == true, accuracy >= 0.9 {
            if tempo < ceiling - 0.001 {
                tempo = min(tempo + 0.05, ceiling)
                news += " · " + L("nhanh lên \(percent(tempo))")
            } else {
                news += " · " + L("đã đủ tốc độ!")
            }
        } else if accuracy < 0.9 {
            news += " · " + L("giữ tốc độ, thử lại")
        }
        if accuracy >= 0.9 { model.celebrate(stars: game.stars) }
        loopNumber += 1
        restart()
        withAnimation(.snappy) { loopNews = news }
        let shown = news
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            if loopNews == shown { withAnimation(.snappy) { loopNews = nil } }
        }
    }

    /// Snapshots show a still frame a few seconds in, with the first notes already played.
    private func freezeForSnapshot(_ kind: String) {
        let time = game.leadIn + (kind == "wait" ? 4 : 5.2)
        for item in game.items where item.time < time - 0.3 { game.hit(item.note, at: item.time + 0.02) }
        anchorClock = kind == "wait" ? game.waitingTime(at: time) ?? time : time
        isPaused = false
        anchorNow = AppModel.now
        lastClock = time
        nextBacking = game.accompaniment.firstIndex { $0.start > time } ?? game.accompaniment.count
        effects = game.items.filter { $0.result != nil && $0.time > time - 0.5 }.map {
            HitEffect(note: $0.note, start: AppModel.now - 0.15, result: $0.result!, isRight: $0.isRight, offset: $0.offset ?? 0)
        }
        isFrozen = true
    }

    /// Keys about to be played are outlined on the keyboard, with their finger.
    private func targets(at time: Double) -> [Int: String] {
        var result: [Int: String] = [:]
        for item in game.items where item.result == nil && item.time - time < 0.35 && time - item.time < 0.2 {
            result[item.note] = item.finger.map { "\($0)" } ?? ""
        }
        return result
    }

    // MARK: Drawing

    private func draw(at time: Double, now: Double, in context: inout GraphicsContext, size: CGSize) {
        let layout = PianoLayout(range: model.keyRange)
        guard layout.whiteCount > 0 else { return }
        let unit = size.width / Double(layout.whiteCount)
        let line = size.height - 8
        let speed = line / difficulty.fallTime
        let keys = Dictionary(uniqueKeysWithValues: layout.keys.map { ($0.note, $0) })

        // Lanes: a darker strip over every black key, a line at every C with its name.
        for key in layout.keys {
            if key.isBlack {
                context.fill(Path(CGRect(x: key.x * unit, y: 0, width: key.width * unit, height: line)), with: .color(.black.opacity(0.16)))
            } else if Note.pitchClass(key.note) == 0 {
                context.fill(Path(CGRect(x: key.x * unit, y: 0, width: 1, height: line)), with: .color(.white.opacity(0.16)))
                context.draw(Text(Note.name(key.note, naming: .letters) + "\(key.note / 12 - 1)").font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.4)), at: CGPoint(x: key.x * unit + 4, y: 10), anchor: .leading)
            }
        }

        // Bar lines, so the rhythm can be read ahead.
        let bar = game.beat * Double(game.beatsPerBar)
        if bar > 0 {
            // An upbeat makes the first bar short.
            let hasPickup = game.pickup > 0
            func barTime(_ index: Int) -> Double {
                index == 0 ? game.leadIn : game.leadIn + (game.pickup + Double(index - (hasPickup ? 1 : 0)) * Double(game.beatsPerBar)) * game.beat
            }
            var number = max(Int(((time - game.leadIn - game.pickup * game.beat) / bar).rounded(.down)), 0)
            while true {
                let at = barTime(number)
                let y = line - (at - time) * speed
                if y < 0 { break }
                if y <= line {
                    context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(.white.opacity(0.09)))
                    context.draw(Text("\(game.firstBar + number + 1)").font(.system(size: 10, weight: .bold)).foregroundStyle(Color.white.opacity(0.3)),
                                 at: CGPoint(x: 4, y: y - 7), anchor: .leading)
                }
                number += 1
                if number > 10_000 { break }
            }
        }

        // Light beams above the keys being held.
        for note in model.userHeld {
            guard let key = keys[note] else { continue }
            let rect = CGRect(x: key.x * unit, y: line - 140, width: key.width * unit, height: 140)
            context.fill(Path(rect), with: .linearGradient(Gradient(colors: [.white.opacity(0), .white.opacity(0.16)]),
                                                         startPoint: CGPoint(x: 0, y: rect.minY), endPoint: CGPoint(x: 0, y: rect.maxY)))
        }

        // The notes.
        let pulse = 0.5 + 0.5 * sin(now * 8)
        for item in game.items {
            guard let key = keys[item.note] else { continue }
            let bottom = line - (item.time - time) * speed
            let height = max(item.duration * speed - 3, 30)
            let top = bottom - height
            if top > line + 60 || bottom < -4 { continue }
            let isHit = item.result == .perfect || item.result == .good
            let isMissed = item.result == .missed
            let inset = key.isBlack ? 1.0 : 2.5
            var rect = CGRect(x: key.x * unit + inset, y: top, width: key.width * unit - inset * 2, height: height)
            // Played notes melt into the line while they sound.
            if isHit {
                rect.size.height = min(rect.maxY, line) - rect.minY
                if rect.height <= 1 { continue }
            }
            var layer = context
            if isMissed { layer.opacity = max(0, 1 - (bottom - line) / 60) * 0.7 }
            let colors = Self.colors(isRight: item.isRight, isBlack: key.isBlack)
            let shape = Path(roundedRect: rect, cornerRadius: min(rect.width * 0.32, 9))
            if item.result == nil, abs(item.time - time) < 0.3 || (game.waits && item.time <= time) {
                var glow = layer
                glow.addFilter(.blur(radius: 10))
                glow.fill(shape, with: .color(colors.0.opacity(0.8)))
            }
            let fill: GraphicsContext.Shading = isMissed ? .color(Color(hex: 0x6B6F80))
                : isHit ? .linearGradient(Gradient(colors: [colors.0.opacity(0.7), .white]), startPoint: CGPoint(x: 0, y: rect.minY), endPoint: CGPoint(x: 0, y: rect.maxY))
                : .linearGradient(Gradient(colors: [colors.1, colors.0]), startPoint: CGPoint(x: 0, y: rect.minY), endPoint: CGPoint(x: 0, y: rect.maxY))
            layer.fill(shape, with: fill)
            layer.fill(Path(roundedRect: CGRect(x: rect.minX + 3, y: rect.minY + 3, width: max(rect.width * 0.22, 2), height: max(rect.height - 6, 0)),
                            cornerRadius: 2), with: .color(.white.opacity(isMissed ? 0.1 : 0.28)))
            layer.stroke(shape, with: .color(isMissed ? Draw.coral.opacity(0.8) : .white.opacity(0.55)), lineWidth: isMissed ? 2 : 1.2)
            if game.waits, item.result == nil, item.time <= time {
                layer.stroke(shape.strokedPath(StrokeStyle(lineWidth: 2 + 2 * pulse)), with: .color(.white.opacity(0.6 + 0.4 * pulse)))
            }
            guard !isHit else { continue }
            // The name sits at the leading edge, where the note meets the line.
            let size = min(max(rect.width * 0.5, 10), 18)
            var labelY = rect.maxY - size * 0.9
            if showsNames {
                let name = Text(model.name(item.note)).font(.system(size: size, weight: .heavy, design: .rounded))
                layer.draw(name.foregroundStyle(Color.black.opacity(0.35)), at: CGPoint(x: rect.midX + 0.8, y: labelY + 1.2))
                layer.draw(name.foregroundStyle(Color.white), at: CGPoint(x: rect.midX, y: labelY))
                labelY -= size * 1.35
            }
            if showsFingers, let finger = item.finger, rect.height > size * (showsNames ? 2.8 : 1.6) {
                let radius = size * 0.58
                layer.fill(Draw.circle(rect.midX, labelY, radius), with: .color(.white.opacity(0.92)))
                layer.draw(Text("\(finger)").font(.system(size: size * 0.78, weight: .heavy, design: .rounded)).foregroundStyle(colors.0),
                           at: CGPoint(x: rect.midX, y: labelY))
            }
        }

        // The line the notes land on.
        var glowLine = context
        glowLine.addFilter(.blur(radius: 8))
        glowLine.fill(Path(CGRect(x: 0, y: line - 5, width: size.width, height: 10)), with: .color(Draw.sun.opacity(0.7)))
        context.fill(Path(roundedRect: CGRect(x: 0, y: line - 1.5, width: size.width, height: 3), cornerRadius: 1.5),
                     with: .linearGradient(Gradient(colors: [Draw.sun, .white, Draw.sun]), startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)))

        // Bursts and words where notes were played or missed.
        for effect in effects {
            let age = now - effect.start
            guard age >= 0, age < 0.7, let key = keys[effect.note] else { continue }
            let x = (key.x + key.width / 2) * unit
            let fade = 1 - age / 0.7
            let color: Color = effect.result == .perfect ? Draw.sun : effect.result == .good ? Draw.mint : Draw.coral
            if effect.result != .missed {
                let radius = 10 + age * 70
                context.stroke(Draw.circle(x, line, radius), with: .color(color.opacity(fade * 0.8)), lineWidth: 3 * fade + 0.5)
                for spark in 0..<10 {
                    let angle = Double(spark) / 10 * .pi * 2 + Double(effect.note)
                    let distance = age * 120
                    let point = CGPoint(x: x + cos(angle) * distance, y: line - abs(sin(angle)) * distance * 0.9 + age * age * 160)
                    context.fill(Draw.circle(point.x, point.y, 2.6 * fade + 0.4), with: .color((spark.isMultiple(of: 2) ? Color.white : color).opacity(fade)))
                }
            }
            let word = effect.result == .perfect ? L("Chuẩn!") : effect.result == .missed ? L("Lỡ")
                : effect.offset < 0 ? L("Hơi sớm") : L("Hơi trễ")
            context.draw(Text(word).font(.system(size: 17, weight: .heavy, design: .rounded)).foregroundStyle(color.opacity(fade)),
                         at: CGPoint(x: x, y: line - 34 - age * 50))
        }

        // Count-in before the first note.
        if time < game.leadIn, time >= 0 {
            let left = game.leadIn - time
            let number = Int(left.rounded(.up))
            let grow = 1 + (left - left.rounded(.down)) * 0.4
            context.draw(Text("\(number)").font(.system(size: 90 * grow, weight: .heavy, design: .rounded)).foregroundStyle(Color.white.opacity(0.85)),
                         at: CGPoint(x: size.width / 2, y: size.height * 0.4))
        } else if game.waits, game.waitingTime(at: time) != nil {
            context.draw(Text(L("Nhấn các phím đang sáng")).font(.title3.bold()).foregroundStyle(Color.white.opacity(0.55 + 0.35 * pulse)),
                         at: CGPoint(x: size.width / 2, y: 34))
        }
    }

    /// Main and lighter colour for a note: blue for the right hand, orange for the left, deeper on black keys.
    static func colors(isRight: Bool, isBlack: Bool) -> (Color, Color) {
        switch (isRight, isBlack) {
        case (true, false): (Color(hex: 0x3B82F6), Color(hex: 0x7DD3FC))
        case (true, true): (Color(hex: 0x4F46E5), Color(hex: 0x818CF8))
        case (false, false): (Color(hex: 0xF97316), Color(hex: 0xFDBA74))
        case (false, true): (Color(hex: 0xDC2626), Color(hex: 0xFB923C))
        }
    }
}

private struct HitEffect {
    let note: Int
    let start: Double
    let result: FallingNotesGame.Result
    let isRight: Bool
    /// Seconds early (negative) or late (positive).
    let offset: Double
}
