import KeyraCore
import SwiftUI

/// The piano course: a map of lessons, each lesson's theory page, and the score player.
struct CourseView: View {
    @Environment(AppModel.self) private var model
    @State private var lessonID: String?
    @State private var pieceID: String?
    @State private var showsNotebook = Snapshots.coursePage == "notebook"
    @State private var showsCertificate = Snapshots.coursePage == "certificate"
    /// A piece made up for sight-reading, while it is open.
    @State private var sight: Score?
    /// A bar to start practising on, when a piece is opened from today's suggestions.
    @State private var focusBar: Int?

    init() {
        // Development aid: `KEYRA_COURSE=course-3` or `course-3a` opens that page for snapshots,
        // `sight-12` a sight-reading piece for lesson 12.
        guard let page = Snapshots.coursePage else { return }
        if page.hasPrefix(SightReading.prefix), let lesson = Int(page.dropFirst(SightReading.prefix.count)) {
            _sight = State(initialValue: SightReading.make(lesson: lesson, seed: 1))
            return
        }
        if let lesson = Course.lessons.first(where: { $0.id == page || $0.pieces.contains { $0.id == page } }) {
            _lessonID = State(initialValue: lesson.id)
            if lesson.id != page { _pieceID = State(initialValue: page) }
        } else if page.hasPrefix(AppModel.importPrefix) {
            _pieceID = State(initialValue: page)
        }
    }

    var body: some View {
        let lessons = Course.lessons
        Group {
            if let sight {
                ScorePlayer(score: sight, back: { self.sight = nil }, next: { self.sight = Self.sightPiece(after: sight) })
                    .id(sight.id)
            } else if let pieceID, let piece = Course.scores[pieceID] ?? model.courseImports.first(where: { $0.id == pieceID }) {
                ScorePlayer(score: piece, back: { self.pieceID = nil; focusBar = nil }, next: next(after: piece, in: lessons), focusBar: focusBar)
                    .id("\(piece.id)-\(focusBar ?? -1)")
            } else if let lesson = lessons.first(where: { $0.id == lessonID }) {
                CourseLessonView(lesson: lesson, back: { lessonID = nil }, open: { pieceID = $0.id },
                                 sightRead: { sight = SightReading.make(lesson: lesson.number, seed: UInt64.random(in: 0...UInt64.max)) })
                    .id(lesson.id)
            } else {
                CourseMap(lessons: lessons, open: { lessonID = $0.id }, openPiece: { pieceID = $0.id },
                          showNotebook: { showsNotebook = true }, showCertificate: { showsCertificate = true },
                          review: { item in
                              switch item {
                              case let .nextLesson(id):
                                  lessonID = id
                              case let .troubleBar(id, bar):
                                  focusBar = bar
                                  lessonID = lessons.first { $0.pieces.contains { $0.id == id } }?.id
                                  pieceID = id
                              default:
                                  lessonID = lessons.first { $0.pieces.contains { $0.id == item.pieceID } }?.id
                                  pieceID = item.pieceID
                              }
                          })
            }
        }
        .sheet(isPresented: $showsCertificate) { CertificateView().environment(model) }
        .sheet(isPresented: $showsNotebook) {
            NotebookView { piece in
                lessonID = lessons.first { $0.pieces.contains { $0.id == piece.id } }?.id
                pieceID = piece.id
            }
            .environment(model)
        }
        .onAppear { followRequest() }
        .onChange(of: model.courseRequestID) { followRequest() }
        .onChange(of: lessonID) { model.stopPlayback() }
        .onChange(of: pieceID) { model.stopPlayback() }
        .onChange(of: sight?.id) { model.stopPlayback() }
    }

    /// Opens what another screen asked for, such as a step of a practice session.
    private func followRequest() {
        guard let request = model.takeCourseRequest() else { return }
        sight = nil
        switch request {
        case let .piece(id, bar):
            focusBar = bar
            lessonID = Course.lessons.first { $0.pieces.contains { $0.id == id } }?.id
            pieceID = id
        case let .lesson(id):
            pieceID = nil
            lessonID = id
        case let .sightReading(lesson):
            sight = SightReading.make(lesson: lesson, seed: UInt64.random(in: 0...UInt64.max))
        }
    }

    /// Another sight-reading piece at the same level.
    private static func sightPiece(after piece: Score) -> Score {
        let lesson = Int(piece.id.dropFirst(SightReading.prefix.count).prefix { $0.isNumber }) ?? 1
        return SightReading.make(lesson: lesson, seed: UInt64.random(in: 0...UInt64.max))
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
    let openPiece: (Score) -> Void
    let showNotebook: () -> Void
    let showCertificate: () -> Void
    let review: (CourseReview.Item) -> Void

    var body: some View {
        let stars = model.data.stars
        let today = CourseReview.today(lessons: lessons, stars: stars, journal: model.data.journal)
        let isFinished = CourseReview.isFinished(lessons: lessons, stars: stars)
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
                        Button(L("Sổ liên lạc"), systemImage: "book.closed.fill", action: showNotebook)
                            .buttonStyle(PillButtonStyle(palette: Screen.course.palette, isInverted: true))
                        if isFinished {
                            Button(L("Chứng nhận"), systemImage: "rosette", action: showCertificate)
                                .buttonStyle(PillButtonStyle(palette: Screen.course.palette, isInverted: true))
                        }
                        Label(L("\(earned)/\(total) sao"), systemImage: "star.fill").font(.headline)
                    }
                }
                if !today.isEmpty { suggestions(today) }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 14)], spacing: 14) {
                    ForEach(lessons.indices, id: \.self) { index in
                        card(lessons[index], isOpen: Course.isOpen(index, lessons: lessons, stars: stars), stars: stars)
                    }
                }
                imports
            }
            .padding(24)
        }
    }

    /// Today's suggestions from the notebook, side by side.
    private func suggestions(_ items: [CourseReview.Item]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Hôm nay nên tập")).font(.title2.bold())
            HStack(alignment: .top, spacing: 14) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    let (icon, title, detail) = describe(item)
                    Button { review(item) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Image(systemName: icon).font(.system(size: 20, weight: .bold)).foregroundStyle(Screen.course.palette.gradient)
                            Text(title).font(.headline).lineLimit(1)
                            Text(detail).font(.callout).foregroundStyle(.secondary).lineLimit(2, reservesSpace: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.background, in: RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.primary.opacity(0.06)))
                    }
                    .buttonStyle(CardButtonStyle())
                }
            }
        }
    }

    private func describe(_ item: CourseReview.Item) -> (String, String, String) {
        let piece = item.pieceID.flatMap { id in Course.scores[id] ?? model.courseImports.first { $0.id == id } }
        let title = piece.map { tr($0.title) } ?? ""
        switch item {
        case let .troubleBar(_, bar):
            return ("scope", title, L("Ô nhịp \(piece?.barNumber(bar) ?? bar + 1) hay sai. Tập riêng ô này vài lượt."))
        case let .revisit(_, days):
            return ("clock.arrow.circlepath", title, L("\(days) ngày chưa chơi lại. Ôn một lượt cho khỏi quên."))
        case let .polish(_, stars):
            return ("star.leadinghalf.filled", title, stars == 1 ? L("Đang có 1 sao. Thử Theo nhịp để có thêm sao.")
                                                                 : L("Đang có 2 sao. Chơi đủ tốc độ để có 3 sao."))
        case let .nextLesson(id):
            let lesson = lessons.first { $0.id == id }
            return ("arrow.right.circle.fill", L("Bài \(lesson?.number ?? 0): \(lesson?.title ?? "")"), L("Bài tiếp theo của bạn."))
        }
    }

    /// Scores brought in as MusicXML, always open.
    private var imports: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("Bản nhạc của bạn")).font(.title2.bold())
                Spacer()
                Button(L("Nhập MusicXML…"), systemImage: "square.and.arrow.down") { model.importScore() }
            }
            if model.courseImports.isEmpty {
                Text(L("Soạn bài trong MuseScore (miễn phí) hoặc tải bản nhạc MusicXML, rồi nhập vào đây để tập với đủ tính năng: khuông nhạc, nghe mẫu, theo nhịp, sao và sổ liên lạc. Bản nhạc chỉ nằm trên máy này."))
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(model.courseImports) { piece in
                HStack(spacing: 14) {
                    Image(systemName: "doc.richtext")
                        .font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Screen.course.palette.gradient, in: RoundedRectangle(cornerRadius: 11))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(piece.title.isEmpty ? L("Không tên") : piece.title).font(.headline)
                        Text(pieceDetail(piece)).font(.callout).foregroundStyle(.secondary)
                    }
                    Spacer()
                    StarRow(count: model.data.stars[piece.id] ?? 0, size: 15)
                    Button(L("Xóa"), systemImage: "trash") { model.removeImport(piece) }.labelStyle(.iconOnly)
                    Button(L("Tập"), systemImage: "play.fill") { openPiece(piece) }
                        .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
                }
                .card(padding: 12, radius: 16)
            }
        }
        .padding(.top, 8)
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
    let sightRead: () -> Void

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
                sightRow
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
                // Shrunk to fit the card so the whole example shows, clef included.
                let view = ScoreView(score: score, noteNames: { [model] in model.name($0) }, palette: Screen.course.palette, isCompact: true)
                let scale = min(1, 324 / view.width)
                view.frame(width: view.width, height: view.height)
                    .scaleEffect(scale, anchor: .topLeading)
                    .frame(width: view.width * scale, height: view.height * scale, alignment: .topLeading)
                    .frame(maxWidth: .infinity)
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

    /// A new piece each time, made from what has been learnt so far.
    private var sightRow: some View {
        HStack(spacing: 14) {
            Image(systemName: "eye.fill")
                .font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Palette.sky.gradient, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 3) {
                Text(L("Đọc nhạc nhanh")).font(.headline)
                Text(L("Mỗi lần một bài mới chỉ dùng những gì bạn đã học. Nhìn qua một lượt rồi chơi luôn."))
                    .font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            Button(L("Thử"), systemImage: "sparkles", action: sightRead)
                .buttonStyle(PillButtonStyle(palette: .sky))
        }
        .card(padding: 12, radius: 18)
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
    let parts = [piece.detail.isEmpty ? nil : tr(piece.detail), hands, "\(piece.meter.top)/\(piece.meter.bottom)", "\(Int(piece.bpm)) BPM"]
    return parts.compactMap { $0 }.joined(separator: " · ")
}

// MARK: Player

/// Plays a score from the course: waiting for each note, in time with a metronome, or as a performance,
/// for the whole piece or a few bars, then gives stars and writes in the notebook.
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
    /// Comping pieces: show only the chord symbols for the left hand.
    @AppStorage("score.chordsOnly") private var chordsOnly = false
    @State private var showsHints = true
    @State private var firstBar = 0
    @State private var lastBar: Int
    @State private var loops = false
    @State private var showsJournal = false
    @State private var practice: ScorePractice
    @State private var phase = Phase.ready
    /// Time of beat 0 while playing in time or listening.
    @State private var begin = 0.0
    @State private var hintBeat = 0.0
    @State private var earned: Int?
    @State private var run: Task<Void, Never>?
    /// What was played in the last run in time, to listen back to.
    @State private var lastTake: [RecordedNote] = []
    /// The last run in time, note by note, for the result card and the review sheet.
    @State private var review: RunReview?
    @State private var showsReview = false

    private enum Phase { case ready, counting, playing, done }

    init(score: Score, back: @escaping () -> Void, next: (() -> Void)?, focusBar: Int? = nil) {
        self.score = score
        self.back = back
        self.next = next
        _lastBar = State(initialValue: max(score.bars - 1, 0))
        if let bar = focusBar, bar < score.bars {
            // Straight to a trouble spot, with a bar of run-up, over and over.
            _firstBar = State(initialValue: max(bar - 1, 0))
            _lastBar = State(initialValue: bar)
            _loops = State(initialValue: true)
        }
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
    private var takeID: String { "\(score.id)-take" }
    private var isListening: Bool { model.playingID == listenID }
    private var isRunning: Bool { mode.isTimed && (phase == .counting || phase == .playing) }
    /// The performance keeps its secrets until the end.
    private var isHelping: Bool { !(mode == .perform && phase != .done) }
    private var hasTwoHands: Bool { score.hasUpper && score.hasLower }
    private var sectionStart: Double { score.barLines[safe: firstBar] ?? 0 }
    private var sectionEnd: Double { score.barLines[safe: lastBar + 1] ?? score.length }
    private var isWhole: Bool { firstBar == 0 && lastBar >= score.bars - 1 }
    /// Stars only count for the whole piece with every hand it needs.
    private var countsForStars: Bool {
        isWhole && (hand == .both || (hand == .right && !score.hasLower) || (hand == .left && !score.hasUpper))
    }
    private var log: PieceLog? { model.data.journal[score.id] }
    /// Sight-reading pieces are played once and forgotten: no stars, no notebook.
    private var isSight: Bool { score.id.hasPrefix(SightReading.prefix) }

    var body: some View {
        VStack(spacing: 12) {
            header
            ZStack {
                if isRunning || isListening, !Snapshots.showsDemo {
                    TimelineView(.animation) { timeline in
                        let beat = (timeline.date.timeIntervalSinceNow + AppModel.now - begin) / secondsPerBeat
                        sheet(cursor: beat, focus: max(beat, sectionStart))
                    }
                } else if Snapshots.showsDemo {
                    sheet(cursor: hintBeat - 0.3, focus: hintBeat)
                } else {
                    sheet(cursor: nil, focus: practice.current.first?.start ?? sectionStart)
                }
                if phase == .done, let earned { result(earned) }
            }
            .card(padding: 14)
            controls
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .onAppear { model.focus(on: score.pitches); if !isSight { model.openSoundPiece(score.id) } }
        .onDisappear { stop(); model.closeSoundPiece(score.id) }
        .onChange(of: mode) { reset() }
        .onChange(of: hand) { reset() }
        .onChange(of: firstBar) { if lastBar < firstBar { lastBar = firstBar }; reset() }
        .onChange(of: lastBar) { if firstBar > lastBar { firstBar = lastBar }; reset() }
        .onPianoKey { played in press(played) }
        .preference(key: TargetsKey.self, value: showsHints && isHelping && !isListening ? hints : [:])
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
            if isSight, let next {
                Button(L("Bài khác"), systemImage: "sparkles") { next() }
            }
            if !isSight { journalAndStars }
        }
    }

    private var journalAndStars: some View {
        HStack(spacing: 14) {
            Button(L("Sổ liên lạc"), systemImage: "book.closed") { showsJournal.toggle() }
                .popover(isPresented: $showsJournal, arrowEdge: .bottom) {
                    JournalPage(score: score, log: log) { bar in
                        // Practise the bar with one bar of run-up, when there is one.
                        firstBar = max(bar - 1, 0)
                        lastBar = bar
                        loops = true
                        showsJournal = false
                    }
                    .frame(width: 460)
                    .padding(18)
                }
            VStack(alignment: .trailing, spacing: 4) {
                Text(L("Cao nhất")).font(.caption).foregroundStyle(.secondary)
                StarRow(count: model.data.stars[score.id] ?? 0, size: 18)
            }
        }
    }

    private func sheet(cursor: Double?, focus: Double) -> some View {
        let model = model
        let names: ((Int) -> String)? = showsNames && isHelping ? { model.name($0) } : nil
        let trouble = phase == .ready || phase == .done ? Set(log?.troubleBars ?? []) : []
        return ScoreView(score: score, states: isHelping ? states : [:], cursor: cursor, focus: focus,
                         noteNames: names, palette: Screen.course.palette, marked: trouble, section: firstBar...lastBar,
                         fadesLower: score.comping && chordsOnly)
    }

    private var controls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 14) {
                Button(isListening ? L("Dừng") : L("Nghe mẫu"), systemImage: isListening ? "stop.fill" : "speaker.wave.2.fill") { listen() }
                if isRunning {
                    Button(L("Dừng"), systemImage: "stop.fill") { reset() }
                        .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
                } else {
                    Button(mode.isTimed ? L("Bắt đầu") : L("Chơi lại từ đầu"),
                           systemImage: mode.isTimed ? "play.fill" : "arrow.counterclockwise") {
                        mode.isTimed ? startTimed() : reset()
                    }
                    .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
                }
                Picker(L("Cách chơi"), selection: $mode) {
                    Text(L("Chờ từng nốt")).tag(ScorePractice.Mode.wait)
                    Text(L("Theo nhịp")).tag(ScorePractice.Mode.timed)
                    Text(L("Biểu diễn")).tag(ScorePractice.Mode.perform)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 320)
                .help(L("Biểu diễn: chơi một lèo như trên sân khấu, không gợi ý, chấm điểm ở cuối bài."))
                if hasTwoHands {
                    Picker(L("Bạn chơi"), selection: $hand) { ForEach(Hand.allCases, id: \.self) { Text($0.title).tag($0) } }
                        .pickerStyle(.segmented).labelsHidden().frame(width: 270)
                }
            }
            HStack(spacing: 18) {
                HStack(spacing: 8) {
                    Image(systemName: "tortoise.fill").foregroundStyle(.secondary)
                    Slider(value: $tempo, in: 0.4...1.2, step: 0.05).frame(width: 130)
                    Image(systemName: "hare.fill").foregroundStyle(.secondary)
                    Text(L("\(Int((tempo * 100).rounded()))% · \(Int(bpm.rounded())) BPM")).monospacedDigit().frame(minWidth: 105, alignment: .leading)
                }
                .disabled(isRunning)
                if score.bars > 1 {
                    HStack(spacing: 6) {
                        Stepper(L("Ô nhịp \(score.barNumber(firstBar))"), value: $firstBar, in: 0...max(score.bars - 1, 0))
                        Stepper(L("đến \(score.barNumber(lastBar))"), value: $lastBar, in: 0...max(score.bars - 1, 0))
                        if !isWhole {
                            Button(L("Cả bài")) { firstBar = 0; lastBar = max(score.bars - 1, 0) }
                        }
                    }
                    .disabled(isRunning)
                    Toggle(L("Lặp lại"), isOn: $loops)
                }
                Toggle(L("Máy đếm nhịp"), isOn: $metronome)
                Toggle(L("Gợi ý phím"), isOn: $showsHints)
                Toggle(L("Hiện tên nốt"), isOn: $showsNames)
                if score.comping {
                    Toggle(L("Tay trái chỉ nhìn hợp âm"), isOn: $chordsOnly)
                        .help(L("Làm mờ nốt tay trái. Bạn được chơi bất kỳ nốt nào của hợp âm, miễn là đúng nhịp."))
                }
            }
            .font(.callout)
        }
    }

    private func result(_ stars: Int) -> some View {
        VStack(spacing: 12) {
            if countsForStars, !isSight { StarRow(count: stars, size: 40) }
            Text(resultTitle(stars)).font(.title2.bold())
            Text(resultDetail(stars)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if let review {
                // This run first, then what the notebook has seen over several runs.
                if let dynamics = review.dynamics(in: score) {
                    Label(L("Sắc thái to nhỏ: \(percent(dynamics))"), systemImage: "speaker.wave.2.fill")
                        .font(.callout.bold()).foregroundStyle(Palette.orange.start)
                }
                ForEach(Array(review.advice.prefix(2).enumerated()), id: \.offset) { _, advice in
                    Label(reviewAdviceText(advice, score: score), systemImage: reviewAdviceIcon(advice))
                        .font(.callout.weight(.medium))
                }
            }
            ForEach(Array((log?.advice ?? []).prefix(review == nil ? 2 : 1).enumerated()), id: \.offset) { _, advice in
                Label(adviceText(advice, score: score), systemImage: adviceIcon(advice))
                    .font(.callout.weight(.medium))
            }
            if loops {
                Text(L("Lặp lại sau giây lát…")).font(.callout).foregroundStyle(.secondary)
            }
            HStack(spacing: 12) {
                if !lastTake.isEmpty {
                    let isPlaying = model.playingID == takeID
                    Button(isPlaying ? L("Dừng") : L("Nghe lại bạn chơi"), systemImage: isPlaying ? "stop.fill" : "ear") {
                        if isPlaying { model.stopPlayback() } else { model.play(lastTake, id: takeID) }
                    }
                    .help(L("Nghe lại đúng những gì bạn vừa chơi, như một bản thu âm."))
                }
                if review != nil {
                    Button(L("Xem lại lượt chơi"), systemImage: "chart.bar.xaxis") { showsReview = true }
                        .help(L("So từng nốt bạn chơi với bản nhạc: sớm hay trễ, mạnh hay nhẹ."))
                }
                Button(L("Chơi lại"), systemImage: "arrow.counterclockwise") { mode.isTimed ? startTimed() : reset() }
                if mode == .wait {
                    Button(L("Thử theo nhịp"), systemImage: "metronome") { mode = .timed }
                }
                if isSight, let next {
                    Button(L("Bài khác"), systemImage: "sparkles") { next() }
                        .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
                } else if let next, stars > 0, countsForStars {
                    Button(L("Bài tiếp theo"), systemImage: "arrow.right") { next() }
                        .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
                }
            }
        }
        .padding(24)
        .frame(maxWidth: 520)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .overlay { if stars > 0, countsForStars { Confetti().allowsHitTesting(false) } }
        .sheet(isPresented: $showsReview) {
            if let review { RunReviewView(score: score, review: review).environment(model) }
        }
    }

    private func resultTitle(_ stars: Int) -> String {
        guard countsForStars else { return practice.accuracy >= 0.9 || !mode.isTimed ? L("Xong đoạn này!") : L("Gần được rồi, thử lại nhé") }
        switch stars {
        case 3: return L("Tuyệt vời!")
        case 2: return L("Rất tốt!")
        case 1: return L("Xong rồi!")
        default: return L("Gần được rồi, thử lại nhé")
        }
    }

    private func resultDetail(_ stars: Int) -> String {
        var lines: [String] = []
        if mode.isTimed {
            lines.append(L("Đúng \(percent(practice.accuracy)) nốt, đúng nhịp \(percent(practice.timing)), \(practice.wrong) phím thừa."))
        } else if practice.wrong > 0 {
            lines.append(L("Nhấn nhầm \(practice.wrong) lần."))
        }
        if isSight {
            lines.append(L("Bài đọc nhanh không tính sao. Bấm Bài khác để đọc tiếp."))
            return lines.joined(separator: "\n")
        }
        if !isWhole {
            lines.append(L("Tập theo đoạn chưa tính sao. Chơi cả bài để nhận sao."))
        } else if !countsForStars {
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
        case .ready where mode == .perform: return L("Biểu diễn: không gợi ý, chấm điểm ở cuối bài")
        case .ready where mode.isTimed: return L("Nhấn Bắt đầu, nghe đếm một ô nhịp rồi chơi theo vạch")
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
            let beat = practice.current.first?.start
            let expected = practice.current.first?.pitch
            let correct = practice.press(played.note)
            model.mark(played.note, correct: correct, expected: correct ? nil : expected)
            phase = .playing
            // A finished beat lets the app play its part up to the next one, like a patient teacher.
            if correct, let beat, practice.current.first?.start != beat {
                let until = practice.current.first?.start ?? sectionEnd
                model.layer(score.accompaniment(bpm: bpm, for: hand, from: beat, to: until))
            }
            if practice.isFinished { finish() }
        case (.timed, .playing), (.timed, .counting), (.perform, .playing), (.perform, .counting):
            let beat = (played.time - model.latencyMs / 1000 - begin) / secondsPerBeat
            let grade = practice.press(played.note, atBeat: beat)
            if isHelping { model.mark(played.note, correct: grade != nil) }
        default:
            break
        }
    }

    private func listen() {
        if isListening { model.stopPlayback(); return }
        // Listening keeps the progress of wait mode; a run in time stops.
        if isRunning || phase == .done { reset() }
        begin = AppModel.now - sectionStart * secondsPerBeat
        model.play(score.recorded(bpm: bpm, hand: hand, from: sectionStart, to: sectionEnd), id: listenID)
    }

    private func reset() {
        stop()
        practice = ScorePractice(score: score, hand: hand, mode: mode, from: sectionStart, to: sectionEnd)
        phase = .ready
        earned = nil
        review = nil
        hintBeat = sectionStart
    }

    private func stop() {
        // A run stopped halfway is not kept.
        if run != nil, mode.isTimed { _ = model.finishTake() }
        run?.cancel()
        run = nil
        if [accompanimentID, listenID, takeID].contains(model.playingID) { model.stopPlayback() }
    }

    private func startTimed() {
        reset()
        let spb = secondsPerBeat
        let countIn = score.beatsPerBar
        let from = sectionStart, to = sectionEnd
        let band = score.accompaniment(bpm: bpm, for: hand, from: from, to: to)
        begin = AppModel.now + 0.3 + (Double(countIn) - from) * spb
        lastTake = []
        model.startTake(at: begin + from * spb)
        phase = .counting
        run = Task {
            // Quarter-beat steps: clicks on the beats, missed notes checked in between.
            let first = Int((from * 4).rounded())
            var step = first - Int((countIn * 4).rounded())
            while Double(step) / 4 <= to + ScorePractice.window + 0.05 {
                let beat = Double(step) / 4
                try? await Task.sleep(for: .seconds(max(begin + beat * spb - AppModel.now, 0)))
                guard !Task.isCancelled else { return }
                if step == first {
                    phase = .playing
                    if !band.isEmpty { model.play(band, id: accompanimentID) }
                }
                // Clicks on each felt beat: quarters, or dotted quarters in 6/8.
                if score.isPulse(beat), beat < to, beat < from || metronome {
                    model.click(accent: score.isDownbeat(beat))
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
        var thisReview: RunReview?
        if mode.isTimed {
            lastTake = model.finishTake()
            if !lastTake.isEmpty {
                thisReview = RunReview(score: score, hand: hand, from: sectionStart, to: sectionEnd, played: lastTake,
                                       secondsPerBeat: secondsPerBeat, latency: model.latencyMs / 1000)
                review = thisReview
            }
        }
        let stars = countsForStars ? practice.stars(tempo: tempo) : 0
        // The cat cheers for stars, or for a clean run when stars are not counted.
        model.celebrate(stars: countsForStars && !isSight ? stars : practice.accuracy >= 0.95 ? 3 : practice.accuracy >= 0.8 ? 2 : 0)
        earned = stars
        phase = .done
        run = nil
        if !isSight { model.log(practice, score: score, tempo: tempo, hand: hand, isSection: !isWhole, stars: stars, review: thisReview) }
        if stars > 0, !isSight {
            model.saveStars(stars, for: score.id)
            model.complete(score.id)
        }
        if loops {
            run = Task {
                try? await Task.sleep(for: .seconds(1.8))
                guard !Task.isCancelled else { return }
                mode.isTimed ? startTimed() : reset()
            }
        }
    }
}

// MARK: Notebook

func adviceText(_ advice: PieceLog.Advice, score: Score) -> String {
    switch advice {
    case let .troubleBar(bar, mistakes): L("Ô nhịp \(score.barNumber(bar)) hay sai (\(mistakes) lỗi gần đây). Tập riêng ô này thật chậm.")
    case let .rushes(bar): L("Bạn hay vội, nhất là ở ô nhịp \(score.barNumber(bar)). Nghe tiếng gõ và chờ đúng phách.")
    case let .drags(bar): L("Bạn hay chậm nhịp, nhất là ở ô nhịp \(score.barNumber(bar)). Nhìn trước nốt tiếp theo.")
    case let .improving(from, to): L("Tiến bộ rõ: từ \(percent(from)) lên \(percent(to)) nốt đúng.")
    case .steady: L("Chơi chắc và đều. Thử tăng tốc độ nhé!")
    }
}

func adviceIcon(_ advice: PieceLog.Advice) -> String {
    switch advice {
    case .troubleBar: "exclamationmark.triangle.fill"
    case .rushes: "hare.fill"
    case .drags: "tortoise.fill"
    case .improving: "chart.line.uptrend.xyaxis"
    case .steady: "checkmark.seal.fill"
    }
}
