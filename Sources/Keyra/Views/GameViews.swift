import KeyraCore
import SwiftUI

/// Shared start and result screen.
struct GameCover: View {
    @Environment(AppModel.self) private var model
    let title: String
    let detail: String
    /// Set once a round has ended.
    var score: Int?
    let start: () -> Void

    var body: some View {
        HeroCard(palette: model.screen.palette, artwork: score == nil ? model.screen.artwork : .trophy) {
            Text(score.map { "\($0) điểm" } ?? title).font(.system(size: 40, weight: .bold, design: .rounded))
            Text(detail).font(.title3)
            HStack(spacing: 16) {
                Button(score == nil ? "Bắt đầu" : "Chơi lại", action: start)
                    .buttonStyle(PillButtonStyle(palette: model.screen.palette, isInverted: true))
                Label("Kỷ lục \(model.best)", systemImage: "crown.fill").font(.headline)
            }
        }
        .overlay { if score != nil { Confetti() } }
        .frame(maxWidth: 860)
        .padding(20)
    }
}

struct FallingNotesView: View {
    @Environment(AppModel.self) private var model
    @State private var game: FallingNotesGame?
    @State private var started = 0.0
    @State private var isPlaying = false
    @State private var pieceID = "random"
    @State private var part = Part.both
    @State private var adapts = true
    @State private var bpm = 70.0
    /// Seconds a note takes to fall from the top to the line.
    private let fallTime = 3.0

    private enum Part: String, CaseIterable {
        case both = "Cả hai tay", right = "Tay phải", left = "Tay trái"

        func includes(_ note: Int) -> Bool {
            switch self {
            case .both: true
            case .right: note >= 60
            case .left: note < 60
            }
        }
    }

    private var pieces: [Piece] {
        Library.songs + Library.exercises + model.data.takes.map { Piece(id: $0.id.uuidString, title: $0.name, recorded: $0.notes) }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let game, isPlaying {
                HStack(spacing: 30) {
                    Stat(title: "Điểm", value: "\(game.score)")
                    Stat(title: "Liên tiếp", value: "\(game.combo)")
                    Button("Dừng") { stop() }
                }
                .padding(.vertical, 8)
                TimelineView(.animation) { timeline in
                    let time = timeline.date.timeIntervalSinceNow + AppModel.now - started
                    Canvas { context, size in draw(game, at: time, in: &context, size: size) }
                        .onChange(of: timeline.date) { tick() }
                }
                // Same inset as the keys below, so notes land on them.
                .padding(.horizontal, 12)
                .stage(model.screen.palette)
            } else {
                GameCover(title: "Nốt rơi", detail: summary, score: game?.score, start: start)
                HStack(spacing: 16) {
                    Picker("Bài", selection: $pieceID) {
                        Text("Ngẫu nhiên").tag("random")
                        ForEach(pieces) { Text($0.title).tag($0.id) }
                    }
                    .frame(width: 260)
                    Picker("Bạn chơi", selection: $part) { ForEach(Part.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                        .frame(width: 200)
                    Stepper("\(Int(bpm)) BPM", value: $bpm, in: 30...200, step: 5)
                    Toggle("Tự chỉnh tốc độ", isOn: $adapts)
                }
                Text("Chọn một tay thì app chơi tay còn lại (chia ở Đô giữa).").foregroundStyle(.secondary).padding(.top, 8)
            }
        }
        .onPianoKey { played in
            guard isPlaying, let result = game?.hit(played.note, at: played.time - started - model.latencyMs / 1000) else {
                if isPlaying { model.mark(played.note, correct: false) }
                return
            }
            model.mark(played.note, correct: result != .missed)
        }
    }

    private var summary: String {
        guard let game else { return "Nhấn đúng phím khi nốt chạm vạch ngay trên đàn." }
        return "Chuẩn \(game.count(.perfect)), được \(game.count(.good)), lỡ \(game.count(.missed)). Chuỗi dài nhất \(game.bestCombo)."
    }

    private func start() {
        let piece = pieces.first { $0.id == pieceID } ?? FallingNotesGame.randomMelody(count: 32)
        let leadIn = 3.0
        let next = FallingNotesGame(piece: piece, bpm: bpm, leadIn: leadIn, includes: part.includes)
        guard !next.items.isEmpty else {
            model.errorMessage = "Bài này không có nốt nào cho \(part.rawValue.lowercased())."
            return
        }
        model.focus(on: piece.steps.flatMap(\.notes))
        let other = piece.recorded(bpm: bpm).filter { !part.includes($0.note) }.map { note -> RecordedNote in
            var note = note
            note.start += leadIn
            return note
        }
        model.play(other, id: "accompaniment")
        started = AppModel.now
        game = next
        isPlaying = true
    }

    private func stop() {
        isPlaying = false
        game = nil
        model.stopPlayback()
    }

    private func tick() {
        guard isPlaying, var next = game else { return }
        next.expire(at: AppModel.now - started - model.latencyMs / 1000)
        if next != game { game = next }
        guard next.isFinished else { return }
        isPlaying = false
        model.submit(score: next.score)
        if adapts {
            if next.accuracy >= 0.9 { bpm = min(bpm + 5, 200) } else if next.accuracy < 0.6 { bpm = max(bpm - 5, 30) }
        }
    }

    private func draw(_ game: FallingNotesGame, at time: Double, in context: inout GraphicsContext, size: CGSize) {
        let layout = PianoLayout(range: model.keyRange)
        let unit = size.width / Double(layout.whiteCount)
        let line = size.height - 14
        let keys = Dictionary(uniqueKeysWithValues: layout.keys.map { ($0.note, $0) })
        for key in layout.keys where !key.isBlack && Note.pitchClass(key.note) == 0 {
            context.fill(Path(CGRect(x: key.x * unit, y: 0, width: 1, height: size.height)), with: .color(.white.opacity(0.12)))
        }
        for (height, opacity) in [(16.0, 0.12), (8, 0.25), (3, 1)] {
            context.fill(Draw.box(0, line - height / 2, size.width, height, height / 2), with: .color(Draw.sun.opacity(opacity)))
        }
        for item in game.items where item.result == nil || item.result == .missed {
            guard let key = keys[item.note], item.time - time < fallTime, time - item.time < 0.5 else { continue }
            let y = line * (1 - (item.time - time) / fallTime)
            let rect = CGRect(x: key.x * unit + 2, y: y - 16, width: key.width * unit - 4, height: 32)
            let isMissed = item.result == .missed
            let color = isMissed ? Color(hex: 0xE5484D).opacity(0.5) : item.note < 60 ? Draw.sun : Draw.mint
            if !isMissed {
                context.fill(Draw.box(rect.minX, rect.minY - 46, rect.width, 62, 12), with: Draw.shade(color.opacity(0), color.opacity(0.35), from: rect.minY - 46, to: rect.midY))
            }
            context.fill(Path(roundedRect: rect, cornerRadius: 12), with: .color(color))
            if unit > 20 {
                context.draw(Text(model.name(item.note)).font(.headline).foregroundStyle(isMissed ? Color.white : Draw.ink), at: CGPoint(x: rect.midX, y: rect.midY))
            }
        }
    }
}

struct ShooterView: View {
    @Environment(AppModel.self) private var model
    @State private var game: ShooterGame?
    @State private var started = 0.0

    var body: some View {
        VStack(spacing: 0) {
            if let game, !game.isOver {
                HStack(spacing: 30) {
                    Stat(title: "Điểm", value: "\(game.score)")
                    Stat(title: "Cấp", value: "\(game.level)")
                    Stat(title: "Mạng", value: String(repeating: "♥", count: game.lives))
                }
                .padding(.vertical, 8)
                TimelineView(.animation) { timeline in
                    let time = timeline.date.timeIntervalSinceNow + AppModel.now - started
                    Canvas { context, size in
                        for star in 0..<40 {
                            let x = Double((star * 73) % 101) / 101, y = Double((star * 47) % 97) / 97
                            let glow = 0.35 + 0.35 * sin(time * 1.5 + Double(star))
                            context.fill(Draw.circle(x * size.width, y * size.height, star % 4 == 0 ? 2.4 : 1.4), with: .color(.white.opacity(glow)))
                        }
                        let colors = [Draw.mint, Draw.sun, Draw.sky, Draw.grape]
                        for enemy in game.enemies {
                            // Spread enemies over fixed lanes so they rarely overlap.
                            let lane = Double((enemy.id * 3) % 7) + 0.5
                            let progress = enemy.progress(at: time)
                            let x = size.width * lane / 7 + sin(time * 2 + Double(enemy.id)) * 10
                            let y = size.height * progress
                            // The last stretch turns red as a warning.
                            Draw.monster(in: context, x: x, y: y, radius: 34, color: progress > 0.7 ? Draw.coral : colors[enemy.id % colors.count])
                            context.draw(Text(model.name(enemy.note)).font(.title2.bold()).foregroundStyle(Draw.ink), at: CGPoint(x: x, y: y + 11))
                        }
                    }
                    .onChange(of: timeline.date) { tick() }
                }
                .stage(model.screen.palette)
            } else {
                GameCover(title: "Bắn nốt", detail: "Nhấn phím trùng tên để bắn trước khi chúng chạm đàn. Quãng tám nào cũng được.",
                          score: game?.score) {
                    game = ShooterGame()
                    started = AppModel.now
                }
            }
        }
        .onPianoKey { played in
            guard let current = game, !current.isOver else { return }
            model.mark(played.note, correct: game?.shoot(played.note) ?? false)
        }
    }

    private func tick() {
        guard var next = game, !next.isOver else { return }
        next.update(at: AppModel.now - started)
        game = next
        if next.isOver { model.submit(score: next.score) }
    }
}

struct EchoView: View {
    @Environment(AppModel.self) private var model
    @State private var game: EchoGame?
    @State private var showsKeys = true
    @State private var lives = 3
    @State private var message = ""

    var body: some View {
        VStack(spacing: 14) {
            if let game, lives > 0 {
                Companion(size: 120)
                Heading(title: "\(game.melody.count) nốt", detail: message)
                HStack(spacing: 8) {
                    ForEach(game.melody.indices, id: \.self) { index in
                        Circle().fill(index < game.position ? Color.green : Color.primary.opacity(0.15)).frame(width: 18, height: 18)
                    }
                }
                HStack(spacing: 30) {
                    Stat(title: "Vòng", value: "\(game.score)")
                    Stat(title: "Mạng", value: String(repeating: "♥", count: lives))
                }
                Button("Nghe lại") { listen() }
            } else {
                GameCover(title: "Nhại theo", detail: "Nghe rồi chơi lại y hệt. Mỗi vòng thêm một nốt.", score: game?.score) {
                    game = EchoGame()
                    lives = 3
                    listen()
                }
            }
            Toggle("Sáng phím khi app chơi mẫu (dễ hơn)", isOn: $showsKeys)
        }
        .onPianoKey { played in
            guard lives > 0, model.playingID == nil, var next = game else { return }
            let answer = next.answer(played.note)
            game = next
            model.mark(played.note, correct: answer != .wrong)
            switch answer {
            case .correct: break
            case .roundComplete:
                message = "Đúng rồi, nghe vòng tiếp theo."
                listen(after: 0.9)
            case .wrong:
                lives -= 1
                if lives == 0 { model.submit(score: next.score) } else { message = "Sai rồi, nghe lại từ đầu."; listen(after: 0.9) }
            }
        }
    }

    private func listen(after delay: Double = 0.2) {
        guard let game else { return }
        if delay < 0.5 { message = "Nghe, rồi chơi lại." }
        model.play(game.melody.enumerated().map {
            RecordedNote(note: $0.element, velocity: 85, start: delay + Double($0.offset) * 0.55, duration: 0.45)
        }, id: "echo", hidden: !showsKeys)
    }
}

struct ChordTowerView: View {
    @Environment(AppModel.self) private var model
    @State private var chord = Chord(root: 60, quality: .major)
    @State private var floors: [String] = []
    @State private var endsAt: Date?
    @State private var finalScore: Int?
    @State private var clock: Task<Void, Never>?

    var body: some View {
        HStack(spacing: 50) {
            if let endsAt {
                VStack(spacing: 18) {
                    Text("Bấm hợp âm").font(.title2).foregroundStyle(.secondary)
                    Text(chord.symbol).font(.system(size: 100, weight: .bold, design: .rounded)).foregroundStyle(model.screen.palette.gradient)
                    Text(endsAt, style: .timer).font(.title).monospacedDigit()
                    if model.latchesMouse { Text("Click từng phím để giữ, click lại để nhả.").foregroundStyle(.secondary) }
                }
                VStack(spacing: 3) {
                    Spacer(minLength: 0)
                    Companion(size: 70)
                    ForEach(Array(floors.enumerated().suffix(7).reversed()), id: \.offset) { index, name in
                        Text(name).font(.headline).foregroundStyle(Color.white)
                            .frame(width: 150, height: 28)
                            .background([Palette.orange, .pink, .violet, .blue, .teal][index % 5].gradient, in: RoundedRectangle(cornerRadius: 9))
                    }
                    Text("\(floors.count) tầng").font(.headline).foregroundStyle(Color.white)
                        .frame(width: 280, height: 40)
                        .background(Color(hex: 0x1E8A62), in: Capsule())
                }
                .padding(.bottom, 10)
                .frame(width: 320, height: 330)
                .background(LinearGradient(colors: [Draw.sky, Color(hex: 0xCDE9FF)], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 28))
            } else {
                GameCover(title: "Xây tháp hợp âm", detail: "Bấm đúng hợp âm để đặt một tầng. Bạn có 90 giây.", score: finalScore, start: start)
            }
        }
        .onChange(of: model.userHeld) { check() }
        .onDisappear { clock?.cancel() }
    }

    private func start() {
        floors = []
        finalScore = nil
        next()
        endsAt = Date().addingTimeInterval(90)
        clock?.cancel()
        clock = Task {
            try? await Task.sleep(for: .seconds(90))
            guard !Task.isCancelled else { return }
            endsAt = nil
            finalScore = floors.count
            model.submit(score: floors.count)
        }
    }

    private func next() {
        let options = [60, 62, 64, 65, 67, 69].flatMap { [Chord(root: $0, quality: .major), Chord(root: $0, quality: .minor)] }
        chord = options.filter { $0 != chord }.randomElement() ?? chord
        model.releaseMouse()
    }

    private func check() {
        guard endsAt != nil, Set(model.userHeld.map(Note.pitchClass)) == chord.pitchClasses else { return }
        floors.append(chord.symbol)
        next()
    }
}

struct ScaleRaceView: View {
    @Environment(AppModel.self) private var model
    @State private var root = 0
    @State private var lesson: SequenceLesson?
    @State private var evenness = Evenness()

    var body: some View {
        VStack(spacing: 22) {
            if let lesson, !lesson.isFinished {
                Heading(title: "\(model.name(root)) trưởng", detail: "Chơi lên rồi xuống, nhanh và thật đều.")
                RaceTrack(progress: Double(lesson.index) / Double(lesson.steps.count)).frame(maxWidth: 820).frame(height: 170)
                HStack(spacing: 30) {
                    Stat(title: "Nốt mỗi giây", value: String(format: "%.1f", evenness.notesPerSecond))
                    Stat(title: "Độ đều", value: percent(evenness.value))
                    Stat(title: "Sai", value: "\(lesson.mistakes)")
                }
            } else {
                GameCover(title: "Đua âm giai", detail: lesson == nil ? "Điểm tính theo tốc độ và độ đều, mỗi lỗi trừ 20."
                            : "Độ đều \(percent(evenness.value)), \(String(format: "%.1f", evenness.notesPerSecond)) nốt mỗi giây.",
                          score: lesson == nil ? nil : score) {
                    let steps = ScaleKind.major.piece(root: 60 + root).steps
                    lesson = SequenceLesson(steps: steps)
                    evenness = Evenness()
                    model.focus(on: steps.flatMap(\.notes))
                }
                RootPicker(root: $root)
            }
        }
        .onPianoKey { played in
            guard var next = lesson, !next.isFinished else { return }
            let correct = next.answer(played.note)
            lesson = next
            model.mark(played.note, correct: correct)
            if correct { evenness.add(played.time) }
            if next.isFinished { model.submit(score: score) }
        }
        .preference(key: TargetsKey.self, value: targets)
    }

    private var score: Int { max(evenness.score - (lesson?.mistakes ?? 0) * 20, 0) }

    private var targets: [Int: String] {
        guard let step = lesson?.current else { return [:] }
        return [step.notes[0]: step.fingers.first.map { "\($0)" } ?? ""]
    }
}

/// A hilly road with the car at `progress`, 0...1.
private struct RaceTrack: View {
    let progress: Double

    private static func road(_ share: Double, _ size: CGSize) -> CGPoint {
        CGPoint(x: share * size.width, y: size.height * (0.68 + sin(share * 2.4 * .pi) * 0.14))
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let share = 0.06 + progress * 0.86
            ZStack {
                LinearGradient(colors: [Draw.sky, Color(hex: 0xCDE9FF)], startPoint: .top, endPoint: .bottom)
                Circle().fill(Draw.sun).frame(width: 44, height: 44).position(x: size.width * 0.84, y: 34)
                Wave(level: 0.5, height: 0.13, phase: 0.2).fill(Draw.mint.opacity(0.6))
                Wave(level: 0.62, height: 0.1, phase: 0.7).fill(Draw.mint)
                Canvas { context, size in
                    var path = Path()
                    path.move(to: Self.road(-0.02, size))
                    for step in 0...60 { path.addLine(to: Self.road(Double(step) / 58, size)) }
                    context.stroke(path, with: .color(Draw.ink), lineWidth: 34)
                    context.stroke(path, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [14, 12]))
                    let goal = Self.road(0.95, size)
                    for row in 0..<4 {
                        for column in 0..<2 {
                            context.fill(Path(CGRect(x: goal.x + Double(column) * 7, y: goal.y - 14 + Double(row) * 7, width: 7, height: 7)),
                                         with: .color((row + column) % 2 == 0 ? .white : .black))
                        }
                    }
                }
                Canvas { context, _ in Draw.car(in: context, x: 40, y: 34, scale: 1.1) }
                    .frame(width: 80, height: 56)
                    .position(x: share * size.width, y: Self.road(share, size).y - 14)
                    .animation(.snappy(duration: 0.25), value: progress)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .accessibilityHidden(true)
    }
}

struct DynamicsView: View {
    @Environment(AppModel.self) private var model
    @State private var target = Dynamic.medium
    @State private var last: Int?
    @State private var round = 0
    @State private var score = 0
    private let rounds = 20

    var body: some View {
        VStack(spacing: 20) {
            if round > 0, round <= rounds {
                Companion(size: 110)
                Heading(title: "Nhấn \(target.title.lowercased())", detail: "Lượt \(round)/\(rounds)")
                GeometryReader { geometry in
                    let width = geometry.size.width
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.1))
                        Capsule().fill(Color.green.opacity(0.4))
                            .frame(width: width * Double(target.range.count) / 127)
                            .offset(x: width * Double(target.range.lowerBound - 1) / 127)
                        if let last {
                            Circle().fill(model.screen.palette.gradient).frame(width: 30, height: 30).offset(x: (width - 30) * Double(last) / 127)
                        }
                    }
                }
                .frame(width: 560, height: 30)
                Stat(title: "Điểm", value: "\(score)")
            } else {
                GameCover(title: "Mạnh hay nhẹ", detail: "Đưa bóng vào vùng xanh bằng lực nhấn.", score: round > rounds ? score : nil) {
                    round = 1
                    score = 0
                    last = nil
                }
            }
            Text(model.hasMIDI ? "Cần đàn có cảm ứng lực." : "Khi dùng chuột: click gần mép dưới phím sẽ mạnh hơn.").foregroundStyle(.secondary)
        }
        .onPianoKey { played in
            guard round > 0, round <= rounds else { return }
            last = played.velocity
            if target.range.contains(played.velocity) { score += 10 }
            round += 1
            if round > rounds { model.submit(score: score) }
            target = Dynamic.allCases.filter { $0 != target }.randomElement() ?? .medium
        }
    }
}
