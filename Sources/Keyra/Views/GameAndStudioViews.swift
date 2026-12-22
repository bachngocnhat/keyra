import KeyraCore
import SwiftUI

struct FallingNotesView: View {
    @Environment(AppModel.self) private var model
    @State private var bpm = 70.0
    /// Seconds a note takes to fall from the top to the line.
    private let fallTime = 3.0

    var body: some View {
        if let game = model.game, !game.isFinished {
            VStack(spacing: 0) {
                HStack(spacing: 36) {
                    Stat(title: "Điểm", value: "\(game.score)")
                    Stat(title: "Liên tiếp", value: "\(game.combo)")
                    Button("Dừng") { model.stopGame() }
                }
                .padding(.vertical, 10)
                TimelineView(.animation) { timeline in
                    let time = timeline.date.timeIntervalSince(.now) + AppModel.now - model.gameStart
                    Canvas { context, size in draw(game, at: time, in: &context, size: size) }
                        .onChange(of: timeline.date) { model.updateGame() }
                }
                .padding(.horizontal, 20)
                .clipped()
            }
        } else {
            VStack(spacing: 22) {
                if let game = model.game {
                    Text("\(game.score) điểm").font(.system(size: 60, weight: .bold, design: .rounded))
                    HStack(spacing: 36) {
                        Stat(title: "Chuẩn", value: "\(game.count(.perfect))")
                        Stat(title: "Được", value: "\(game.count(.good))")
                        Stat(title: "Lỡ", value: "\(game.count(.missed))")
                        Stat(title: "Chuỗi dài nhất", value: "\(game.bestCombo)")
                    }
                } else {
                    Text("Nốt rơi").font(.system(size: 48, weight: .bold))
                    Text("Nhấn đúng phím khi nốt chạm vạch ngay trên đàn.").font(.title3).foregroundStyle(.secondary)
                }
                Text("Kỷ lục \(model.saved.bestGameScore)").foregroundStyle(.secondary)
                Slider(value: $bpm, in: 40...140, step: 5) { Text("Tốc độ \(Int(bpm)) BPM").monospacedDigit() }
                    .frame(width: 380)
                Button(model.game == nil ? "Bắt đầu" : "Chơi lại") { model.startGame(bpm: bpm) }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.extraLarge)
            }
        }
    }

    private func draw(_ game: FallingNotesGame, at time: Double, in context: inout GraphicsContext, size: CGSize) {
        let layout = PianoLayout(range: model.keyRange)
        let unit = size.width / Double(layout.whiteCount)
        let line = size.height - 14
        let keys = Dictionary(uniqueKeysWithValues: layout.keys.map { ($0.note, $0) })

        context.fill(Path(CGRect(x: 0, y: line - 1.5, width: size.width, height: 3)), with: .color(.accentColor.opacity(0.6)))
        for item in game.items where item.result == nil || item.result == .missed {
            guard let key = keys[item.note], item.time - time < fallTime, time - item.time < 0.5 else { continue }
            let y = line * (1 - (item.time - time) / fallTime)
            let rect = CGRect(x: key.x * unit + 3, y: y - 17, width: key.width * unit - 6, height: 34)
            let missed = item.result == .missed
            context.fill(Path(roundedRect: rect, cornerRadius: 9), with: .color(missed ? .red.opacity(0.35) : .accentColor))
            context.draw(Text(model.name(item.note)).font(.headline).foregroundStyle(.white),
                         at: CGPoint(x: rect.midX, y: rect.midY))
        }
    }
}

struct StudioView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button(model.isRecording ? "Dừng và lưu" : "Ghi bản mới",
                       systemImage: model.isRecording ? "stop.fill" : "record.circle") { model.toggleRecording() }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                Button("Lưu 5 phút vừa chơi", systemImage: "clock.arrow.circlepath") { model.saveJournal() }
            }
            .controlSize(.large)

            if model.saved.takes.isEmpty {
                ContentUnavailableView("Chưa có bản ghi", systemImage: "waveform",
                                       description: Text("Nhấn Ghi bản mới rồi chơi. Nếu quên ghi, bạn vẫn lưu lại được 5 phút vừa chơi."))
            } else {
                List(model.saved.takes) { take in
                    HStack {
                        let isPlaying = model.playingTake == take.id
                        Button(isPlaying ? "Dừng" : "Nghe", systemImage: isPlaying ? "stop.fill" : "play.fill") {
                            if isPlaying { model.stopPlayback() } else { model.play(take) }
                        }
                        .labelStyle(.iconOnly)
                        VStack(alignment: .leading) {
                            Text(take.name).font(.headline)
                            Text("\(take.notes.count) nốt, \(Int(take.duration.rounded())) giây").foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Xuất MIDI") { model.export(take) }
                        Button("Xóa", systemImage: "trash", role: .destructive) { model.delete(take) }
                            .labelStyle(.iconOnly)
                    }
                    .padding(.vertical, 4)
                }
                .scrollContentBackground(.hidden)
            }
        }
        .padding(28)
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            Picker("Giao diện", selection: $model.appearance) {
                ForEach(Appearance.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            Picker("Tên nốt", selection: $model.naming) {
                Text("C D E").tag(NoteNaming.letters)
                Text("Đô Rê Mi").tag(NoteNaming.solfege)
            }
            .pickerStyle(.segmented)
            Picker("Số phím trên màn hình", selection: $model.keyCount) {
                ForEach([25, 49, 61, 88], id: \.self) { Text("\($0)").tag($0) }
            }
            Slider(value: $model.volume, in: 0...1) { Text("Âm lượng") }
            Slider(value: $model.latencyMs, in: 0...200, step: 5) {
                Text("Bù độ trễ: \(Int(model.latencyMs)) ms").monospacedDigit()
            }
            Text("Nếu game luôn báo bạn nhấn trễ dù đã đúng nhịp, hãy tăng số này.")
                .font(.callout).foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .frame(width: 480)
    }
}
