import KeyraCore
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Hôm nay luyện gì?").font(.system(size: 40, weight: .bold))
                Text(hint).font(.title3).foregroundStyle(.secondary)
            }
            Button("Bắt đầu với Tìm nốt") { model.screen = .findNote }
                .buttonStyle(.borderedProminent)
                .controlSize(.extraLarge)
            HStack(spacing: 14) {
                card(.scale, "Luyện luồn ngón cái")
                card(.chords, "Ba thế bấm mỗi hợp âm")
                card(.fallingNotes, "Kỷ lục \(model.saved.bestGameScore)")
                card(.studio, "\(model.saved.takes.count) bản ghi")
            }
        }
        .padding(40)
        .frame(maxWidth: 980, maxHeight: .infinity, alignment: .leading)
    }

    private var hint: String {
        let weak = model.saved.weakness.filter { $0.value > 0 }
            .sorted { ($1.value, $0.key) < ($0.value, $1.key) }.prefix(3).map { model.name($0.key) }
        return weak.isEmpty ? "Khởi động bằng vài nốt trắng quanh Đô giữa." : "Nốt cần ôn thêm: \(weak.joined(separator: ", "))"
    }

    private func card(_ screen: Screen, _ detail: String) -> some View {
        Button { model.screen = screen } label: {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: screen.icon).font(.title2).foregroundStyle(Color.accentColor)
                Text(screen.title).font(.headline)
                Text(detail).font(.callout).foregroundStyle(.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
            .background(.background, in: RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct FindNoteView: View {
    @Environment(AppModel.self) private var model
    @State private var showHint = false

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 24) {
            Text("Nhấn phím").font(.title2).foregroundStyle(.secondary)
            Text(model.name(model.quiz.target))
                .font(.system(size: 130, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.2), value: model.quiz.target)
            HStack(spacing: 36) {
                Stat(title: "Đúng", value: "\(model.quiz.correct)")
                Stat(title: "Sai", value: "\(model.quiz.wrong)")
                Stat(title: "Chuỗi", value: "\(model.quiz.streak)")
                Stat(title: "Chính xác", value: model.quiz.accuracy.formatted(.percent.precision(.fractionLength(0))))
            }
            HStack(spacing: 20) {
                Toggle("Gợi ý vị trí", isOn: $showHint)
                Toggle("Thêm phím đen", isOn: $model.includeBlackKeys)
                Button("Làm lại") { model.restartQuiz() }
            }
        }
        .preference(key: TargetsKey.self, value: showHint ? targets : [:])
    }

    /// Any octave is accepted, so outline every matching key on screen.
    private var targets: [Int: String] {
        let pitch = Note.pitchClass(model.quiz.target)
        return Dictionary(uniqueKeysWithValues: model.keyRange.filter { Note.pitchClass($0) == pitch }.map { ($0, "") })
    }
}

struct ScaleView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 26) {
            if model.scale.isFinished {
                Text("Hoàn thành").font(.system(size: 48, weight: .bold))
                Text(model.scale.mistakes == 0 ? "Không sai nốt nào." : "Sai \(model.scale.mistakes) lần. Thử lại chậm hơn nhé.")
                    .font(.title3).foregroundStyle(.secondary)
            } else {
                Text("Tay phải, chơi chậm và đều. App chờ đến khi bạn nhấn đúng.")
                    .font(.title3).foregroundStyle(.secondary)
            }
            HStack(spacing: 8) {
                ForEach(Array(model.scale.steps.enumerated()), id: \.offset) { index, step in
                    VStack(spacing: 6) {
                        Text(model.name(step.note)).font(.headline)
                        Text("\(step.finger)").font(.callout).opacity(0.7)
                    }
                    .frame(width: 44, height: 62)
                    .foregroundStyle(index == model.scale.index ? .white : .primary)
                    .background(index == model.scale.index ? Color.accentColor : .primary.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 10))
                    .opacity(index < model.scale.index ? 0.35 : 1)
                }
            }
            Text("Số bên dưới là ngón tay: 1 là ngón cái, 5 là ngón út. Sau ngón 3, luồn ngón cái xuống dưới.")
                .foregroundStyle(.secondary)
            Button("Chơi lại từ đầu") { model.scale = .cMajorRightHand }
        }
        .padding()
        .preference(key: TargetsKey.self, value: model.scale.current.map { [$0.note: "\($0.finger)"] } ?? [:])
    }
}

struct ChordsView: View {
    @Environment(AppModel.self) private var model
    @State private var root = 0
    @State private var quality = Chord.Quality.major
    @State private var inversion = 0
    @State private var hand = Chord.Hand.right

    private var chord: Chord { Chord(root: model.baseNote + root, quality: quality) }
    private var notes: [Int] {
        let notes = chord.notes(inversion: inversion)
        // High roots in second inversion would run off a 25-key view.
        return notes[2] > model.baseNote + 24 ? notes.map { $0 - 12 } : notes
    }
    /// The computer keyboard only covers an octave and a half.
    private var isReachable: Bool {
        !model.midiSources.isEmpty
            || notes.allSatisfy { ComputerKeyMap.label(forNote: $0, baseNote: model.baseNote) != nil }
    }
    private var prompt: String {
        if isHeld { return "Đúng rồi" }
        return isReachable ? "Nhấn cùng lúc cả ba phím có viền" : "Thế bấm này cần đàn MIDI vì vượt quá bàn phím máy tính"
    }
    private var fingers: [Int] { Chord.fingers(inversion: inversion, hand: hand) }
    private var isHeld: Bool { model.pressed == Set(notes) && model.playingTake == nil }

    var body: some View {
        VStack(spacing: 22) {
            Text(chord.symbol).font(.system(size: 84, weight: .bold, design: .rounded))
            HStack(spacing: 12) {
                ForEach(Array(zip(notes, fingers)), id: \.0) { note, finger in
                    VStack(spacing: 4) {
                        Text(model.name(note)).font(.title2.weight(.semibold))
                        Text("Ngón \(finger)").foregroundStyle(.secondary)
                    }
                    .frame(width: 90, height: 66)
                    .background(.background, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            Label(prompt, systemImage: isHeld ? "checkmark.circle.fill" : "hand.point.down")
                .font(.title3)
                .foregroundStyle(isHeld ? .green : .secondary)
            HStack {
                Picker("Nốt gốc", selection: $root) {
                    ForEach(0..<12, id: \.self) { Text(model.name($0)).tag($0) }
                }
                .frame(width: 150)
                Picker("Loại", selection: $quality) {
                    Text("Trưởng").tag(Chord.Quality.major)
                    Text("Thứ").tag(Chord.Quality.minor)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 150)
                Picker("Thế bấm", selection: $inversion) {
                    Text("Gốc").tag(0); Text("Đảo 1").tag(1); Text("Đảo 2").tag(2)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 210)
                Picker("Tay", selection: $hand) {
                    Text("Tay trái").tag(Chord.Hand.left)
                    Text("Tay phải").tag(Chord.Hand.right)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 170)
                Button("Nghe", systemImage: "speaker.wave.2") { model.play(chord: notes) }
            }
        }
        .padding()
        .preference(key: TargetsKey.self, value: Dictionary(uniqueKeysWithValues: zip(notes, fingers.map(String.init))))
    }
}
