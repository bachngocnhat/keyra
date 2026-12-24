import KeyraCore
import SwiftUI

/// The practice metronome: smaller clicks inside the beat, a tempo that climbs by itself,
/// and silent bars that test whether the player keeps the beat alone.
struct MetronomePanel: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var plan = MetronomePanel.saved

    private static var saved: MetronomePlan {
        guard let data = UserDefaults.standard.data(forKey: "metronomePlan"),
              let plan = try? JSONDecoder().decode(MetronomePlan.self, from: data) else { return MetronomePlan() }
        return plan
    }

    private var isRunning: Bool { model.playback.metronome != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label(L("Máy đếm nhịp luyện tập"), systemImage: "metronome.fill").font(.title2.bold())
                Spacer()
                Button(L("Xong")) { dismiss() }
            }
            display
            Form {
                Stepper(L("Tốc độ: \(Int(plan.bpm)) BPM"), value: $plan.bpm, in: 30...240, step: 2)
                Picker(L("Số phách mỗi ô"), selection: $plan.beatsPerBar) {
                    ForEach([2, 3, 4, 5, 6], id: \.self) { Text("\($0)").tag($0) }
                }
                .pickerStyle(.segmented)
                Picker(L("Chia phách"), selection: $plan.subdivision) {
                    Text(L("Không")).tag(1)
                    Text(L("Móc đơn")).tag(2)
                    Text(L("Chùm ba")).tag(3)
                    Text(L("Móc kép")).tag(4)
                }
                .pickerStyle(.segmented)
                Section {
                    Toggle(L("Tự tăng tốc"), isOn: $plan.speedsUp)
                    if plan.speedsUp {
                        Stepper(L("Thêm \(Int(plan.step)) BPM"), value: $plan.step, in: 1...20)
                        Stepper(L("Sau mỗi \(plan.everyBars) ô"), value: $plan.everyBars, in: 1...16)
                        Stepper(L("Đến \(Int(plan.targetBPM)) BPM thì dừng tăng"), value: $plan.targetBPM, in: plan.bpm...260, step: 2)
                    }
                }
                Section {
                    Toggle(L("Ô câm ngẫu nhiên"), isOn: $plan.mutesBars)
                    if plan.mutesBars {
                        Picker(L("Số ô câm"), selection: $plan.muteShare) {
                            Text(L("Ít")).tag(0.15)
                            Text(L("Vừa")).tag(0.25)
                            Text(L("Nhiều")).tag(0.4)
                        }
                        .pickerStyle(.segmented)
                        Text(L("Có ô máy im lặng. Bạn cứ giữ nhịp đều; khi tiếng gõ trở lại, nghe xem mình có còn khớp không."))
                            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .formStyle(.grouped)
            .disabled(isRunning)
            HStack {
                Spacer()
                Button(isRunning ? L("Dừng") : L("Bắt đầu"), systemImage: isRunning ? "stop.fill" : "play.fill") {
                    if isRunning { model.playback.stopMetronome() } else { save(); model.playback.startMetronome(plan) }
                }
                .buttonStyle(PillButtonStyle(palette: .orange))
                .keyboardShortcut(.space, modifiers: [])
                Spacer()
            }
        }
        .padding(22)
        .frame(width: 520, height: 640)
        .onChange(of: plan) { save() }
    }

    /// The beats of the bar as dots, the current one lit; a silent bar shows hollow dots.
    private var display: some View {
        let tick = model.playback.metronome
        return HStack(spacing: 18) {
            HStack(spacing: 10) {
                ForEach(0..<plan.beatsPerBar, id: \.self) { beat in
                    let isNow = tick?.beat == beat
                    Circle()
                        .strokeBorder(Palette.orange.start, lineWidth: 2)
                        .background(Circle().fill(isNow && tick?.isMuted == false ? Palette.orange.start : .clear))
                        .frame(width: beat == 0 ? 30 : 24, height: beat == 0 ? 30 : 24)
                        .opacity(tick?.isMuted == true ? 0.35 : 1)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(Int((tick?.bpm ?? plan.bpm).rounded())) BPM").font(.system(size: 30, weight: .bold, design: .rounded)).monospacedDigit()
                if let tick {
                    Text(tick.isMuted ? L("Ô câm: tự giữ nhịp") : L("Ô \(tick.bar + 1)")).foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.primary.opacity(0.05)))
    }

    private func save() {
        if let data = try? JSONEncoder().encode(plan) { UserDefaults.standard.set(data, forKey: "metronomePlan") }
    }
}
