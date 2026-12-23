import KeyraCore
import SwiftUI

// MARK: Fireflies

struct FireflyView: View {
    @Environment(AppModel.self) private var model
    @State private var game: FireflyGame?
    @State private var started = 0.0
    @State private var isPlaying = false
    @State private var lastCatch: (note: Int, time: Double, points: Int)?

    init() {
        guard Snapshots.showsDemo else { return }
        var demo = FireflyGame(start: -2)
        demo.update(at: -1, range: 60...60) { _ in 60 }
        demo.press(60, at: -0.9)
        demo.update(at: 0, range: 64...64) { _ in 64 }
        _game = State(initialValue: demo)
        _started = State(initialValue: AppModel.now)
        _isPlaying = State(initialValue: true)
    }

    var body: some View {
        VStack(spacing: 0) {
            if let game, isPlaying {
                HStack(spacing: 30) {
                    Stat(title: "Điểm", value: "\(game.score)")
                    Stat(title: "Liên tiếp", value: "\(game.combo)")
                    Stat(title: "Đom đóm", value: "\(game.caught)/\(FireflyGame.total)")
                    Button(L("Dừng")) { isPlaying = false; self.game = nil }
                }
                .padding(.vertical, 8)
                TimelineView(.animation) { timeline in
                    let time = timeline.date.timeIntervalSinceNow + AppModel.now - started
                    Canvas { context, size in draw(game, at: time, in: &context, size: size) }
                        .onChange(of: timeline.date) { tick() }
                }
                // Same inset as the keys below, so each firefly hangs right above its key.
                .padding(.horizontal, 12)
                .stage(model.screen.palette)
            } else {
                GameCover(title: L("Bắt đom đóm"), detail: summary, score: game?.score) {
                    started = AppModel.now
                    game = FireflyGame(start: 0)
                    lastCatch = nil
                    isPlaying = true
                }
            }
        }
        .onPianoKey { played in
            guard isPlaying, var next = game else { return }
            let time = played.time - started
            let result = next.press(played.note, at: time)
            if result == true { lastCatch = (played.note, time, next.lastPoints) }
            game = next
            if let result { model.mark(played.note, correct: result) }
        }
        .preference(key: TargetsKey.self, value: isPlaying ? game?.current.map { [$0.note: "✦"] } ?? [:] : [:])
    }

    private var summary: String {
        guard let game else { return L("Đom đóm đậu lên một phím bất kỳ. Nhấn đúng phím đó thật nhanh trước khi nó bay mất.") }
        return L("Bắt được \(game.caught)/\(FireflyGame.total) con, để bay mất \(game.escaped) con.")
    }

    private func tick() {
        guard isPlaying, var next = game else { return }
        next.update(at: AppModel.now - started, range: model.keyRange)
        if next != game { game = next }
        guard next.isOver else { return }
        isPlaying = false
        model.submit(score: next.score)
    }

    private func draw(_ game: FireflyGame, at time: Double, in context: inout GraphicsContext, size: CGSize) {
        let layout = PianoLayout(range: model.keyRange)
        let unit = size.width / Double(layout.whiteCount)
        let keys = Dictionary(uniqueKeysWithValues: layout.keys.map { ($0.note, $0) })
        // Drifting background fireflies and grass along the bottom.
        for index in 0..<18 {
            let x = (Double((index * 97) % 100) / 100 + sin(time * 0.3 + Double(index)) * 0.03) * size.width
            let y = (0.15 + Double((index * 53) % 60) / 100 + cos(time * 0.4 + Double(index) * 2) * 0.04) * size.height
            let glow = 0.25 + 0.25 * sin(time * 2 + Double(index) * 1.7)
            context.fill(Draw.circle(x, y, 2), with: .color(Draw.sun.opacity(glow)))
        }
        for index in 0..<Int(size.width / 14) {
            let x = Double(index) * 14 + 7
            let height = 14 + Double((index * 37) % 11) * 2
            var blade = Path()
            blade.move(to: CGPoint(x: x - 4, y: size.height))
            blade.addQuadCurve(to: CGPoint(x: x + sin(time + Double(index)) * 3, y: size.height - height), control: CGPoint(x: x - 2, y: size.height - height / 2))
            blade.addQuadCurve(to: CGPoint(x: x + 4, y: size.height), control: CGPoint(x: x + 2, y: size.height - height / 2))
            context.fill(blade, with: .color(Color(hex: 0x1E8A62).opacity(0.7)))
        }
        if let firefly = game.current, let key = keys[firefly.note] {
            let left = firefly.remaining(at: time)
            let x = (key.x + key.width / 2) * unit + sin(time * 2.3 + Double(firefly.id)) * 6
            let y = size.height * 0.5 + sin(time * 3.1 + Double(firefly.id)) * 14
            // A soft beam down to the key it is sitting over.
            context.fill(Draw.box(x - 2, y, 4, size.height - y, 2), with: Draw.shade(Draw.sun.opacity(0.5), Draw.sun.opacity(0), from: y, to: size.height))
            for (radius, opacity) in [(46.0, 0.12), (30, 0.22), (18, 0.45)] {
                context.fill(Draw.circle(x, y, radius * (0.7 + 0.3 * left)), with: .color(Draw.sun.opacity(opacity)))
            }
            Self.firefly(in: context, x: x, y: y, time: time)
            // The ring empties as time runs out.
            var ring = Path()
            ring.addArc(center: CGPoint(x: x, y: y), radius: 34, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * left), clockwise: false)
            context.stroke(ring, with: .color(left > 0.3 ? Draw.mint : Draw.coral), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            if unit > 20 {
                context.draw(Text(model.name(firefly.note)).font(.headline).foregroundStyle(Color.white), at: CGPoint(x: x, y: y - 50))
            }
        }
        if let lastCatch, time - lastCatch.time < 0.7, let key = keys[lastCatch.note] {
            let age = (time - lastCatch.time) / 0.7
            let x = (key.x + key.width / 2) * unit
            let y = size.height * 0.5 - age * 50
            for index in 0..<6 {
                let angle = Double(index) / 6 * 2 * .pi
                Draw.sparkle(in: context, x: x + cos(angle) * age * 50, y: size.height * 0.5 + sin(angle) * age * 50, radius: 7 * (1 - age), color: Draw.sun)
            }
            context.draw(Text("+\(lastCatch.points)").font(.title2.bold()).foregroundStyle(Draw.sun.opacity(1 - age)), at: CGPoint(x: x, y: y - 30))
        }
    }

    static func firefly(in context: GraphicsContext, x: Double, y: Double, time: Double) {
        let flap = sin(time * 30) * 0.25 + 0.75
        for side in [-1.0, 1.0] {
            let wing = CGRect(x: x + (side < 0 ? -15 : 3), y: y - 12 * flap, width: 12, height: 9 * flap + 3)
            context.fill(Path(ellipseIn: wing), with: .color(.white.opacity(0.75)))
        }
        context.fill(Path(ellipseIn: CGRect(x: x - 6, y: y - 9, width: 12, height: 13)), with: .color(Draw.ink))
        context.fill(Path(ellipseIn: CGRect(x: x - 7, y: y + 1, width: 14, height: 14)), with: .color(Draw.sun))
        context.fill(Draw.circle(x - 2.5, y - 4, 1.6), with: .color(.white))
        context.fill(Draw.circle(x + 2.5, y - 4, 1.6), with: .color(.white))
    }
}

// MARK: Frog

struct FrogView: View {
    @Environment(AppModel.self) private var model
    @State private var game: FrogGame?
    @State private var clef = Staff.Clef.treble
    @State private var endsAt: Date?
    @State private var finalScore: Int?
    @State private var clock: Task<Void, Never>?
    @State private var jumpedAt = -10.0
    @State private var splashedAt = -10.0
    private let seconds = 60.0

    init() {
        guard Snapshots.showsDemo else { return }
        var demo = FrogGame(clef: .treble, pads: [60, 64, 67, 71])
        demo.answer(60)
        _game = State(initialValue: demo)
        _endsAt = State(initialValue: Date().addingTimeInterval(42))
    }

    var body: some View {
        VStack(spacing: 14) {
            if let game, let endsAt {
                HStack(spacing: 26) {
                    Stat(title: "Điểm", value: "\(game.score)")
                    Stat(title: "Bước nhảy", value: "\(game.crossed)")
                    Stat(title: "Sai", value: "\(game.splashes)")
                    Text(endsAt, style: .timer).font(.system(size: 30, weight: .bold, design: .rounded)).monospacedDigit()
                }
                TimelineView(.animation) { timeline in
                    let now = timeline.date.timeIntervalSinceNow + AppModel.now
                    Canvas { context, size in drawPond(game, now: now, in: context, size: size) }
                }
                .frame(maxWidth: 940)
                .frame(height: 320)
                .clipShape(RoundedRectangle(cornerRadius: 28))
                .shadow(color: .black.opacity(0.12), radius: 12, y: 5)
                .padding(.horizontal, 20)
            } else {
                GameCover(title: L("Ếch qua sông"), detail: L("Mỗi lá sen có một nốt trên khuông nhạc. Nhấn đúng phím, đúng quãng tám để ếch nhảy qua. Bạn có 60 giây."),
                          score: finalScore, start: start)
                Picker(L("Khóa"), selection: $clef) {
                    Text(L("Khóa Sol")).tag(Staff.Clef.treble)
                    Text(L("Khóa Fa")).tag(Staff.Clef.bass)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 220)
            }
        }
        .onPianoKey { played in
            guard endsAt != nil, var next = game, let target = next.pads.first else { return }
            let isRight = next.answer(played.note)
            game = next
            model.mark(played.note, correct: isRight, expected: target)
            if isRight { jumpedAt = AppModel.now } else { splashedAt = AppModel.now }
        }
        .onDisappear { clock?.cancel() }
    }

    private func start() {
        game = FrogGame(clef: clef)
        finalScore = nil
        jumpedAt = -10
        splashedAt = -10
        model.focus(on: Staff.notes(clef))
        endsAt = Date().addingTimeInterval(seconds)
        clock?.cancel()
        clock = Task {
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            endsAt = nil
            let score = game?.score ?? 0
            finalScore = score
            model.submit(score: score)
        }
    }

    private func drawPond(_ game: FrogGame, now: Double, in context: GraphicsContext, size: CGSize) {
        let width = size.width, height = size.height
        context.fill(Path(CGRect(origin: .zero, size: size)), with: Draw.shade(Color(hex: 0x7FD3F0), Color(hex: 0x1F8FB5), from: 0, to: height))
        for row in 0..<6 {
            let y = height * (0.62 + Double(row) * 0.065)
            let shift = sin(now * 0.8 + Double(row)) * 20
            for column in 0..<6 {
                let x = Double(column) * width / 5 + shift + Double(row % 2) * 40
                context.stroke(Draw.curve(CGPoint(x: x, y: y), CGPoint(x: x + 12, y: y - 4), CGPoint(x: x + 24, y: y - 4), CGPoint(x: x + 36, y: y)),
                               with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
        let slot = width / 4.3
        let first = slot * 0.62
        let progress = min(max((now - jumpedAt) / 0.35, 0), 1)
        let padY = height * 0.8
        func x(_ offset: Int) -> Double { first + (Double(offset) + 1 - progress) * slot }
        // The pad left behind, the frog's pad, then the pads ahead with their notes.
        for offset in -1...FrogGame.visible {
            let center = x(offset)
            guard center > -slot, center < width + slot else { continue }
            Self.lilyPad(in: context, x: center, y: padY, radius: slot * 0.3)
            guard offset >= 1 else { continue }
            let note = game.pads[offset - 1]
            drawCard(note: note, clef: game.clef, isNext: offset == 1, in: context, center: center, top: height * 0.06, size: CGSize(width: slot * 0.82, height: height * 0.5))
        }
        let shake = now - splashedAt < 0.5 ? sin((now - splashedAt) * 40) * 5 : 0
        if now - splashedAt < 0.6 {
            let age = (now - splashedAt) / 0.6
            for ring in 0..<3 {
                let radius = slot * 0.2 + (age + Double(ring) * 0.2) * slot * 0.3
                context.stroke(Path(ellipseIn: CGRect(x: x(1) - radius, y: padY - radius * 0.3, width: radius * 2, height: radius * 0.6)),
                               with: .color(.white.opacity((1 - age) * 0.8)), lineWidth: 2)
            }
        }
        Self.frog(in: context, x: first + shake + sin(progress * .pi) * slot * 0.12, y: padY - 16 - sin(progress * .pi) * 70, size: slot * 0.34)
    }

    private func drawCard(note: Int, clef: Staff.Clef, isNext: Bool, in context: GraphicsContext, center: Double, top: Double, size: CGSize) {
        var card = context
        card.opacity = isNext ? 1 : 0.75
        let rect = CGRect(x: center - size.width / 2, y: top, width: size.width, height: size.height)
        card.fill(Path(roundedRect: rect, cornerRadius: 16), with: .color(.white))
        if isNext { card.stroke(Path(roundedRect: rect.insetBy(dx: -2, dy: -2), cornerRadius: 18), with: .color(model.screen.palette.start), lineWidth: 5) }
        let gap = size.height / 10
        let middle = rect.midY
        func lineY(_ position: Int) -> Double { middle - Double(position - 4) * gap / 2 }
        func line(_ y: Double, _ from: Double, _ to: Double) {
            var path = Path()
            path.move(to: CGPoint(x: from, y: y))
            path.addLine(to: CGPoint(x: to, y: y))
            card.stroke(path, with: .color(Draw.ink.opacity(0.8)), lineWidth: 1.3)
        }
        for position in stride(from: 0, through: 8, by: 2) { line(lineY(position), rect.minX + 8, rect.maxX - 8) }
        let isTreble = clef == .treble
        card.draw(Text(isTreble ? "𝄞" : "𝄢").font(.system(size: gap * (isTreble ? 4.6 : 3.4))).foregroundStyle(Draw.ink),
                  at: CGPoint(x: rect.minX + gap * 1.5, y: middle + (isTreble ? gap * 0.2 : -gap * 0.2)))
        let position = Staff.position(of: note, clef: clef)
        let noteX = rect.midX + gap
        if position < 0 { for step in stride(from: -2, through: position, by: -2) { line(lineY(step), noteX - gap * 1.1, noteX + gap * 1.1) } }
        if position > 8 { for step in stride(from: 10, through: position, by: 2) { line(lineY(step), noteX - gap * 1.1, noteX + gap * 1.1) } }
        let headY = lineY(position)
        card.fill(Path(ellipseIn: CGRect(x: noteX - gap * 0.68, y: headY - gap * 0.48, width: gap * 1.36, height: gap * 0.96)), with: .color(Draw.ink))
        var stem = Path()
        let up = position < 4
        stem.move(to: CGPoint(x: noteX + (up ? gap * 0.6 : -gap * 0.6), y: headY))
        stem.addLine(to: CGPoint(x: noteX + (up ? gap * 0.6 : -gap * 0.6), y: headY + (up ? -gap * 3.2 : gap * 3.2)))
        card.stroke(stem, with: .color(Draw.ink), lineWidth: 1.6)
    }

    static func lilyPad(in context: GraphicsContext, x: Double, y: Double, radius: Double) {
        context.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius * 0.32 + 5, width: radius * 2, height: radius * 0.64)), with: .color(.black.opacity(0.15)))
        var pad = Path()
        pad.addArc(center: CGPoint(x: x, y: y), radius: radius, startAngle: .degrees(-70), endAngle: .degrees(250), clockwise: false)
        pad.addLine(to: CGPoint(x: x, y: y))
        pad.closeSubpath()
        let flat = CGAffineTransform(translationX: 0, y: y).scaledBy(x: 1, y: 0.34).translatedBy(x: 0, y: -y)
        context.fill(pad.applying(flat), with: .color(Color(hex: 0x3DBA6A)))
        context.stroke(pad.applying(flat), with: .color(Color(hex: 0x23934F)), lineWidth: 2)
        for vein in 0..<5 {
            let angle = (Double(vein) * 60 + 20) * .pi / 180
            var path = Path()
            path.move(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x + cos(angle) * radius * 0.8, y: y + sin(angle) * radius * 0.8 * 0.34))
            context.stroke(path, with: .color(Color(hex: 0x23934F).opacity(0.5)), lineWidth: 1.2)
        }
    }

    static func frog(in context: GraphicsContext, x: Double, y: Double, size: Double) {
        let green = Color(hex: 0x58C95A), dark = Color(hex: 0x2E9B47)
        // Back legs, body, belly.
        for side in [-1.0, 1.0] {
            context.fill(Path(ellipseIn: CGRect(x: x + side * size * 0.55 - size * 0.28, y: y + size * 0.05, width: size * 0.56, height: size * 0.4)), with: .color(dark))
        }
        context.fill(Path(ellipseIn: CGRect(x: x - size * 0.62, y: y - size * 0.45, width: size * 1.24, height: size * 0.9)), with: .color(green))
        context.fill(Path(ellipseIn: CGRect(x: x - size * 0.38, y: y - size * 0.05, width: size * 0.76, height: size * 0.45)), with: .color(Color(hex: 0xD8F5B5)))
        for side in [-1.0, 1.0] {
            let eye = CGPoint(x: x + side * size * 0.32, y: y - size * 0.46)
            context.fill(Draw.circle(eye.x, eye.y, size * 0.2), with: .color(green))
            context.fill(Draw.circle(eye.x, eye.y, size * 0.13), with: .color(.white))
            context.fill(Draw.circle(eye.x + side * size * 0.02, eye.y + size * 0.02, size * 0.07), with: .color(Draw.ink))
            context.fill(Draw.circle(x + side * size * 0.4, y - size * 0.12, size * 0.07), with: .color(Draw.coral.opacity(0.7)))
        }
        var smile = Path()
        smile.move(to: CGPoint(x: x - size * 0.2, y: y - size * 0.18))
        smile.addQuadCurve(to: CGPoint(x: x + size * 0.2, y: y - size * 0.18), control: CGPoint(x: x, y: y - size * 0.02))
        context.stroke(smile, with: .color(Draw.ink), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }
}

// MARK: Mountain

struct MountainView: View {
    @Environment(AppModel.self) private var model
    @State private var climb: IntervalClimb?
    @State private var startedAt = Date()
    @State private var finalScore: Int?
    @State private var showsCount = true

    init() {
        guard Snapshots.showsDemo else { return }
        var demo = IntervalClimb(first: .init(start: 60, semitones: 4, isUp: true))
        for _ in 0..<4 { _ = demo.answer(demo.step.target) }
        _climb = State(initialValue: demo)
    }

    var body: some View {
        VStack(spacing: 16) {
            if let climb, finalScore == nil {
                HStack(spacing: 30) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(climb.step.isUp ? L("Đi lên") : L("Đi xuống"), systemImage: climb.step.isUp ? "arrow.up.right" : "arrow.down.right")
                            .font(.title2.bold()).foregroundStyle(.secondary)
                        Text(L("Quãng \(climb.step.title)")).font(.system(size: 50, weight: .bold, design: .rounded))
                            .foregroundStyle(model.screen.palette.gradient)
                        Text(L("Bắt đầu từ \(model.name(climb.step.start)), phím có chấm tròn.")).font(.title3)
                        if showsCount {
                            Text(L("Cách \(climb.step.semitones) nửa cung")).foregroundStyle(.secondary)
                        }
                        Button(L("Nghe nốt đầu"), systemImage: "speaker.wave.2") { play(climb.step.start) }
                    }
                    .frame(width: 330, alignment: .leading)
                    MountainScene(height: climb.height, summit: IntervalClimb.summit, palette: model.screen.palette)
                        .frame(width: 440, height: 270)
                }
                HStack(spacing: 26) {
                    Stat(title: "Độ cao", value: "\(climb.height)/\(IntervalClimb.summit)")
                    Stat(title: "Sai", value: "\(climb.mistakes)")
                    Text(startedAt, style: .timer).font(.system(size: 28, weight: .bold, design: .rounded)).monospacedDigit()
                }
            } else {
                GameCover(title: L("Leo núi quãng"),
                          detail: finalScore == nil ? L("Từ phím có chấm, tìm nốt cách đúng một quãng. Đúng thì leo lên, sai thì trượt xuống một bậc.")
                              : L("Lên tới đỉnh sau \(climb?.mistakes ?? 0) lần trượt."),
                          score: finalScore, start: start)
                Toggle(L("Hiện số nửa cung (dễ hơn)"), isOn: $showsCount)
            }
        }
        .onPianoKey { played in
            guard finalScore == nil, var next = climb else { return }
            let target = next.step.target
            let answer = next.answer(played.note)
            climb = next
            model.mark(played.note, correct: answer != .wrong, expected: target)
            switch answer {
            case .correct, .wrong: break
            case .summit:
                let score = next.score(seconds: Date().timeIntervalSince(startedAt))
                finalScore = score
                model.submit(score: score)
            }
        }
        .preference(key: TargetsKey.self, value: climb != nil && finalScore == nil ? [climb!.step.start: "●"] : [:])
    }

    private func start() {
        let next = IntervalClimb()
        climb = next
        finalScore = nil
        startedAt = Date()
        model.focus(on: [53, 79])
        play(next.step.start)
    }

    private func play(_ note: Int) {
        model.play([RecordedNote(note: note, velocity: 80, start: 0.05, duration: 0.6)], id: "mountain")
    }
}

/// A mountain with a winding trail; the songbird sits on the ledge reached so far.
private struct MountainScene: View {
    let height: Int
    let summit: Int
    let palette: Palette

    static func ledge(_ index: Int, of summit: Int, in size: CGSize) -> CGPoint {
        let share = Double(index) / Double(summit)
        let zig = (index % 2 == 0 ? -1.0 : 1.0) * (1 - share) * 0.16
        return CGPoint(x: size.width * (0.5 + zig - (1 - share) * 0.06), y: size.height * (0.9 - share * 0.72))
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            ZStack {
                LinearGradient(colors: [Color(hex: 0x8FD3FF), Color(hex: 0xE3F4FF)], startPoint: .top, endPoint: .bottom)
                Canvas { context, size in
                    let w = size.width, h = size.height
                    context.fill(Draw.circle(w * 0.86, h * 0.16, 22), with: .color(Draw.sun))
                    for (cx, cy) in [(0.18, 0.18), (0.7, 0.3)] {
                        for (dx, r) in [(-16.0, 12.0), (0, 17), (16, 12)] {
                            context.fill(Draw.circle(w * cx + dx, h * cy, r), with: .color(.white.opacity(0.9)))
                        }
                    }
                    var back = Path()
                    back.move(to: CGPoint(x: w * 0.45, y: h))
                    back.addLine(to: CGPoint(x: w * 0.8, y: h * 0.32))
                    back.addLine(to: CGPoint(x: w * 1.1, y: h))
                    context.fill(back, with: .color(Color(hex: 0x9C8BE0)))
                    var mountain = Path()
                    mountain.move(to: CGPoint(x: -w * 0.05, y: h))
                    mountain.addLine(to: CGPoint(x: w * 0.5, y: h * 0.1))
                    mountain.addLine(to: CGPoint(x: w * 1.0, y: h))
                    context.fill(mountain, with: Draw.shade(Color(hex: 0x8A72D9), Color(hex: 0x5B48B8), from: h * 0.1, to: h))
                    var snow = Path()
                    snow.move(to: CGPoint(x: w * 0.5, y: h * 0.1))
                    snow.addLine(to: CGPoint(x: w * 0.585, y: h * 0.235))
                    snow.addLine(to: CGPoint(x: w * 0.54, y: h * 0.215))
                    snow.addLine(to: CGPoint(x: w * 0.5, y: h * 0.25))
                    snow.addLine(to: CGPoint(x: w * 0.46, y: h * 0.215))
                    snow.addLine(to: CGPoint(x: w * 0.415, y: h * 0.235))
                    snow.closeSubpath()
                    context.fill(snow, with: .color(.white))
                    var trail = Path()
                    trail.move(to: Self.ledge(0, of: summit, in: size))
                    for index in 1...summit { trail.addLine(to: Self.ledge(index, of: summit, in: size)) }
                    context.stroke(trail, with: .color(Draw.cream.opacity(0.8)), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round, dash: [2, 9]))
                    for index in 0...summit {
                        let point = Self.ledge(index, of: summit, in: size)
                        context.fill(Draw.circle(point.x, point.y, 7), with: .color(index <= height ? Draw.sun : .white.opacity(0.7)))
                    }
                    // Flag on top.
                    let top = Self.ledge(summit, of: summit, in: size)
                    var pole = Path()
                    pole.move(to: top)
                    pole.addLine(to: CGPoint(x: top.x, y: top.y - 40))
                    context.stroke(pole, with: .color(Draw.ink), lineWidth: 3)
                    var flag = Path()
                    flag.move(to: CGPoint(x: top.x, y: top.y - 40))
                    flag.addLine(to: CGPoint(x: top.x + 26, y: top.y - 32))
                    flag.addLine(to: CGPoint(x: top.x, y: top.y - 24))
                    context.fill(flag, with: .color(Draw.coral))
                }
                MascotView(mood: .happy)
                    .frame(width: 56, height: 56)
                    .position(Self.ledge(height, of: summit, in: size).applying(CGAffineTransform(translationX: 0, y: -24)))
                    .animation(.spring(duration: 0.45, bounce: 0.4), value: height)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .accessibilityHidden(true)
    }
}

// MARK: Heartbeat

struct HeartbeatView: View {
    @Environment(AppModel.self) private var model
    @State private var keeper: BeatKeeper?
    @State private var round = 0
    @State private var total = 0
    @State private var phase = Phase.idle
    @State private var lastTap = -10.0
    @State private var isFinished = false
    @State private var run: Task<Void, Never>?
    private let tempos = [70.0, 84, 98, 112]

    init() {
        guard Snapshots.showsDemo else { return }
        var demo = BeatKeeper(bpm: 84, start: 0)
        for beat in 0..<7 { demo.tap(at: demo.time(ofBeat: beat) + [0.01, 0.06, 0.02, 0.15, 0.0, 0.03, 0.08][beat]) }
        _keeper = State(initialValue: demo)
        _round = State(initialValue: 2)
        _phase = State(initialValue: .silent)
    }

    private enum Phase { case idle, countIn, heard, silent, result }

    var body: some View {
        VStack(spacing: 16) {
            if let keeper, round > 0, !isFinished {
                Heading(title: title(keeper), detail: L("Vòng \(round)/\(tempos.count), \(Int(keeper.bpm)) BPM"))
                TimelineView(.animation) { timeline in
                    let now = timeline.date.timeIntervalSinceNow + AppModel.now
                    Canvas { context, size in drawHeart(keeper, now: now, in: context, size: size) }
                }
                .frame(width: 220, height: 170)
                HStack(spacing: 8) {
                    ForEach(0..<keeper.count, id: \.self) { index in dot(keeper, index) }
                }
                HStack(spacing: 30) {
                    Stat(title: "Điểm", value: "\(total + keeper.score)")
                    Stat(title: "Vòng", value: "\(round)")
                }
            } else {
                GameCover(title: L("Giữ nhịp tim"),
                          detail: L("Nghe tiếng gõ và nhấn một phím bất kỳ theo nhịp. Khi tiếng gõ tắt, hãy tự giữ nhịp. Mỗi vòng nhanh hơn một chút."),
                          score: isFinished ? total : nil, start: start)
            }
        }
        .onPianoKey { played in
            guard phase == .countIn || phase == .heard || phase == .silent, var next = keeper else { return }
            let grade = next.tap(at: played.time - model.latencyMs / 1000)
            keeper = next
            lastTap = AppModel.now
            if let grade { model.mark(played.note, correct: grade != .off) }
        }
        .onDisappear { run?.cancel() }
    }

    private func title(_ keeper: BeatKeeper) -> String {
        switch phase {
        case .idle, .countIn: L("Nghe đếm…")
        case .heard: L("Chơi theo tiếng gõ")
        case .silent: L("Tiếng gõ đã tắt, giữ nhịp!")
        case .result: L("\(keeper.score)/\(keeper.maxScore) điểm")
        }
    }

    private func dot(_ keeper: BeatKeeper, _ index: Int) -> some View {
        let isSilent = index >= keeper.heard
        let color: Color? = switch keeper.grades[index] {
        case .perfect: Color(hex: 0x2FBF71)
        case .good: Draw.sun
        case .off: Draw.coral
        case .missed: Color.gray.opacity(0.5)
        case nil: nil
        }
        return Circle()
            .fill(color ?? Color.primary.opacity(isSilent ? 0.04 : 0.12))
            .overlay(Circle().stroke(Color.primary.opacity(color == nil ? 0.3 : 0), style: StrokeStyle(lineWidth: 2, dash: isSilent ? [3, 3] : [])))
            .frame(width: 26, height: 26)
            .overlay { if isSilent && color == nil { Image(systemName: "speaker.slash.fill").font(.system(size: 10)).foregroundStyle(.secondary) } }
    }

    private func drawHeart(_ keeper: BeatKeeper, now: Double, in context: GraphicsContext, size: CGSize) {
        // Beats while the click is heard, the player's own taps after that.
        var since = now - lastTap
        if phase == .countIn || phase == .heard {
            let beat = (now - keeper.start) / keeper.interval
            since = min(since, (beat - beat.rounded(.down)) * keeper.interval)
        }
        let pulse = 1 + 0.16 * exp(-max(since, 0) * 9)
        let w = size.width * 0.62 * pulse, h = size.height * 0.78 * pulse
        let x = size.width / 2, y = size.height / 2 + 4
        var heart = Path()
        heart.move(to: CGPoint(x: x, y: y + h * 0.5))
        heart.addCurve(to: CGPoint(x: x - w * 0.5, y: y - h * 0.15), control1: CGPoint(x: x - w * 0.1, y: y + h * 0.3), control2: CGPoint(x: x - w * 0.5, y: y + h * 0.15))
        heart.addCurve(to: CGPoint(x: x, y: y - h * 0.3), control1: CGPoint(x: x - w * 0.5, y: y - h * 0.55), control2: CGPoint(x: x - w * 0.05, y: y - h * 0.55))
        heart.addCurve(to: CGPoint(x: x + w * 0.5, y: y - h * 0.15), control1: CGPoint(x: x + w * 0.05, y: y - h * 0.55), control2: CGPoint(x: x + w * 0.5, y: y - h * 0.55))
        heart.addCurve(to: CGPoint(x: x, y: y + h * 0.5), control1: CGPoint(x: x + w * 0.5, y: y + h * 0.15), control2: CGPoint(x: x + w * 0.1, y: y + h * 0.3))
        context.fill(heart, with: .color(Draw.coral.opacity(0.25 * (pulse - 1) / 0.16)))
        context.fill(heart.applying(CGAffineTransform(translationX: x, y: y).scaledBy(x: 0.92, y: 0.92).translatedBy(x: -x, y: -y)),
                     with: Draw.shade(Color(hex: 0xFF6B8B), Color(hex: 0xE0335E), from: y - h / 2, to: y + h / 2))
        context.fill(Path(ellipseIn: CGRect(x: x - w * 0.32, y: y - h * 0.3, width: w * 0.16, height: h * 0.12)), with: .color(.white.opacity(0.5)))
    }

    private func start() {
        run?.cancel()
        total = 0
        isFinished = false
        run = Task {
            for (index, bpm) in tempos.enumerated() {
                round = index + 1
                guard await playRound(bpm: bpm) else { return }
            }
            isFinished = true
            phase = .idle
            model.submit(score: total)
        }
    }

    /// False when cancelled.
    private func playRound(bpm: Double) async -> Bool {
        let interval = 60 / bpm
        let begin = AppModel.now + 0.5
        let next = BeatKeeper(bpm: bpm, start: begin + 4 * interval)
        keeper = next
        phase = .countIn
        let clicks = (0..<4).map { begin + Double($0) * interval } + (0..<next.heard).map { next.time(ofBeat: $0) }
        for (index, time) in clicks.enumerated() {
            try? await Task.sleep(for: .seconds(max(time - AppModel.now, 0)))
            guard !Task.isCancelled else { return false }
            model.click(accent: index % 4 == 0)
            if index == 3 { phase = .heard }
        }
        try? await Task.sleep(for: .seconds(max(next.time(ofBeat: next.heard) - interval / 2 - AppModel.now, 0)))
        guard !Task.isCancelled else { return false }
        phase = .silent
        try? await Task.sleep(for: .seconds(max(next.time(ofBeat: next.count - 1) + interval / 2 - AppModel.now, 0)))
        guard !Task.isCancelled, var finished = keeper else { return false }
        finished.finish()
        keeper = finished
        total += finished.score
        phase = .result
        try? await Task.sleep(for: .seconds(1.8))
        return !Task.isCancelled
    }
}
