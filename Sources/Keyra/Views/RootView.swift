import KeyraCore
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var targets: [Int: String] = [:]

    var body: some View {
        NavigationSplitView {
            List(selection: Binding(get: { model.screen }, set: { if let next = $0 { model.screen = next } })) {
                row(.today)
                Section("Luyện tập") { row(.findNote); row(.scale); row(.chords) }
                Section("Game") { row(.fallingNotes) }
                Section("Sáng tạo") { row(.studio) }
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
            .safeAreaInset(edge: .bottom) {
                Label(model.inputName, systemImage: model.midiSources.isEmpty ? "keyboard" : "pianokeys")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        } detail: {
            VStack(spacing: 0) {
                content.frame(maxWidth: .infinity, maxHeight: .infinity)
                PianoView(targets: targets)
                    .frame(height: 210)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
            }
            .onPreferenceChange(TargetsKey.self) { targets = $0 }
            .background(Color.canvas)
            .navigationTitle(model.screen.title)
            .toolbar { toolbar }
        }
        .alert("Keyra", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK") {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    private func row(_ screen: Screen) -> some View {
        Label(screen.title, systemImage: screen.icon).tag(screen)
    }

    @ViewBuilder private var content: some View {
        switch model.screen {
        case .today: TodayView()
        case .findNote: FindNoteView()
        case .scale: ScaleView()
        case .chords: ChordsView()
        case .fallingNotes: FallingNotesView()
        case .studio: StudioView()
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup {
            Button("Xuống một quãng tám (Z)", systemImage: "chevron.left") { model.shiftOctave(-12) }
            Button("Lên một quãng tám (X)", systemImage: "chevron.right") { model.shiftOctave(12) }
            Menu {
                ForEach(Instrument.builtIn, id: \.self) { instrument in
                    Button(instrument.name) { model.select(instrument) }
                }
                Divider()
                Button("Chọn file âm thanh…") { model.chooseSoundFile() }
            } label: {
                Label(model.soundName, systemImage: "pianokeys").labelStyle(.titleAndIcon)
            }
            Button(model.isRecording ? "Dừng ghi" : "Ghi", systemImage: model.isRecording ? "stop.circle.fill" : "record.circle") {
                model.toggleRecording()
            }
            .labelStyle(.titleAndIcon)
            .tint(model.isRecording ? .red : nil)
            SettingsLink { Label("Cài đặt", systemImage: "gearshape") }
        }
    }
}

/// Lets each screen tell the shared keyboard which keys to outline.
struct TargetsKey: PreferenceKey {
    static let defaultValue: [Int: String] = [:]
    static func reduce(value: inout [Int: String], nextValue: () -> [Int: String]) {
        value.merge(nextValue()) { $1 }
    }
}

extension Color {
    /// Warm off-white in light mode, charcoal in dark mode, so both key colours stand out.
    static let canvas = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1)
            : NSColor(red: 0.965, green: 0.96, blue: 0.945, alpha: 1)
    })
}

struct Stat: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.title.weight(.semibold)).monospacedDigit()
            Text(title).font(.callout).foregroundStyle(.secondary)
        }
        .frame(minWidth: 90)
    }
}
