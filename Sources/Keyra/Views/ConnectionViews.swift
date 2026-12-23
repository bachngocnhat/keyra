import KeyraCore
import SwiftUI

extension Connection {
    var title: String {
        switch self {
        case .none: L("Chưa có đàn")
        case .found: L("Đã thấy đàn")
        case .working: L("Đã kết nối")
        }
    }

    /// Always shown next to the colour, so the state never depends on colour alone.
    var icon: String {
        switch self {
        case .none: "cable.connector.slash"
        case .found: "cable.connector"
        case .working: "checkmark.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .none: .gray
        case .found: Color(hex: 0xE59A1C)
        case .working: Color(hex: 0x22A06B)
        }
    }
}

/// Status in the toolbar; opens the full panel.
struct ConnectionButton: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button { model.showsConnection = true } label: {
            Label(model.connection.title, systemImage: model.connection.icon)
                .labelStyle(.titleAndIcon)
                .foregroundStyle(model.connection.color)
        }
    }
}

/// Status at the bottom of the sidebar.
struct ConnectionTile: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button { model.showsConnection = true } label: {
            HStack(spacing: 10) {
                Image(systemName: model.connection.icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 32, height: 32)
                    .background(model.connection.color, in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text(model.connection.title).font(.headline)
                    Text(model.hasMIDI ? model.midiSources.joined(separator: ", ") : L("Đang dùng chuột"))
                        .font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .card(padding: 10, radius: 16)
        }
        .buttonStyle(CardButtonStyle())
    }
}

/// A small lamp on the piano: grey, amber or green, brighter while keys are down.
struct ConnectionLight: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let isActive = model.hasMIDI && !model.userHeld.isEmpty
        HStack(spacing: 6) {
            Text(model.connection.title).font(.system(size: 11, weight: .medium)).foregroundStyle(Color.white.opacity(0.7))
            Circle().fill(model.connection.color)
                .frame(width: 9, height: 9)
                .shadow(color: model.connection.color.opacity(model.hasMIDI ? 0.9 : 0), radius: isActive ? 9 : 4)
                .scaleEffect(isActive ? 1.35 : 1)
                .animation(.snappy(duration: 0.12), value: isActive)
        }
        .padding(.horizontal, 6)
    }
}

/// Details, a live key test and help when nothing shows up.
struct ConnectionPanel: View {
    @Environment(AppModel.self) private var model

    private static var help: [String] { [
        L("Bật nguồn đàn, nếu đàn có công tắc."),
        L("Dùng cáp USB truyền được dữ liệu. Nhiều cáp chỉ để sạc."),
        L("Cắm vào cổng USB TO HOST hoặc USB-B của đàn. Đàn chỉ có cổng MIDI tròn thì cần bộ chuyển MIDI sang USB."),
        L("Thử cổng khác trên máy, tránh hub USB."),
        L("Một số đàn cần driver từ trang web của hãng."),
    ] }

    var body: some View {
        let palette = model.hasMIDI ? Palette.teal : Palette.violet
        VStack(alignment: .leading, spacing: 16) {
            ArtworkView(artwork: model.hasMIDI ? .plugged : .unplugged)
                .frame(height: 170)
                .frame(maxWidth: .infinity)
                .background(palette.gradient, in: RoundedRectangle(cornerRadius: 22))
            Label(model.connection.title, systemImage: model.connection.icon)
                .font(.title2.bold())
                .foregroundStyle(model.connection.color)
            if model.hasMIDI {
                ForEach(Array(model.midiSources.enumerated()), id: \.offset) { _, name in
                    Label(name, systemImage: "pianokeys").font(.headline)
                }
                if let last = model.lastMIDINote {
                    HStack(spacing: 14) {
                        Text(Note.nameWithOctave(last.note))
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white)
                            .frame(width: 84, height: 62)
                            .background(palette.gradient, in: RoundedRectangle(cornerRadius: 16))
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L("Lực nhấn \(last.velocity)/127")).monospacedDigit()
                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.primary.opacity(0.1))
                                    Capsule().fill(palette.gradient)
                                        .frame(width: geometry.size.width * Double(last.velocity) / 127)
                                        .animation(.snappy(duration: 0.15), value: last.velocity)
                                }
                            }
                            .frame(height: 10)
                        }
                    }
                    Text(L("App đang nhận tín hiệu từ đàn.")).foregroundStyle(.secondary)
                    TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                        if let median = model.drawLatency.percentile(0.5), let slow = model.drawLatency.percentile(0.95) {
                            Text(L("Từ lúc nhấn phím đến lúc màn hình vẽ: thường \(Int(median.rounded())) ms, chậm nhất \(Int(slow.rounded())) ms (\(model.drawLatency.samples.count) lần gần nhất)."))
                                .font(.callout).monospacedDigit().foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text(L("Máy đã thấy đàn. Nhấn một phím bất kỳ để kiểm tra tín hiệu.")).foregroundStyle(.secondary)
                }
            } else {
                Text(L("Cắm đàn vào máy bằng cáp USB, app sẽ tự nhận. Nếu chưa thấy:")).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(Self.help.enumerated()), id: \.offset) { index, text in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(index + 1)").font(.callout.bold()).foregroundStyle(Color.white)
                                .frame(width: 22, height: 22)
                                .background(palette.gradient, in: Circle())
                            Text(text)
                        }
                    }
                }
            }
            HStack {
                Button(L("Tìm lại"), systemImage: "arrow.clockwise") { model.rescanMIDI() }
                Spacer()
                Button(L("Xong")) { model.showsConnection = false }.buttonStyle(PillButtonStyle(palette: palette))
            }
        }
        .padding(20)
        .frame(width: 440)
    }
}

/// Invitation on the home screen while no keyboard is connected.
struct ConnectCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button { model.showsConnection = true } label: {
            HStack(spacing: 18) {
                ArtworkView(artwork: .unplugged)
                    .frame(width: 120, height: 84)
                    .background(Palette.teal.gradient, in: RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("Cắm đàn MIDI để chơi thật")).font(.title3.bold())
                    Text(L("App tự nhận khi bạn cắm cáp USB. Trong lúc chờ, bạn vẫn dùng chuột được.")).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .card(padding: 12)
        }
        .buttonStyle(CardButtonStyle())
    }
}

/// Slides in when a keyboard is plugged in or removed.
struct ToastView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ZStack {
            if let toast = model.toast {
                HStack(spacing: 12) {
                    MascotView(mood: toast.isGood ? .happy : .sad).frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(toast.title).font(.headline)
                        Text(toast.detail).font(.callout).foregroundStyle(.secondary)
                    }
                    Image(systemName: toast.isGood ? "checkmark.circle.fill" : "cable.connector.slash")
                        .font(.title2)
                        .foregroundStyle(toast.isGood ? Connection.working.color : Palette.orange.start)
                }
                .card(padding: 12, radius: 24)
                .padding(.top, 14)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.3), value: model.toast)
        .allowsHitTesting(false)
    }
}

/// Little notes floating up from the keys that were just played.
struct NoteSparks: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppModel.self) private var model

    var body: some View {
        // The falling and shooting games already have plenty of movement.
        if !reduceMotion, !model.sparks.isEmpty, ![.fallingNotes, .shooter].contains(model.screen) {
            let sparks = model.sparks
            let layout = PianoLayout(range: model.keyRange)
            TimelineView(.animation) { timeline in
                let now = timeline.date.timeIntervalSinceNow + AppModel.now
                Canvas { context, size in
                    let colors = [Draw.coral, Draw.sun, Draw.mint, Draw.sky, Draw.grape]
                    for spark in sparks {
                        let age = (now - spark.time) / 1.2
                        guard age >= 0, age < 1, let key = layout.keys.first(where: { $0.note == spark.note }) else { continue }
                        let x = (key.x + key.width / 2) / Double(layout.whiteCount) * size.width + sin(age * 5 + Double(spark.id)) * 9
                        var board = context
                        board.opacity = 1 - age
                        Draw.note(in: board, x: x, y: size.height * (0.9 - age * 0.75), size: 26, color: colors[spark.id % colors.count],
                                  tilt: sin(age * 6) * 16, double: spark.id % 3 == 0)
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
