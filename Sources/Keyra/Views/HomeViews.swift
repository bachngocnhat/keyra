import KeyraCore
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model

    /// A balanced session of about 15 minutes.
    private var plan: [(title: String, screen: Screen, goal: Int)] {
        let game = Screen.sections[3].screens[Calendar.current.component(.day, from: Date()) % 6]
        return [(L("Khởi động: tìm đúng 15 nốt"), .findNote, 15), (L("Luyện ngón: 2 bài"), .exercises, 2),
                (L("Hợp âm: bấm đúng 5 lần"), .chords, 5), (L("Game: 1 lượt \(game.title)"), game, 1)]
    }

    var body: some View {
        let day = model.data.day()
        let next = Milestone.all.first { !$0.isDone(model.data) }
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HeroCard(palette: .violet, artwork: .hero) {
                    Text(greeting).font(.system(size: 38, weight: .bold, design: .rounded))
                    Text(hint).font(.title3)
                    if let next {
                        Button(L("Học tiếp: \(next.title)")) { model.screen = next.screen }
                            .buttonStyle(PillButtonStyle(palette: .violet, isInverted: true))
                    }
                }
                if !model.hasMIDI { ConnectCard() }
                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 12) {
                        ZStack {
                            ProgressRing(value: day.seconds / 900, palette: .orange, width: 14)
                            VStack(spacing: 0) {
                                Text("\(Int(day.seconds / 60))").font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit()
                                Text(L("/ 15 phút")).foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 150, height: 150)
                        Label(L("\(model.data.streak()) ngày liên tiếp"), systemImage: "flame.fill").font(.headline).foregroundStyle(Palette.orange.start)
                        weekDots
                        Text(L("Cấp \(model.data.level), \(model.data.experience) điểm")).foregroundStyle(.secondary)
                    }
                    .frame(width: 190)
                    .card()
                    VStack(spacing: 10) {
                        ForEach(plan, id: \.title) { row($0, count: day.counts[$0.screen.rawValue] ?? 0) }
                        if !reviews.isEmpty { reviewCard }
                    }
                }
                Text(L("Chơi mà học")).font(.system(size: 24, weight: .bold, design: .rounded))
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 16)], spacing: 16) {
                    ForEach(Screen.sections[3].screens) { game in
                        Button { model.screen = game } label: {
                            VStack(alignment: .leading, spacing: 0) {
                                ArtworkView(artwork: game.artwork)
                                    .frame(height: 140)
                                    .frame(maxWidth: .infinity)
                                    .background(game == .shooter || game == .fireflies ? Palette(start: Color(hex: 0x1C1838), end: Color(hex: 0x4A3488)).gradient
                                                : game == .chordTower || game == .scaleRace || game == .mountain ? Palette(start: Color(hex: 0x4AA3E8), end: Color(hex: 0x3B7FD4)).gradient
                                                : game.palette.gradient)
                                HStack {
                                    Text(game.title).font(.headline)
                                    Spacer()
                                    Label("\(model.data.scores[game.rawValue] ?? 0)", systemImage: "crown.fill").foregroundStyle(.secondary)
                                }
                                .padding(14)
                            }
                            .background(.background)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                            .shadow(color: .black.opacity(0.1), radius: 10, y: 4)
                        }
                        .buttonStyle(CardButtonStyle())
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 1040)
            .frame(maxWidth: .infinity)
        }
    }

    /// Finished songs and exercises that are due to be played again, at most three.
    private var reviews: [(piece: Piece, screen: Screen)] {
        let known = Library.songs.map { ($0, Screen.songs) } + Library.exercises.map { ($0, Screen.exercises) }
        let byID = Dictionary(known.map { ($0.0.id, $0) }) { first, _ in first }
        return model.data.dueReviews().compactMap { byID[$0] }.prefix(3).map { (piece: $0.0, screen: $0.1) }
    }

    private var reviewCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(L("Ôn lại hôm nay"), systemImage: "arrow.counterclockwise.circle.fill").font(.headline)
            Text(L("Chơi lại bài cũ để không quên. Mỗi lần ôn xong, lần ôn sau sẽ cách xa hơn.")).font(.callout).foregroundStyle(.secondary)
            ForEach(reviews, id: \.piece.id) { item in
                Button { model.open(item.piece, on: item.screen) } label: {
                    HStack {
                        IconTile(screen: item.screen, size: 28)
                        Text(item.piece.title)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .card(padding: 12, radius: 18)
    }

    private func row(_ item: (title: String, screen: Screen, goal: Int), count: Int) -> some View {
        Button { model.screen = item.screen } label: {
            HStack(spacing: 14) {
                IconTile(screen: item.screen, size: 36)
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title).font(.headline)
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(item.screen.palette.start.opacity(0.15))
                            Capsule().fill(item.screen.palette.gradient).frame(width: geometry.size.width * min(Double(count) / Double(item.goal), 1))
                        }
                    }
                    .frame(height: 7)
                }
                if count >= item.goal {
                    Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color.green)
                } else {
                    Text("\(count)/\(item.goal)").monospacedDigit().foregroundStyle(.secondary)
                }
            }
            .card(padding: 12, radius: 18)
        }
        .buttonStyle(CardButtonStyle())
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<11: L("Chào buổi sáng")
        case 11..<14: L("Chào buổi trưa")
        case 14..<18: L("Chào buổi chiều")
        default: L("Chào buổi tối")
        }
    }

    /// The last seven days, today on the right.
    private var weekDots: some View {
        HStack(spacing: 6) {
            ForEach((0..<7).reversed(), id: \.self) { offset in
                let date = Calendar.current.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
                Circle()
                    .fill(model.data.day(date).seconds > 0 ? Palette.orange.start : Color.primary.opacity(0.12))
                    .frame(width: 13, height: 13)
            }
        }
        .accessibilityHidden(true)
    }

    private var hint: String {
        let weak = model.data.weakness.filter { $0.value > 0 }
            .sorted { ($1.value, $0.key) < ($0.value, $1.key) }.prefix(3).map { model.name($0.key) }
        return weak.isEmpty ? L("Bốn việc nhỏ, khoảng 15 phút.") : L("Nốt cần ôn thêm: \(weak.joined(separator: ", "))")
    }
}

/// The learning path as a winding trail.
struct RoadmapView: View {
    @Environment(AppModel.self) private var model
    private static let spacing = 118.0

    private static func point(_ index: Int, width: Double) -> CGPoint {
        CGPoint(x: width / 2 + sin(Double(index) * 0.95) * min(width * 0.2, 170), y: 70 + Double(index) * spacing)
    }

    /// The trail from the first stop to `end`, bending smoothly between stops.
    private static func trail(to end: Int, width: Double) -> Path {
        var path = Path()
        path.move(to: point(0, width: width))
        guard end > 0 else { return path }
        for index in 1...end {
            let from = point(index - 1, width: width), to = point(index, width: width)
            path.addCurve(to: to, control1: CGPoint(x: from.x, y: from.y + spacing / 2), control2: CGPoint(x: to.x, y: to.y - spacing / 2))
        }
        return path
    }

    var body: some View {
        let next = Milestone.all.first { !$0.isDone(model.data) }?.id
        let reached = next ?? Milestone.all.count - 1
        GeometryReader { geometry in
            let width = geometry.size.width
            ScrollView {
                ZStack {
                    Canvas { context, _ in
                        let whole = Self.trail(to: Milestone.all.count - 1, width: width)
                        context.stroke(whole, with: .color(.primary.opacity(0.1)), style: StrokeStyle(lineWidth: 26, lineCap: .round))
                        context.stroke(Self.trail(to: reached, width: width), with: .color(Draw.sun), style: StrokeStyle(lineWidth: 26, lineCap: .round))
                        context.stroke(whole, with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [3, 13]))
                    }
                    ForEach(Milestone.all) { item in
                        stop(item, isNext: item.id == next, width: width)
                    }
                }
                .frame(height: 140 + Double(Milestone.all.count - 1) * Self.spacing)
            }
        }
    }

    @ViewBuilder private func stop(_ item: Milestone, isNext: Bool, width: Double) -> some View {
        let point = Self.point(item.id, width: width)
        let done = item.isDone(model.data)
        // Labels go on whichever side has more room.
        let side = point.x > width / 2 ? -1.0 : 1.0
        Button { model.screen = item.screen } label: {
            ZStack {
                Circle().fill(done ? Palette(start: Color(hex: 0x2FA36B), end: Color(hex: 0x1D8A72)).gradient : item.screen.palette.gradient)
                Circle().stroke(Color.white, lineWidth: 5)
                Image(systemName: done ? "checkmark" : item.screen.icon).font(.system(size: 25, weight: .bold)).foregroundStyle(Color.white)
            }
            .frame(width: isNext ? 82 : 66, height: isNext ? 82 : 66)
            .shadow(color: .black.opacity(0.22), radius: 9, y: 5)
        }
        .buttonStyle(CardButtonStyle())
        .accessibilityLabel(item.title)
        .position(point)
        VStack(alignment: .leading, spacing: 2) {
            Text(item.title).font(.headline)
            Text(done ? L("Đã xong") : item.screen.title).font(.callout).foregroundStyle(.secondary)
        }
        .frame(width: 190, alignment: .leading)
        .card(padding: 12, radius: 16)
        .position(x: point.x + side * 165, y: point.y)
        if isNext {
            MascotView(mood: .happy).frame(width: 96, height: 96).bobbing().position(x: point.x - side * 95, y: point.y)
        }
    }
}

struct StatsView: View {
    @Environment(AppModel.self) private var model

    private var week: [(label: String, minutes: Double)] {
        (0..<7).reversed().map { offset in
            let date = Calendar.current.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            return (date.formatted(.dateTime.day().month(.defaultDigits)), model.data.day(date).seconds / 60)
        }
    }

    var body: some View {
        let peak = max(week.map(\.minutes).max() ?? 0, 1)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HeroCard(palette: .violet, artwork: .trophy) {
                    Text(L("Cấp \(model.data.level)")).font(.system(size: 38, weight: .bold, design: .rounded))
                    Text(L("\(model.data.experience) điểm kinh nghiệm, \(model.data.streak()) ngày liên tiếp")).font(.title3)
                }
                Text(L("Phút luyện 7 ngày qua")).font(.title3.bold())
                HStack(alignment: .bottom, spacing: 14) {
                    ForEach(week, id: \.label) { day in
                        VStack(spacing: 4) {
                            Text("\(Int(day.minutes.rounded()))").font(.callout).monospacedDigit()
                            Capsule().fill(Palette.violet.gradient).frame(width: 34, height: max(day.minutes / peak * 110, 6))
                            Text(day.label).font(.callout).foregroundStyle(.secondary)
                        }
                    }
                }
                .card()
                Text(L("Độ chính xác từng nốt")).font(.title3.bold())
                HStack(spacing: 6) {
                    ForEach(0..<12, id: \.self) { pitch in
                        let stat = model.data.noteStats[pitch] ?? NoteStat()
                        let total = stat.correct + stat.wrong
                        let rate = total == 0 ? 0 : Double(stat.correct) / Double(total)
                        VStack(spacing: 3) {
                            Text(model.name(pitch)).font(.headline)
                            Text(total == 0 ? "–" : percent(rate)).font(.callout).monospacedDigit()
                        }
                        .frame(width: 58, height: 54)
                        .background(total == 0 ? Color.primary.opacity(0.06) : Color(hue: rate * 0.33, saturation: 0.6, brightness: 0.85).opacity(0.55),
                                    in: RoundedRectangle(cornerRadius: 14))
                    }
                }
                .card()
                Text(L("Huy hiệu")).font(.title3.bold())
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 14)], spacing: 14) {
                    ForEach(model.data.badges, id: \.title) { badge in
                        VStack(spacing: 8) {
                            Image(systemName: badge.earned ? "medal.fill" : "lock.fill")
                                .font(.system(size: 28)).foregroundStyle(Color.white)
                                .frame(width: 64, height: 64)
                                .background(badge.earned ? Palette.orange.gradient : Palette(start: .gray, end: .gray).gradient, in: Circle())
                            Text(badge.title).font(.headline)
                            Text(badge.detail).font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 130)
                        .card(padding: 14)
                        .opacity(badge.earned ? 1 : 0.6)
                    }
                }
            }
            .padding(28)
        }
    }
}

struct StudioView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var studio = model.studio
        VStack(alignment: .leading, spacing: 14) {
            if model.data.takes.isEmpty {
                HeroCard(palette: model.screen.palette, artwork: .studio) {
                    Text(L("Phòng thu của bạn")).font(.system(size: 34, weight: .bold, design: .rounded))
                    Text(L("Nhấn Ghi bản mới rồi chơi. Nếu quên ghi, bạn vẫn lưu lại được 5 phút vừa chơi.")).font(.title3)
                }
            }
            HStack(spacing: 14) {
                Button(model.studio.isRecording ? L("Dừng và lưu") : L("Ghi bản mới"),
                       systemImage: model.studio.isRecording ? "stop.fill" : "record.circle") { model.studio.toggleRecording() }
                    .buttonStyle(.borderedProminent).tint(.red)
                Button(L("Lưu 5 phút vừa chơi"), systemImage: "clock.arrow.circlepath") { model.studio.saveJournal() }
                Button(L("Nhập .mid"), systemImage: "square.and.arrow.down") { model.studio.importMIDI() }
                Toggle(L("Phát lặp lại"), isOn: $studio.loopsPlayback)
                if model.studio.isCapturingAudio { Label(L("Đang xuất âm thanh"), systemImage: "waveform").foregroundStyle(.secondary) }
            }
            .controlSize(.large)
            ScrollView {
                VStack(spacing: 12) { ForEach(model.data.takes) { TakeRow(take: $0) } }.padding(.vertical, 6)
            }
        }
        .padding(24)
    }
}

private struct TakeRow: View {
    @Environment(AppModel.self) private var model
    let take: Take

    var body: some View {
        let isPlaying = model.playingID == take.id.uuidString
        HStack {
            Button(isPlaying ? L("Dừng") : L("Nghe"), systemImage: isPlaying ? "stop.fill" : "play.fill") {
                if isPlaying { model.stopPlayback() } else { model.play(take.notes, id: take.id.uuidString, loops: model.studio.loopsPlayback) }
            }
            .labelStyle(.iconOnly)
            VStack(alignment: .leading) {
                TextField(L("Tên"), text: Binding(get: { take.name }, set: { name in model.studio.update(take) { $0.name = name } }))
                    .textFieldStyle(.plain).font(.headline)
                Text(L("\(take.notes.count) nốt, \(Int(take.duration.rounded())) giây")).foregroundStyle(.secondary)
            }
            .frame(width: 210)
            NoteRibbon(notes: take.notes, duration: take.duration).frame(height: 44)
            Button(L("Ghi chồng"), systemImage: "plus.square.on.square") { model.studio.toggleRecording(over: take) }.disabled(model.studio.isRecording)
            Menu(L("Sửa")) {
                Button(L("Chỉnh đúng nhịp (\(Int(model.bpm)) BPM)")) { model.studio.update(take) { $0.notes = $0.quantized(bpm: model.bpm) } }
                Button(L("Lên nửa cung")) { model.studio.update(take) { $0.notes = $0.transposed(by: 1) } }
                Button(L("Xuống nửa cung")) { model.studio.update(take) { $0.notes = $0.transposed(by: -1) } }
            }
            .frame(width: 80)
            Menu(L("Xuất")) {
                Button("File MIDI (.mid)") { model.studio.exportMIDI(take) }
                Button(L("Âm thanh (.m4a)")) { model.studio.exportAudio(take) }
            }
            .frame(width: 80)
            Button(L("Xóa"), systemImage: "trash", role: .destructive) { model.studio.delete(take) }.labelStyle(.iconOnly)
        }
        .card(padding: 12, radius: 18)
    }
}

/// The recording at a glance: time runs right, pitch runs up.
private struct NoteRibbon: View {
    let notes: [RecordedNote]
    let duration: Double

    var body: some View {
        Canvas { context, size in
            let low = notes.map(\.note).min() ?? 60, high = notes.map(\.note).max() ?? 60
            let colors = [Draw.coral, Draw.sun, Draw.mint, Draw.sky, Draw.grape]
            for note in notes {
                let x = note.start / max(duration, 0.1) * size.width
                let y = (1 - Double(note.note - low) / Double(max(high - low, 1))) * (size.height - 6)
                context.fill(Draw.box(x, y, max(note.duration / max(duration, 0.1) * size.width, 3), 6, 3), with: .color(colors[note.note % colors.count]))
            }
        }
        .accessibilityHidden(true)
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            Picker(L("Ngôn ngữ"), selection: $model.language) {
                ForEach(Language.allCases) { Text($0.nativeName).tag($0) }
            }
            Picker(L("Giao diện"), selection: $model.appearance) { ForEach(Appearance.allCases, id: \.self) { Text($0.title).tag($0) } }
                .pickerStyle(.segmented)
            Picker(L("Tên nốt"), selection: $model.naming) {
                Text("C D E").tag(NoteNaming.letters)
                Text(L("Đô Rê Mi")).tag(NoteNaming.solfege)
            }
            .pickerStyle(.segmented)
            Picker(L("Số phím trên màn hình"), selection: $model.keyCount) { ForEach([25, 49, 61, 88], id: \.self) { Text("\($0)").tag($0) } }
            Slider(value: $model.volume, in: 0...1) { Text(L("Âm lượng")) }
            Slider(value: $model.latencyMs, in: 0...200, step: 5) { Text(L("Bù độ trễ: \(Int(model.latencyMs)) ms")).monospacedDigit() }
            LatencyTest()
        }
        .formStyle(.grouped)
        .frame(width: 500)
    }
}

/// Measures the delay: the player taps along with twelve clicks.
private struct LatencyTest: View {
    @Environment(AppModel.self) private var model
    @State private var taps: [Double] = []
    @State private var isRunning = false
    @State private var message = L("Nhấn một phím đàn theo từng tiếng gõ. App lấy độ lệch của bạn làm mức bù.")

    var body: some View {
        HStack {
            Text(message).font(.callout).foregroundStyle(.secondary)
            Spacer()
            Button(isRunning ? L("Đang đo…") : L("Tự đo")) { measure() }.disabled(isRunning)
        }
    }

    private func measure() {
        isRunning = true
        taps = []
        let interval = 0.6
        let begin = AppModel.now + 0.5
        // Borrow the keys from the open screen; it gets them back when the test ends.
        let listener = model.listen { taps.append($0.time - begin) }
        Task {
            for beat in 0..<12 {
                try? await Task.sleep(for: .seconds(max(begin + Double(beat) * interval - AppModel.now, 0)))
                model.click(accent: beat % 4 == 0)
            }
            try? await Task.sleep(for: .seconds(interval))
            model.stopListening(listener)
            isRunning = false
            if taps.count < 6 {
                message = L("Chưa đủ dữ liệu, hãy nhấn theo ít nhất 6 tiếng gõ.")
            } else {
                model.latencyMs = min(max((Rhythm.offset(taps: taps, interval: interval) * 1000 / 5).rounded() * 5, 0), 200)
                message = L("Đã đặt mức bù \(Int(model.latencyMs)) ms.")
            }
        }
    }
}
