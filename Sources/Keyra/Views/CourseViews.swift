import KeyraCore
import SwiftUI

/// The piano course: a map of lessons, each lesson's theory page, and the score player.
struct CourseView: View {
    @Environment(AppModel.self) private var model
    @State private var lessonID: String?
    @State private var pieceID: String?

    init() {
        // Development aid: `KEYRA_COURSE=course-3` or `course-3a` opens that page for snapshots.
        guard let page = Snapshots.coursePage else { return }
        if let lesson = Course.lessons.first(where: { $0.id == page || $0.pieces.contains { $0.id == page } }) {
            _lessonID = State(initialValue: lesson.id)
            if lesson.id != page { _pieceID = State(initialValue: page) }
        }
    }

    var body: some View {
        let lessons = Course.lessons
        Group {
            if let lesson = lessons.first(where: { $0.id == lessonID }) {
                if let piece = lesson.pieces.first(where: { $0.id == pieceID }) {
                    ScorePlayer(score: piece, back: { pieceID = nil }, next: next(after: piece, in: lessons))
                        .id(piece.id)
                } else {
                    CourseLessonView(lesson: lesson, back: { lessonID = nil }, open: { pieceID = $0.id })
                        .id(lesson.id)
                }
            } else {
                CourseMap(lessons: lessons) { lessonID = $0.id }
            }
        }
        .onChange(of: lessonID) { model.stopPlayback() }
        .onChange(of: pieceID) { model.stopPlayback() }
    }

    /// The following piece of the lesson, or the first of the next lesson once it is open.
    private func next(after piece: Score, in lessons: [CourseLesson]) -> (() -> Void)? {
        guard let lessonIndex = lessons.firstIndex(where: { $0.pieces.contains { $0.id == piece.id } }) else { return nil }
        let pieces = lessons[lessonIndex].pieces
        if let index = pieces.firstIndex(where: { $0.id == piece.id }), index + 1 < pieces.count {
            let following = pieces[index + 1]
            return { pieceID = following.id }
        }
        guard lessonIndex + 1 < lessons.count else { return nil }
        let following = lessons[lessonIndex + 1]
        return {
            guard Course.isOpen(lessonIndex + 1, lessons: lessons, stars: model.data.stars) else {
                pieceID = nil
                return
            }
            lessonID = following.id
            pieceID = following.pieces.first?.id
        }
    }
}

/// Little stars, filled up to `count`.
struct StarRow: View {
    let count: Int
    var total = 3
    var size = 14.0

    var body: some View {
        HStack(spacing: size * 0.2) {
            ForEach(0..<total, id: \.self) { index in
                Image(systemName: index < count ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(index < count ? Color(hex: 0xF7B500) : Color.secondary.opacity(0.5))
            }
        }
        .accessibilityElement()
        .accessibilityLabel(L("\(count)/\(total) sao"))
    }
}

// MARK: Map

private struct CourseMap: View {
    @Environment(AppModel.self) private var model
    let lessons: [CourseLesson]
    let open: (CourseLesson) -> Void

    var body: some View {
        let stars = model.data.stars
        let earned = lessons.flatMap(\.pieces).reduce(0) { $0 + (stars[$1.id] ?? 0) }
        let total = lessons.flatMap(\.pieces).count * 3
        let nextIndex = lessons.indices.last { Course.isOpen($0, lessons: lessons, stars: stars) } ?? 0
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HeroCard(palette: Screen.course.palette, artwork: .reading) {
                    Text(L("Khóa học piano")).font(.system(size: 34, weight: .bold, design: .rounded))
                    Text(L("Mỗi bài một ý mới: đọc nốt, đếm phách, rồi chơi bằng cả hai tay. Đọc lý thuyết, nghe mẫu, rồi tự chơi để nhận sao."))
                        .font(.title3.weight(.medium)).opacity(0.92).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 14) {
                        Button(L("Học bài \(nextIndex + 1)"), systemImage: "play.fill") { open(lessons[nextIndex]) }
                            .buttonStyle(PillButtonStyle(palette: Screen.course.palette, isInverted: true))
                        Label(L("\(earned)/\(total) sao"), systemImage: "star.fill").font(.headline)
                    }
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 14)], spacing: 14) {
                    ForEach(lessons.indices, id: \.self) { index in
                        card(lessons[index], isOpen: Course.isOpen(index, lessons: lessons, stars: stars), stars: stars)
                    }
                }
            }
            .padding(24)
        }
    }

    private func card(_ lesson: CourseLesson, isOpen: Bool, stars: [String: Int]) -> some View {
        let earned = lesson.pieces.reduce(0) { $0 + (stars[$1.id] ?? 0) }
        let palette = Screen.course.palette
        return Button { open(lesson) } label: {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    Circle().fill(isOpen ? AnyShapeStyle(palette.gradient) : AnyShapeStyle(Color.secondary.opacity(0.25)))
                    if isOpen {
                        Text("\(lesson.number)").font(.system(size: 22, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                    } else {
                        Image(systemName: "lock.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 48, height: 48)
                VStack(alignment: .leading, spacing: 5) {
                    Text(lesson.title).font(.headline).lineLimit(1)
                    Text(lesson.summary).font(.callout).foregroundStyle(.secondary).lineLimit(2, reservesSpace: true)
                    StarRow(count: earned, total: lesson.pieces.count * 3, size: 11)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.primary.opacity(0.06)))
            .opacity(isOpen ? 1 : 0.6)
        }
        .buttonStyle(CardButtonStyle())
        .disabled(!isOpen)
        .help(isOpen ? "" : L("Mỗi bài tập của bài trước cần ít nhất một sao."))
    }
}

// MARK: Lesson

private struct CourseLessonView: View {
    @Environment(AppModel.self) private var model
    let lesson: CourseLesson
    let back: () -> Void
    let open: (Score) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Button(L("Tất cả bài"), systemImage: "chevron.left", action: back)
                    Spacer()
                }
                HStack(alignment: .top, spacing: 18) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L("Bài \(lesson.number)")).font(.headline).foregroundStyle(Screen.course.palette.start)
                        Text(lesson.title).font(.system(size: 30, weight: .bold, design: .rounded))
                        ForEach(lesson.paragraphs, id: \.self) { paragraph in
                            Text(paragraph).font(.title3).fixedSize(horizontal: false, vertical: true)
                        }
                        Label { Text(lesson.tip).fixedSize(horizontal: false, vertical: true) } icon: {
                            Image(systemName: "lightbulb.fill").foregroundStyle(Draw.sun)
                        }
                        .font(.body.weight(.medium))
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Draw.sun.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                    visual.frame(width: 360)
                }
                Text(L("Bài tập")).font(.title2.bold())
                ForEach(lesson.pieces) { piece in row(piece) }
            }
            .padding(24)
        }
        .onAppear { model.focus(on: lesson.pieces.flatMap(\.pitches)) }
    }

    @ViewBuilder private var visual: some View {
        let id = "\(lesson.id)-example"
        let isPlaying = model.playingID == id
        VStack(spacing: 12) {
            switch lesson.visual {
            case let .hand(notes, fingers, hand):
                HandView(notes: notes, fingers: fingers, hand: hand).frame(height: 200)
            case let .score(score):
                ScoreView(score: score, noteNames: { [model] in model.name($0) }, palette: Screen.course.palette, isCompact: true)
            }
            Button(isPlaying ? L("Dừng") : L("Nghe ví dụ"), systemImage: isPlaying ? "stop.fill" : "speaker.wave.2.fill") {
                if isPlaying { model.stopPlayback() } else { model.play(example, id: id) }
            }
        }
        .card()
    }

    private var example: [RecordedNote] {
        switch lesson.visual {
        case let .hand(notes, _, _):
            notes.enumerated().map { RecordedNote(note: $0.element, velocity: 80, start: Double($0.offset) * 0.5, duration: 0.45) }
        case let .score(score):
            score.recorded(bpm: score.bpm)
        }
    }

    private func row(_ piece: Score) -> some View {
        let stars = model.data.stars[piece.id] ?? 0
        let listenID = "\(piece.id)-listen"
        let isPlaying = model.playingID == listenID
        return HStack(spacing: 14) {
            Image(systemName: "music.note.list")
                .font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Screen.course.palette.gradient, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 3) {
                Text(tr(piece.title)).font(.headline)
                Text(pieceDetail(piece)).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            StarRow(count: stars, size: 16)
            Button(isPlaying ? L("Dừng") : L("Nghe"), systemImage: isPlaying ? "stop.fill" : "speaker.wave.2.fill") {
                if isPlaying { model.stopPlayback() } else { model.play(piece.recorded(bpm: piece.bpm), id: listenID) }
            }
            Button(L("Tập"), systemImage: "play.fill") { open(piece) }
                .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
        }
        .card(padding: 12, radius: 18)
    }
}

/// Composer or source, and what the piece asks of the hands.
private func pieceDetail(_ piece: Score) -> String {
    let hands = piece.hasUpper && piece.hasLower ? L("Hai tay") : piece.hasLower ? L("Tay trái") : L("Tay phải")
    let parts = [piece.detail.isEmpty ? nil : tr(piece.detail), hands, "\(piece.beatsPerBar)/4", "\(Int(piece.bpm)) BPM"]
    return parts.compactMap { $0 }.joined(separator: " · ")
}

// MARK: Player

/// Plays a score from the course: waiting for each note, or in time with a metronome, then gives stars.
struct ScorePlayer: View {
    @Environment(AppModel.self) private var model
    let score: Score
    let back: () -> Void
    let next: (() -> Void)?

    @State private var mode = ScorePractice.Mode.wait
    @State private var hand = Hand.both
    @State private var tempo = 0.8
    @State private var metronome = true
    @State private var showsNames = false
    @State private var showsHints = true
    @State private var practice: ScorePractice
    @State private var phase = Phase.ready
    /// Time of beat 0 while playing in time or listening.
    @State private var begin = 0.0
    @State private var hintBeat = 0.0
    @State private var earned: Int?
    @State private var run: Task<Void, Never>?

    private enum Phase { case ready, counting, playing, done }

    init(score: Score, back: @escaping () -> Void, next: (() -> Void)?) {
        self.score = score
        self.back = back
        self.next = next
        _practice = State(initialValue: ScorePractice(score: score, hand: .both, mode: .wait))
        guard Snapshots.showsDemo else { return }
        // Halfway through in time, with a couple of slips, so the colours can be checked.
        var demo = ScorePractice(score: score, hand: .both, mode: .timed)
        for (index, target) in demo.targets.prefix(9).enumerated() {
            if index == 4 { continue }
            demo.press(target.pitch, atBeat: target.start + (index == 6 ? 0.25 : 0.02))
        }
        demo.expire(atBeat: (demo.targets[safe: 9]?.start ?? 0) - 0.01)
        _practice = State(initialValue: demo)
        _mode = State(initialValue: .timed)
        _phase = State(initialValue: .playing)
        _showsNames = State(initialValue: true)
        _hintBeat = State(initialValue: demo.targets[safe: 9]?.start ?? 0)
    }

    private var bpm: Double { score.bpm * tempo }
    private var secondsPerBeat: Double { 60 / bpm }
    private var listenID: String { "\(score.id)-demo" }
    private var accompanimentID: String { "\(score.id)-band" }
    private var isListening: Bool { model.playingID == listenID }
    private var isTimedRun: Bool { mode == .timed && (phase == .counting || phase == .playing) }
    private var hasTwoHands: Bool { score.hasUpper && score.hasLower }
    /// Stars only count when the whole piece is played, not one hand of it.
    private var countsForStars: Bool {
        hand == .both || (hand == .right && !score.hasLower) || (hand == .left && !score.hasUpper)
    }

    var body: some View {
        VStack(spacing: 12) {
            header
            ZStack {
                if isTimedRun || isListening, !Snapshots.showsDemo {
                    TimelineView(.animation) { timeline in
                        let beat = (timeline.date.timeIntervalSinceNow + AppModel.now - begin) / secondsPerBeat
                        sheet(cursor: beat, focus: max(beat, 0))
                    }
                } else if Snapshots.showsDemo {
                    sheet(cursor: hintBeat - 0.3, focus: hintBeat)
                } else {
                    sheet(cursor: nil, focus: practice.current.first?.start ?? 0)
                }
                if phase == .done, let earned { result(earned) }
            }
            .card(padding: 14)
            controls
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .onAppear { model.focus(on: score.pitches) }
        .onDisappear { stop() }
        .onChange(of: mode) { reset() }
        .onChange(of: hand) { reset() }
        .onPianoKey { played in press(played) }
        .preference(key: TargetsKey.self, value: showsHints && !isListening ? hints : [:])
    }

    // MARK: Parts

    private var header: some View {
        HStack(spacing: 14) {
            Button(L("Bài học"), systemImage: "chevron.left") { stop(); back() }
            Companion(size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(tr(score.title)).font(.system(size: 24, weight: .bold, design: .rounded)).lineLimit(1)
                Text(status).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(L("Cao nhất")).font(.caption).foregroundStyle(.secondary)
                StarRow(count: model.data.stars[score.id] ?? 0, size: 18)
            }
        }
    }

    private func sheet(cursor: Double?, focus: Double) -> some View {
        let model = model
        let names: ((Int) -> String)? = showsNames ? { model.name($0) } : nil
        return ScoreView(score: score, states: states, cursor: cursor, focus: focus,
                         noteNames: names, palette: Screen.course.palette)
    }

    private var controls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 14) {
                Button(isListening ? L("Dừng") : L("Nghe mẫu"), systemImage: isListening ? "stop.fill" : "speaker.wave.2.fill") { listen() }
                if isTimedRun {
                    Button(L("Dừng"), systemImage: "stop.fill") { reset() }
                        .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
                } else {
                    Button(mode == .timed ? L("Bắt đầu") : L("Chơi lại từ đầu"),
                           systemImage: mode == .timed ? "play.fill" : "arrow.counterclockwise") {
                        mode == .timed ? startTimed() : reset()
                    }
                    .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
                }
                Picker(L("Cách chơi"), selection: $mode) {
                    Text(L("Chờ từng nốt")).tag(ScorePractice.Mode.wait)
                    Text(L("Theo nhịp")).tag(ScorePractice.Mode.timed)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 230)
                if hasTwoHands {
                    Picker(L("Bạn chơi"), selection: $hand) { ForEach(Hand.allCases, id: \.self) { Text($0.title).tag($0) } }
                        .pickerStyle(.segmented).labelsHidden().frame(width: 270)
                }
            }
            HStack(spacing: 18) {
                HStack(spacing: 8) {
                    Image(systemName: "tortoise.fill").foregroundStyle(.secondary)
                    Slider(value: $tempo, in: 0.4...1.2, step: 0.05).frame(width: 150)
                    Image(systemName: "hare.fill").foregroundStyle(.secondary)
                    Text(L("\(Int((tempo * 100).rounded()))% · \(Int(bpm.rounded())) BPM")).monospacedDigit().frame(minWidth: 110, alignment: .leading)
                }
                .disabled(isTimedRun)
                Toggle(L("Máy đếm nhịp"), isOn: $metronome)
                Toggle(L("Gợi ý phím"), isOn: $showsHints)
                Toggle(L("Hiện tên nốt"), isOn: $showsNames)
            }
            .font(.callout)
        }
    }

    private func result(_ stars: Int) -> some View {
        VStack(spacing: 12) {
            StarRow(count: stars, size: 40)
            Text(resultTitle(stars)).font(.title2.bold())
            Text(resultDetail(stars)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            HStack(spacing: 12) {
                Button(L("Chơi lại"), systemImage: "arrow.counterclockwise") { mode == .timed ? startTimed() : reset() }
                if mode == .wait {
                    Button(L("Thử theo nhịp"), systemImage: "metronome") { mode = .timed }
                }
                if let next, stars > 0 {
                    Button(L("Bài tiếp theo"), systemImage: "arrow.right") { next() }
                        .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
                }
            }
        }
        .padding(24)
        .frame(maxWidth: 520)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .overlay { if stars > 0 { Confetti().allowsHitTesting(false) } }
    }

    private func resultTitle(_ stars: Int) -> String {
        switch stars {
        case 3: L("Tuyệt vời!")
        case 2: L("Rất tốt!")
        case 1: L("Xong rồi!")
        default: L("Gần được rồi, thử lại nhé")
        }
    }

    private func resultDetail(_ stars: Int) -> String {
        var lines: [String] = []
        if mode == .timed {
            lines.append(L("Đúng \(percent(practice.accuracy)) nốt, đúng nhịp \(percent(practice.timing)), \(practice.wrong) phím thừa."))
        } else if practice.wrong > 0 {
            lines.append(L("Nhấn nhầm \(practice.wrong) lần."))
        }
        if !countsForStars {
            lines.append(L("Tập một tay chưa tính sao. Chọn Cả hai tay để nhận sao."))
        } else if stars < 3 {
            lines.append(mode == .wait
                ? L("Chế độ Chờ cho một sao. Chơi Theo nhịp để có thêm sao.")
                : L("Ba sao cần chơi Theo nhịp ở tốc độ 100% và gần như không sai."))
        }
        return lines.joined(separator: "\n")
    }

    private var status: String {
        switch phase {
        case .counting: return L("Đếm vào… bắt đầu sau một ô nhịp")
        case .done: return L("Hoàn thành")
        case .ready where mode == .timed: return L("Nhấn Bắt đầu, nghe đếm một ô nhịp rồi chơi theo vạch")
        default:
            let done = practice.grades.count
            return L("\(done)/\(practice.targets.count) nốt") + (mode == .wait ? " · " + L("App chờ bạn nhấn đúng") : "")
        }
    }

    // MARK: State for the score and keyboard

    private var states: [Int: ScoreView.NoteState] {
        var result: [Int: ScoreView.NoteState] = [:]
        for (index, grade) in practice.grades { result[index] = grade == .missed ? .wrong : .right }
        for target in upcoming { result[target.index] = .next }
        return result
    }

    /// Notes to play next: the current beat in wait mode, the coming one in time.
    private var upcoming: [ScorePractice.Target] {
        if mode == .wait { return practice.current }
        guard phase != .done else { return [] }
        let open = practice.targets.filter { practice.grades[$0.index] == nil && $0.start >= hintBeat - ScorePractice.window }
        guard let first = open.first?.start, first - hintBeat <= 1.5 || phase == .ready else { return [] }
        return open.filter { $0.start == first }
    }

    private var hints: [Int: String] {
        var result: [Int: String] = [:]
        for target in upcoming { result[target.pitch] = score.notes[target.index].finger.map { "\($0)" } ?? "" }
        return result
    }

    // MARK: Actions

    private func press(_ played: PlayedNote) {
        switch (mode, phase) {
        case (.wait, .ready), (.wait, .playing):
            let expected = practice.current.first?.pitch
            let correct = practice.press(played.note)
            model.mark(played.note, correct: correct, expected: correct ? nil : expected)
            phase = .playing
            if practice.isFinished { finish() }
        case (.timed, .playing), (.timed, .counting):
            let beat = (played.time - model.latencyMs / 1000 - begin) / secondsPerBeat
            let grade = practice.press(played.note, atBeat: beat)
            model.mark(played.note, correct: grade != nil)
        default:
            break
        }
    }

    private func listen() {
        if isListening { model.stopPlayback(); return }
        // Listening keeps the progress of wait mode; a run in time stops.
        if isTimedRun || phase == .done { reset() }
        begin = AppModel.now
        model.play(score.recorded(bpm: bpm, hand: hand), id: listenID)
    }

    private func reset() {
        stop()
        practice = ScorePractice(score: score, hand: hand, mode: mode)
        phase = .ready
        earned = nil
        hintBeat = 0
    }

    private func stop() {
        run?.cancel()
        run = nil
        if model.playingID == accompanimentID || model.playingID == listenID { model.stopPlayback() }
    }

    private func startTimed() {
        reset()
        let spb = secondsPerBeat
        let countIn = score.beatsPerBar
        let band = score.accompaniment(bpm: bpm, for: hand)
        let length = score.length
        begin = AppModel.now + 0.3 + Double(countIn) * spb
        phase = .counting
        run = Task {
            // Quarter-beat steps: clicks on the beats, missed notes checked in between.
            var step = -countIn * 4
            while Double(step) / 4 <= length + ScorePractice.window + 0.05 {
                let beat = Double(step) / 4
                try? await Task.sleep(for: .seconds(max(begin + beat * spb - AppModel.now, 0)))
                guard !Task.isCancelled else { return }
                if step == 0 {
                    phase = .playing
                    if !band.isEmpty { model.play(band, id: accompanimentID) }
                }
                if step % 4 == 0, beat < length, beat < 0 || metronome {
                    let inBar = ((step / 4) % countIn + countIn) % countIn
                    model.click(accent: inBar == 0)
                }
                hintBeat = beat
                practice.expire(atBeat: beat)
                if practice.isFinished { break }
                step += 1
            }
            finish()
        }
    }

    private func finish() {
        let stars = practice.stars(tempo: tempo)
        earned = stars
        phase = .done
        run = nil
        guard countsForStars, stars > 0 else { return }
        model.saveStars(stars, for: score.id)
        model.complete(score.id)
    }
}
