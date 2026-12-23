import KeyraCore
import SwiftUI

/// What the course screen should open when asked from elsewhere.
enum CourseRequest: Equatable {
    case piece(String, bar: Int?)
    case lesson(String)
    case sightReading(lesson: Int)
}

/// A practice session being played through, step by step.
struct SessionRun: Equatable {
    static let countKey = "session"

    let steps: [SessionStep]
    let minutes: Int
    let started: Double
    var index = 0
    var stepStarted: Double
    /// Which exercise of a warm-up is open.
    var exercise = 0
    var isFinished = false

    var step: SessionStep? { steps.indices.contains(index) ? steps[index] : nil }
}

extension AppModel {
    func sessionPlan(minutes: Int) -> [SessionStep] {
        PracticeSession.plan(minutes: minutes, lessons: Course.lessons, drillLevels: Library.exerciseLevels, stars: data.stars,
                             journal: data.journal, completed: data.completed, songBests: data.songBests,
                             fallbackSong: Library.songs.first?.id ?? "twinkle")
    }

    func startSession(minutes: Int) {
        let steps = sessionPlan(minutes: minutes)
        guard !steps.isEmpty else { return }
        session = SessionRun(steps: steps, minutes: minutes, started: Self.now, stepStarted: Self.now)
        openSessionStep()
    }

    /// Goes to the screen and piece of the current step.
    func openSessionStep() {
        guard let run = session, let step = run.step else { return }
        switch step.activity {
        case let .warmUp(ids):
            let id = ids[min(run.exercise, ids.count - 1)]
            if let piece = Library.exercises.first(where: { $0.id == id }) { open(piece, on: .exercises) }
        case let .troubleBar(id, bar): openCourse(.piece(id, bar: bar))
        case let .piece(id): openCourse(.piece(id, bar: nil))
        case let .lesson(id): openCourse(.lesson(id))
        case let .sightReading(lesson): openCourse(.sightReading(lesson: lesson))
        case let .fallingNotes(id):
            UserDefaults.standard.set(id, forKey: "falling.song")
            screen = .fallingNotes
        }
    }

    /// The next exercise of a warm-up, or nil on the last one.
    var nextWarmUpExercise: Int? {
        guard let run = session, case let .warmUp(ids)? = run.step?.activity, run.exercise + 1 < ids.count else { return nil }
        return run.exercise + 1
    }

    func openNextExercise() {
        guard let next = nextWarmUpExercise else { return }
        session?.exercise = next
        openSessionStep()
    }

    func nextSessionStep() {
        guard var run = session else { return }
        if run.index + 1 >= run.steps.count {
            run.isFinished = true
            session = run
            countSession()
            celebrate(stars: 3)
            return
        }
        run.index += 1
        run.exercise = 0
        run.stepStarted = Self.now
        session = run
        openSessionStep()
    }

    func endSession() { session = nil }

    /// A short name for a step, as the session bar and the Today card show it.
    func describe(_ step: SessionStep) -> (title: String, detail: String, icon: String) {
        func pieceTitle(_ id: String) -> String {
            if let score = Course.scores[id] { return tr(score.title) }
            return Library.songs.first { $0.id == id }?.title ?? id
        }
        switch step.activity {
        case let .warmUp(ids):
            let names = ids.compactMap { id in Library.exercises.first { $0.id == id }?.title }
            return (L("Khởi động ngón"), names.joined(separator: " · "), "hand.raised.fill")
        case let .troubleBar(id, bar):
            let number = Course.scores[id]?.barNumber(bar) ?? bar + 1
            return (L("Sửa ô nhịp \(number)"), pieceTitle(id), "wrench.and.screwdriver.fill")
        case let .piece(id):
            return (L("Ôn bài cũ"), pieceTitle(id), "arrow.counterclockwise")
        case let .lesson(id):
            let lesson = Course.lessons.first { $0.id == id }
            return (L("Học bài mới"), lesson.map { L("Bài \($0.number): \($0.title)") } ?? "", "graduationcap.fill")
        case let .sightReading(lesson):
            return (L("Đọc nhạc nhanh"), L("Một bài mới đến bài \(lesson)"), "eye.fill")
        case let .fallingNotes(id):
            return (L("Chơi Nốt rơi"), pieceTitle(id), "gamecontroller.fill")
        }
    }
}

/// The strip above the screen during a session: which step, the time left for it, and the way on.
struct SessionBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let run = model.session, let step = run.step {
            let info = model.describe(step)
            HStack(spacing: 14) {
                Image(systemName: info.icon).font(.system(size: 18, weight: .semibold))
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.2), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Buổi tập · bước \(run.index + 1)/\(run.steps.count)")).font(.caption.bold()).opacity(0.85)
                    Text(info.title).font(.headline).lineLimit(1)
                    if !info.detail.isEmpty { Text(info.detail).font(.caption).lineLimit(1).opacity(0.85) }
                }
                Spacer(minLength: 8)
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    let left = Double(step.minutes * 60) - (AppModel.now - run.stepStarted)
                    HStack(spacing: 8) {
                        ZStack {
                            Circle().stroke(Color.white.opacity(0.25), lineWidth: 4)
                            Circle().trim(from: 0, to: min(max(1 - left / Double(step.minutes * 60), 0), 1))
                                .stroke(Color.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .frame(width: 26, height: 26)
                        Text(left > 0 ? clock(left) : L("Đủ giờ!")).font(.system(.headline, design: .rounded).monospacedDigit())
                            .frame(minWidth: 58, alignment: .leading)
                    }
                }
                if model.nextWarmUpExercise != nil {
                    Button(L("Bài sau"), systemImage: "forward.fill") { model.openNextExercise() }
                        .buttonStyle(SessionButtonStyle())
                }
                Button(L("Mở lại"), systemImage: "arrow.uturn.backward") { model.openSessionStep() }
                    .buttonStyle(SessionButtonStyle())
                    .help(L("Quay lại màn hình của bước này"))
                Button(run.index + 1 == run.steps.count ? L("Hoàn thành") : L("Bước tiếp"),
                       systemImage: run.index + 1 == run.steps.count ? "checkmark" : "arrow.right") { model.nextSessionStep() }
                    .buttonStyle(SessionButtonStyle(isStrong: true))
                Button { model.endSession() } label: { Image(systemName: "xmark").font(.system(size: 12, weight: .bold)) }
                    .buttonStyle(.plain)
                    .help(L("Dừng buổi tập"))
                    .accessibilityLabel(L("Dừng buổi tập"))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(Palette.violet.gradient, in: RoundedRectangle(cornerRadius: 18))
            .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
        }
    }

    private func clock(_ seconds: Double) -> String {
        let whole = Int(seconds.rounded(.up))
        return String(format: "%d:%02d", whole / 60, whole % 60)
    }
}

private struct SessionButtonStyle: ButtonStyle {
    var isStrong = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.bold())
            .labelStyle(.titleAndIcon)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .foregroundStyle(isStrong ? Palette.violet.start : .white)
            .background(isStrong ? Color.white : Color.white.opacity(0.2), in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Shown when the last step is done.
struct SessionDoneCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let run = model.session, run.isFinished {
            VStack(spacing: 14) {
                Image(systemName: "checkmark.seal.fill").font(.system(size: 54)).foregroundStyle(Palette.leaf.gradient)
                Text(L("Xong buổi tập!")).font(.system(size: 30, weight: .bold, design: .rounded))
                Text(L("\(Int(((AppModel.now - run.started) / 60).rounded())) phút · \(run.steps.count) bước"))
                    .font(.title3).foregroundStyle(.secondary)
                Label(L("\(model.data.streak()) ngày liên tiếp"), systemImage: "flame.fill").font(.headline).foregroundStyle(Palette.orange.start)
                Button(L("Đóng")) { model.endSession() }
                    .buttonStyle(PillButtonStyle(palette: .violet))
                    .keyboardShortcut(.defaultAction)
            }
            .padding(32)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26))
            .shadow(color: .black.opacity(0.2), radius: 20, y: 8)
            .overlay { Confetti().allowsHitTesting(false) }
        }
    }
}

/// The Today screen's session planner: pick a length, see the steps, start.
struct SessionCard: View {
    @Environment(AppModel.self) private var model
    @AppStorage("session.minutes") private var minutes = 20

    var body: some View {
        let steps = model.sessionPlan(minutes: minutes)
        let doneToday = model.data.day().counts[SessionRun.countKey] ?? 0
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Buổi tập hôm nay")).font(.title3.bold())
                    Text(doneToday > 0 ? L("Hôm nay đã xong \(doneToday) buổi") : L("App xếp sẵn các bước, bạn chỉ việc làm theo."))
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Picker(L("Thời gian"), selection: $minutes) {
                    ForEach(PracticeSession.lengths, id: \.self) { Text(L("\($0) phút")).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 220)
            }
            VStack(spacing: 6) {
                ForEach(steps) { step in
                    let info = model.describe(step)
                    HStack(spacing: 12) {
                        Image(systemName: info.icon).foregroundStyle(Palette.violet.start).frame(width: 24)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(info.title).font(.headline)
                            if !info.detail.isEmpty { Text(info.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                        }
                        Spacer()
                        Text(L("\(step.minutes) phút")).font(.callout.bold()).monospacedDigit().foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                }
            }
            if model.session == nil {
                Button(L("Bắt đầu buổi tập"), systemImage: "play.fill") { model.startSession(minutes: minutes) }
                    .buttonStyle(PillButtonStyle(palette: .violet))
            } else {
                Button(L("Tiếp tục buổi tập"), systemImage: "arrow.right") { model.openSessionStep() }
                    .buttonStyle(PillButtonStyle(palette: .violet))
            }
        }
        .card()
    }
}
