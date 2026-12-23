import KeyraCore
import SwiftUI

/// Practises any piece in wait mode: demo, looped sections, fingers and mistakes.
struct LessonPlayer: View {
    @Environment(AppModel.self) private var model
    let piece: Piece
    @State private var lesson: SequenceLesson
    @State private var first: Int
    @State private var last: Int
    @State private var loops = false
    @State private var rounds = 0
    @State private var hand = Hand.both
    @State private var showsStaff = false
    /// Finger exercises are judged for evenness and tempo.
    private let isDrill: Bool
    /// The exercise can be moved to another key.
    private let transposes: Bool
    @State private var shift = 0
    /// What was heard at each step of the current run.
    @State private var onsets: [Int: DrillEvenness.Onset] = [:]
    @State private var report: DrillEvenness?

    init(piece: Piece, isDrill: Bool = false, transposes: Bool = false) {
        self.piece = piece
        self.isDrill = isDrill
        self.transposes = transposes
        _lesson = State(initialValue: SequenceLesson(steps: piece.steps))
        _first = State(initialValue: 1)
        _last = State(initialValue: piece.steps.count)
    }

    /// The piece in the chosen key.
    private var source: Piece { piece.transposed(by: shift) }

    private var section: Piece {
        Piece(id: piece.id, title: piece.title, steps: Array(source.steps[(first - 1)..<last]))
    }

    /// What the player presses: the section, for the chosen hand.
    private var practised: Piece { section.part(hand) }

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                Companion(size: 78)
                VStack(alignment: .leading, spacing: 4) {
                    Text(piece.title).font(.system(size: 26, weight: .bold, design: .rounded)).lineLimit(1)
                    Text(status).foregroundStyle(.secondary)
                }
                Spacer()
                ZStack {
                    ProgressRing(value: Double(lesson.index) / Double(max(lesson.steps.count, 1)), palette: model.screen.palette, width: 7)
                    Text(percent(Double(lesson.index) / Double(max(lesson.steps.count, 1)))).font(.callout.bold()).monospacedDigit()
                }
                .frame(width: 62, height: 62)
            }
            if showsStaff {
                StaffStrip(steps: lesson.steps, index: lesson.index, collected: lesson.collected)
                    .frame(height: 170)
            } else {
                strip
            }
            HStack(spacing: 14) {
                Button(model.playingID == piece.id ? L("Dừng") : L("Nghe mẫu"),
                       systemImage: model.playingID == piece.id ? "stop.fill" : "play.fill") {
                    if model.playingID == piece.id { model.stopPlayback() } else { model.play(section, bpm: model.bpm) }
                }
                Button(L("Từ đầu"), systemImage: "arrow.counterclockwise") { restart() }
                Toggle(L("Lặp lại"), isOn: $loops)
                Stepper(L("Từ bước \(first)"), value: $first, in: 1...last)
                Stepper(L("đến \(last)"), value: $last, in: first...piece.steps.count)
            }
            HStack(spacing: 14) {
                Picker(L("Bạn chơi"), selection: $hand) { ForEach(Hand.allCases, id: \.self) { Text($0.title).tag($0) } }
                    .pickerStyle(.segmented).frame(width: 300)
                Picker(L("Hiện"), selection: $showsStaff) {
                    Text(L("Tên nốt")).tag(false)
                    Text(L("Khuông nhạc")).tag(true)
                }
                .pickerStyle(.segmented).frame(width: 230)
                if transposes {
                    Picker(L("Giọng"), selection: $shift) {
                        ForEach([0, 2, 4, 5, 7, 9], id: \.self) { Text(L("\(model.name(60 + $0)) trưởng")).tag($0) }
                    }
                    .frame(width: 170)
                }
            }
            if isDrill { drillPanel }
        }
        .card()
        .overlay { if lesson.isFinished { Confetti() } }
        .padding()
        .onChange(of: first) { restart() }
        .onChange(of: last) { restart() }
        .onChange(of: hand) { restart() }
        .onChange(of: shift) {
            restart()
            model.focus(on: source.steps.flatMap(\.notes))
        }
        .onAppear { model.focus(on: source.steps.flatMap(\.notes)) }
        .onPianoKey { played in
            guard !lesson.isFinished else { return }
            let expected = lesson.current?.notes.first
            let index = lesson.index, isFirstOfStep = lesson.collected.isEmpty
            let correct = lesson.answer(played.note)
            if correct, isFirstOfStep, onsets[index] == nil, let step = lesson.steps.indices.contains(index) ? lesson.steps[index] : nil {
                let finger = step.notes.firstIndex(of: played.note).flatMap { step.fingers.indices.contains($0) ? step.fingers[$0] : nil }
                onsets[index] = DrillEvenness.Onset(time: played.time, velocity: played.velocity, finger: finger)
            }
            model.mark(played.note, correct: correct, expected: correct ? nil : expected)
            if lesson.isFinished { finish() }
        }
        .preference(key: TargetsKey.self, value: targets)
    }

    private var status: String {
        if lesson.steps.isEmpty { return L("Đoạn này không có nốt nào cho \(hand.title.lowercased()).") }
        if lesson.isFinished {
            return lesson.mistakes == 0 ? L("Hoàn thành, không sai nốt nào.") : L("Hoàn thành, sai \(lesson.mistakes) lần. Thử lại chậm hơn nhé.")
        }
        let round = rounds > 0 ? L(", đã xong \(rounds) lượt") : ""
        return L("Bước \(lesson.index + 1)/\(lesson.steps.count)\(round). App chờ bạn nhấn đúng.")
    }

    private var strip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(lesson.steps.indices, id: \.self) { index in
                        StepCell(step: lesson.steps[index], isCurrent: index == lesson.index, isDone: index < lesson.index)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .onChange(of: lesson.index) {
                withAnimation(.snappy(duration: 0.2)) { proxy.scrollTo(lesson.index, anchor: .center) }
            }
        }
    }

    private var targets: [Int: String] {
        guard let step = lesson.current else { return [:] }
        var result: [Int: String] = [:]
        for (index, note) in step.notes.enumerated() where !lesson.collected.contains(note) {
            result[note] = step.fingers.indices.contains(index) ? "\(step.fingers[index])" : ""
        }
        return result
    }

    private func restart() {
        lesson = SequenceLesson(steps: practised.steps)
        rounds = 0
        onsets = [:]
    }

    private func finish() {
        if isDrill {
            let steps = lesson.steps
            report = DrillEvenness.measure(beats: steps.map(\.beats), onsets: steps.indices.map { onsets[$0] })
            if let report, report.isEven, first == 1, last == piece.steps.count {
                model.saveDrillTempo(piece.id, bpm: Int(report.tempo.rounded()))
            }
            onsets = [:]
        }
        // Only the whole piece with both hands counts as completed.
        if first == 1, last == piece.steps.count, hand == .both { model.complete(piece.id) }
        if loops {
            rounds += 1
            lesson = SequenceLesson(steps: practised.steps)
        }
    }
}

extension LessonPlayer {
    /// After a run: how even it was, the best tempo so far, and the next tempo to aim for.
    @ViewBuilder private var drillPanel: some View {
        let best = model.data.drillTempo[piece.id]
        let goal = DrillEvenness.goal(best: best, measured: report?.tempo)
        VStack(spacing: 10) {
            if let report {
                HStack(spacing: 16) {
                    EvennessMeter(title: L("Nhịp đều"), value: report.timing)
                    if let touch = report.touch { EvennessMeter(title: L("Lực tay đều"), value: touch) }
                    VStack(spacing: 0) {
                        Text("\(Int(report.tempo.rounded()))").font(.system(size: 24, weight: .bold, design: .rounded)).monospacedDigit()
                        Text(L("BPM bạn giữ")).font(.caption).foregroundStyle(.secondary)
                    }
                    Text(advice(report)).font(.callout).frame(maxWidth: 320, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text(L("Chơi hết bài một lượt, app sẽ chấm độ đều của nhịp và lực tay.")).font(.callout).foregroundStyle(.secondary)
            }
            HStack(spacing: 14) {
                if let best { Label(L("Tốc độ đều nhất: \(best) BPM"), systemImage: "flag.checkered").font(.callout) }
                if let goal {
                    Button(L("Tập theo máy đếm nhịp \(goal) BPM"), systemImage: "metronome") {
                        model.bpm = Double(goal)
                        model.startGroove(Groove.all[0])
                    }
                    if model.groove != nil {
                        Button(L("Tắt máy đếm nhịp")) { model.stopGroove() }
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
    }

    private func advice(_ report: DrillEvenness) -> String {
        if report.timing < 0.6 { return L("Nhịp còn chưa đều. Bật máy đếm nhịp thật chậm và chơi khớp từng tiếng.") }
        if report.drift > 0.1 { return L("Bạn nhanh dần về cuối. Giữ tốc độ như lúc bắt đầu.") }
        if report.drift < -0.1 { return L("Bạn chậm dần về cuối. Chơi chậm hơn ngay từ đầu để giữ được đến hết.") }
        if let finger = report.weakFinger { return L("Ngón \(finger) nhẹ hơn các ngón khác. Chơi chậm và ấn ngón \(finger) chắc tay hơn.") }
        if (report.touch ?? 1) < 0.6 { return L("Lực tay chưa đều: có nốt to, có nốt nhỏ. Thử chơi tất cả thật nhẹ và đều.") }
        if report.timing < 0.8 { return L("Khá đều rồi. Thêm vài lượt nữa ở tốc độ này.") }
        return L("Rất đều! Lần sau thử nhanh hơn 5 BPM.")
    }
}

/// A small ring with a percentage, for evenness.
private struct EvennessMeter: View {
    @Environment(AppModel.self) private var model
    let title: String
    let value: Double

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                ProgressRing(value: value, palette: value >= 0.8 ? .leaf : value >= 0.6 ? .sunrise : .pink, width: 6)
                Text(percent(value)).font(.caption.bold()).monospacedDigit()
            }
            .frame(width: 50, height: 50)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
    }
}

private struct StepCell: View {
    @Environment(AppModel.self) private var model
    let step: Step
    let isCurrent: Bool
    let isDone: Bool

    var body: some View {
        VStack(spacing: 4) {
            ForEach(Array(step.notes.enumerated().reversed()), id: \.offset) { index, note in
                HStack(spacing: 5) {
                    Text(model.name(note)).font(.headline)
                    if step.fingers.indices.contains(index) { Text("\(step.fingers[index])").font(.callout).opacity(0.7) }
                }
            }
        }
        .padding(.horizontal, 9)
        .frame(minWidth: 46, minHeight: 58)
        .foregroundStyle(isCurrent ? Color.white : Color.primary)
        .background(isCurrent ? model.tint : isDone ? Color.green.opacity(0.25) : Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
        .scaleEffect(isCurrent ? 1.08 : 1)
        .opacity(isDone ? 0.7 : 1)
    }
}

/// A list of pieces next to the player.
struct PieceBrowser: View {
    @Environment(AppModel.self) private var model
    let pieces: [Piece]
    /// When given, the list is grouped by level, with a warm-up suggestion on top.
    var levels: [DrillLevel] = []
    @State private var selection: String?
    @State private var openLevels: Set<String> = []

    private var piece: Piece? { pieces.first { $0.id == selection } ?? warmUp.first ?? pieces.first }

    private var warmUp: [Piece] {
        guard !levels.isEmpty else { return [] }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return FingerDrills.warmUp(levels: levels, completed: model.data.completed, day: day)
    }

    var body: some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 10) {
                    if levels.isEmpty {
                        ForEach(pieces) { item in
                            PieceRow(piece: item, isSelected: item.id == piece?.id) { selection = item.id }
                        }
                    } else {
                        sectionTitle(L("Khởi động hôm nay"), detail: L("Ba bài ngắn trước khi vào học"))
                        ForEach(warmUp) { item in
                            PieceRow(piece: item, isSelected: item.id == piece?.id) { selection = item.id }
                        }
                        ForEach(levels) { level in
                            levelHeader(level)
                            if openLevels.contains(level.id) {
                                ForEach(level.pieces) { item in
                                    PieceRow(piece: item, isSelected: item.id == piece?.id) { selection = item.id }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .frame(width: 300)
            .onChange(of: model.pieceRequestID) {
                if let requested = model.takeRequestedPiece() { selection = requested }
            }
            .onAppear {
                if let requested = model.takeRequestedPiece() { selection = requested }
                // Open the level being worked on, and the one holding the chosen exercise.
                let current = levels.first { $0.pieces.contains { !model.data.completed.contains($0.id) } } ?? levels.last
                openLevels = Set([current?.id, levels.first { $0.pieces.contains { $0.id == selection } }?.id].compactMap { $0 })
            }
            if let piece {
                let level = levels.first { $0.pieces.contains { $0.id == piece.id } }
                LessonPlayer(piece: piece, isDrill: level != nil, transposes: level?.transposes ?? false)
                    .id(piece.id).frame(maxWidth: .infinity)
            }
        }
    }
}

extension PieceBrowser {
    private func sectionTitle(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.title3.bold())
            Text(detail).font(.callout).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6)
    }

    private func levelHeader(_ level: DrillLevel) -> some View {
        let done = level.pieces.filter { model.data.completed.contains($0.id) }.count
        let isOpen = openLevels.contains(level.id)
        return Button {
            withAnimation(.snappy) {
                if isOpen { openLevels.remove(level.id) } else { openLevels.insert(level.id) }
            }
        } label: {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .rotationEffect(.degrees(isOpen ? 90 : 0))
                    .padding(.top, 5)
                VStack(alignment: .leading, spacing: 2) {
                    Text(level.title).font(.headline)
                    Text(level.detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer(minLength: 4)
                Text("\(done)/\(level.pieces.count)")
                    .font(.caption.bold()).monospacedDigit()
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background((done == level.pieces.count ? Color(hex: 0x1D8A72) : model.tint).opacity(0.18), in: Capsule())
                    .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .padding(.top, 10)
        }
        .buttonStyle(.plain)
    }
}

private struct PieceRow: View {
    @Environment(AppModel.self) private var model
    let piece: Piece
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        let isDone = model.data.completed.contains(piece.id)
        Button(action: select) {
            HStack(spacing: 12) {
                Image(systemName: isDone ? "checkmark" : "music.note")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 36, height: 36)
                    .background(isDone ? Color(hex: 0x1D8A72) : isSelected ? Color.white.opacity(0.25) : model.tint, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(piece.title).font(.headline).lineLimit(1)
                    Text(piece.detail).font(.callout).lineLimit(2).opacity(0.8)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .padding(12)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 18).fill(model.screen.palette.gradient)
                } else {
                    RoundedRectangle(cornerRadius: 18).fill(.background)
                }
            }
            .shadow(color: .black.opacity(isSelected ? 0.18 : 0.06), radius: 8, y: 3)
        }
        .buttonStyle(CardButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ScalesView: View {
    @Environment(AppModel.self) private var model
    @State private var root = 0
    @State private var kind = ScaleKind.major

    var body: some View {
        let piece = kind.piece(root: 60 + root)
        VStack(spacing: 12) {
            HStack {
                RootPicker(root: $root)
                Picker(L("Loại"), selection: $kind) { ForEach(ScaleKind.allCases, id: \.self) { Text($0.title).tag($0) } }
                    .frame(width: 230)
            }
            LessonPlayer(piece: piece).id(piece.id)
            if piece.steps[0].fingers.isEmpty {
                Text(L("Âm giai này chưa có gợi ý số ngón.")).foregroundStyle(.secondary)
            }
        }
    }
}

struct RootPicker: View {
    @Environment(AppModel.self) private var model
    @Binding var root: Int

    var body: some View {
        Picker(L("Nốt gốc"), selection: $root) { ForEach(0..<12, id: \.self) { Text(model.name($0)).tag($0) } }
            .frame(width: 160)
    }
}

struct SongsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 0) {
            PieceBrowser(pieces: Library.songs + model.takePieces)
            HStack {
                Button(L("Nhập file .mid"), systemImage: "square.and.arrow.down") { model.studio.importMIDI() }
                Text(L("File nhập và bản ghi của bạn đều thành bài để luyện.")).foregroundStyle(.secondary)
            }
            .padding(.bottom, 14)
        }
    }
}

struct FindNoteView: View {
    @Environment(AppModel.self) private var model
    @State private var quiz = NoteQuiz(includeBlackKeys: false)
    @State private var includeBlackKeys = false
    @State private var showHint = false

    var body: some View {
        VStack(spacing: 16) {
            Text(L("Nhấn phím")).font(.title2).foregroundStyle(.secondary)
            HStack(spacing: 30) {
                Companion(size: 150)
                Text(model.name(quiz.target))
                    .font(.system(size: 92, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: 190, height: 170)
                    .background(model.screen.palette.gradient, in: RoundedRectangle(cornerRadius: 40))
                    .shadow(color: model.screen.palette.end.opacity(0.4), radius: 16, y: 8)
            }
            HStack(spacing: 30) {
                Stat(title: "Đúng", value: "\(quiz.correct)")
                Stat(title: "Sai", value: "\(quiz.wrong)")
                Stat(title: "Chuỗi", value: "\(quiz.streak)")
                Stat(title: "Chính xác", value: percent(quiz.accuracy))
            }
            HStack(spacing: 20) {
                Toggle(L("Gợi ý vị trí"), isOn: $showHint)
                Toggle(L("Thêm phím đen"), isOn: $includeBlackKeys)
                Button(L("Làm lại")) { restart() }
            }
        }
        .onAppear { restart() }
        .onChange(of: includeBlackKeys) { restart() }
        .onPianoKey { played in
            let target = quiz.target
            let correct = quiz.answer(played.note)
            model.mark(played.note, correct: correct, expected: target)
            model.saveWeakness(quiz.weakness)
            if correct { model.count() }
        }
        .preference(key: TargetsKey.self, value: showHint ? targets : [:])
    }

    private func restart() { quiz = NoteQuiz(includeBlackKeys: includeBlackKeys, weakness: model.weakness) }

    /// Any octave is accepted, so outline every matching key on screen.
    private var targets: [Int: String] {
        let pitch = Note.pitchClass(quiz.target)
        return Dictionary(uniqueKeysWithValues: model.keyRange.filter { Note.pitchClass($0) == pitch }.map { ($0, "") })
    }
}

func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }

struct StaffView: View {
    @Environment(AppModel.self) private var model
    @State private var clef = Staff.Clef.treble
    @State private var target = 67
    @State private var correct = 0
    @State private var wrong = 0

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 24) {
                Companion(size: 130)
                staff.frame(width: 340, height: 220).card()
            }
            HStack(spacing: 30) {
                Stat(title: "Đúng", value: "\(correct)")
                Stat(title: "Sai", value: "\(wrong)")
                Picker(L("Khóa"), selection: $clef) {
                    Text(L("Khóa Sol")).tag(Staff.Clef.treble)
                    Text(L("Khóa Fa")).tag(Staff.Clef.bass)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 190)
            }
        }
        .onAppear { next() }
        .onChange(of: clef) { next() }
        .onPianoKey { played in
            let isRight = played.note == target
            model.mark(played.note, correct: isRight, expected: target)
            if isRight { correct += 1; model.count(); next() } else { wrong += 1 }
        }
    }

    private func next() {
        let notes = Staff.notes(clef)
        target = notes.filter { $0 != target }.randomElement() ?? notes[0]
        model.focus(on: notes)
    }

    private var staff: some View {
        let position = Staff.position(of: target, clef: clef)
        let isTreble = clef == .treble
        let tint = model.tint
        return Canvas { context, size in
            let gap = 20.0
            let bottom = size.height / 2 + 2 * gap
            func line(_ y: Double, from: Double, to: Double) {
                var path = Path()
                path.move(to: CGPoint(x: from, y: y))
                path.addLine(to: CGPoint(x: to, y: y))
                context.stroke(path, with: .color(.primary), lineWidth: 1.5)
            }
            for index in 0..<5 { line(bottom - Double(index) * gap, from: 0, to: size.width) }
            context.draw(Text(isTreble ? "𝄞" : "𝄢").font(.system(size: isTreble ? 92 : 72)), at: CGPoint(x: 45, y: size.height / 2))
            let x = size.width * 0.6
            // Ledger lines sit on even positions outside the staff.
            if position < 0 { for step in stride(from: -2, through: position, by: -2) { line(bottom - Double(step) * gap / 2, from: x - 20, to: x + 20) } }
            if position > 8 { for step in stride(from: 10, through: position, by: 2) { line(bottom - Double(step) * gap / 2, from: x - 20, to: x + 20) } }
            let y = bottom - Double(position) * gap / 2
            context.fill(Path(ellipseIn: CGRect(x: x - 13, y: y - 9, width: 26, height: 18)), with: .color(tint))
        }
    }
}

struct RhythmView: View {
    @Environment(AppModel.self) private var model
    @State private var pattern = Rhythm.patterns[0]
    @State private var level = 0
    @State private var phase = Phase.idle
    @State private var barStart = 0.0
    @State private var taps: [Double] = []
    @State private var result: Double?
    @State private var run: Task<Void, Never>?

    private enum Phase { case idle, listening, playing }

    var body: some View {
        VStack(spacing: 18) {
            Companion(size: 90)
            Heading(title: phase == .playing ? L("Đến lượt bạn") : phase == .listening ? L("Nghe") : L("Tiết tấu"),
                    detail: L("Nghe một ô nhịp, rồi gõ lại đúng nhịp bằng một phím bất kỳ."))
            HStack(spacing: 5) {
                ForEach(0..<16, id: \.self) { step in
                    RoundedRectangle(cornerRadius: 15)
                        .fill(pattern.contains(Double(step) / 4) ? model.tint : Color.primary.opacity(step % 4 == 0 ? 0.18 : 0.07))
                        .frame(width: 30, height: 58)
                }
            }
            .card()
            if let result {
                Text(result >= 0.99 ? L("Chính xác") : L("Khớp \(percent(result))")).font(.title2.bold())
                    .foregroundStyle(result >= 0.8 ? Color.green : Color.red)
            }
            HStack(spacing: 14) {
                MainButton(title: phase == .idle ? L("Bắt đầu") : L("Bắt đầu lại")) { start() }
                Button(L("Mẫu khác")) { level += 1; pattern = Rhythm.patterns[level % Rhythm.patterns.count]; result = nil }
            }
            Text(L("Tốc độ theo ô BPM trên thanh công cụ.")).foregroundStyle(.secondary)
        }
        .onPianoKey { played in
            if phase == .playing { taps.append((played.time - barStart - model.latencyMs / 1000) * model.bpm / 60) }
        }
        .onDisappear { run?.cancel() }
    }

    private func start() {
        run?.cancel()
        model.stopGroove()
        let beat = 60 / model.bpm
        let onsets = pattern
        taps = []
        result = nil
        phase = .listening
        // The played bar is timed from the same clock as key presses.
        let begin = AppModel.now + 0.3
        barStart = begin + 4 * beat
        let clicks = (0..<8).map { (time: Double($0) * beat, sound: 0) } + onsets.map { (time: $0 * beat, sound: 1) }
        run = Task {
            for item in clicks.sorted(by: { $0.time < $1.time }) {
                try? await Task.sleep(for: .seconds(max(begin + item.time - AppModel.now, 0)))
                guard !Task.isCancelled else { return }
                // Open for taps slightly before the bar so an early first note still counts.
                if item.time >= 3 * beat { phase = .playing }
                if item.sound == 0 {
                    model.click(accent: Int((item.time / beat).rounded()) % 4 == 0)
                } else {
                    model.play([RecordedNote(note: 72, velocity: 90, start: 0, duration: 0.12)], id: "rhythm")
                }
            }
            try? await Task.sleep(for: .seconds(max(barStart + 4 * beat - AppModel.now, 0)))
            guard !Task.isCancelled else { return }
            let accuracy = Rhythm.accuracy(taps: taps.filter { $0 > -0.5 }, onsets: onsets, tolerance: 0.2)
            result = accuracy
            phase = .idle
            if accuracy >= 0.99 { model.count() }
        }
    }
}

/// The steps on a grand staff, scrolling so the current step stays near the left.
struct StaffStrip: View {
    @Environment(AppModel.self) private var model
    let steps: [Step]
    let index: Int
    let collected: Set<Int>

    var body: some View {
        let tint = model.tint
        Canvas { context, size in
            let gap = 9.0
            let trebleBottom = 70.0
            let bassBottom = trebleBottom + 7 * gap
            let left = 52.0, spacing = 36.0
            func line(_ y: Double, from: Double, to: Double) {
                var path = Path()
                path.move(to: CGPoint(x: from, y: y))
                path.addLine(to: CGPoint(x: to, y: y))
                context.stroke(path, with: .color(.primary.opacity(0.7)), lineWidth: 1)
            }
            for bottom in [trebleBottom, bassBottom] {
                for number in 0..<5 { line(bottom - Double(number) * gap, from: 8, to: size.width - 8) }
            }
            context.draw(Text("𝄞").font(.system(size: 46)), at: CGPoint(x: 26, y: trebleBottom - 2 * gap + 2))
            context.draw(Text("𝄢").font(.system(size: 34)), at: CGPoint(x: 26, y: bassBottom - 2.5 * gap))

            let visible = max(Int((size.width - left - 10) / spacing), 1)
            let firstShown = min(max(index - 2, 0), max(steps.count - visible, 0))
            for column in 0..<visible {
                let stepIndex = firstShown + column
                guard steps.indices.contains(stepIndex) else { break }
                let x = left + 14 + Double(column) * spacing
                let isCurrent = stepIndex == index
                if isCurrent {
                    context.fill(Path(roundedRect: CGRect(x: x - 15, y: 4, width: 30, height: size.height - 8), cornerRadius: 10),
                                 with: .color(tint.opacity(0.14)))
                }
                for note in steps[stepIndex].notes {
                    let isTreble = note >= 60
                    let position = Staff.position(of: note, clef: isTreble ? .treble : .bass)
                    let bottom = isTreble ? trebleBottom : bassBottom
                    // Ledger lines sit on even positions outside the staff.
                    if position < 0 { for step in stride(from: -2, through: position, by: -2) { line(bottom - Double(step) * gap / 2, from: x - 11, to: x + 11) } }
                    if position > 8 { for step in stride(from: 10, through: position, by: 2) { line(bottom - Double(step) * gap / 2, from: x - 11, to: x + 11) } }
                    let y = bottom - Double(position) * gap / 2
                    let color: Color = stepIndex < index || (isCurrent && collected.contains(note)) ? .green
                        : isCurrent ? tint : .primary
                    context.fill(Path(ellipseIn: CGRect(x: x - 6.5, y: y - 4.5, width: 13, height: 9)), with: .color(color))
                    if Note.isBlack(note) {
                        context.draw(Text("♯").font(.system(size: 13, weight: .semibold)).foregroundStyle(color), at: CGPoint(x: x - 12, y: y))
                    }
                }
            }
        }
        .accessibilityLabel(L("Khuông nhạc"))
        .accessibilityValue(steps.indices.contains(index) ? steps[index].notes.map { model.name($0) }.joined(separator: ", ") : "")
    }
}
