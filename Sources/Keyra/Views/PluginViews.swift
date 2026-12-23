import KeyraCore
import SwiftUI

/// Step-by-step guide to playing through an instrument plug-in (Audio Unit).
struct PluginPanel: View {
    @Environment(AppModel.self) private var model
    @State private var showsHelp = false
    @State private var showsBuiltIn = false
    @State private var showsInstallHelp = false
    private let palette = Palette.plum

    private var plugins: Plugins { model.plugins }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    step(1, title: L("Cài một plug-in nhạc cụ"), isDone: !plugins.installed.isEmpty) { install }
                    step(2, title: L("Chọn plug-in để chơi"), isDone: plugins.current != nil) { choose }
                    step(3, title: L("Chọn tiếng và chơi thử"), isDone: false, isActive: plugins.current != nil) { tryOut }
                    troubleshooting
                }
                .padding(24)
            }
            Divider()
            HStack {
                if plugins.current != nil {
                    Button(L("Quay về tiếng có sẵn")) {
                        if let piano = Instrument.builtIn.first { model.select(piano) }
                    }
                }
                Spacer()
                Button(L("Xong")) { plugins.showsPanel = false }
                    .buttonStyle(PillButtonStyle(palette: palette))
                    .keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 680)
        .frame(minHeight: 560, idealHeight: 720)
        .onAppear { plugins.refresh() }
    }

    private var header: some View {
        HStack(spacing: 18) {
            ArtworkView(artwork: .plugin)
                .frame(width: 150, height: 112)
                .background(palette.gradient, in: RoundedRectangle(cornerRadius: 22))
            VStack(alignment: .leading, spacing: 6) {
                Text(L("Tiếng đàn từ plug-in")).font(.system(size: 28, weight: .bold, design: .rounded))
                Text(L("Plug-in là phần mềm nhạc cụ của các hãng khác, cho tiếng piano thật hơn nhiều. Keyra gửi phím bạn bấm tới plug-in và phát tiếng của nó. Làm theo ba bước dưới đây."))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Steps

    private func step(_ number: Int, title: String, isDone: Bool, isActive: Bool = true,
                      @ViewBuilder content: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle().fill(isDone ? AnyShapeStyle(Color(hex: 0x2FBF71)) : AnyShapeStyle(palette.gradient))
                if isDone {
                    Image(systemName: "checkmark").font(.system(size: 15, weight: .heavy))
                } else {
                    Text("\(number)").font(.system(size: 17, weight: .heavy, design: .rounded))
                }
            }
            .foregroundStyle(.white)
            .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(.title3.bold())
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .opacity(isActive ? 1 : 0.45)
        .disabled(!isActive)
        .card(padding: 16, radius: 18)
    }

    @ViewBuilder private var install: some View {
        if plugins.installed.isEmpty || showsInstallHelp {
            installHelp
        } else {
            HStack {
                Text(L("Đã thấy \(plugins.installed.count) plug-in nhạc cụ trên máy.")).foregroundStyle(.secondary)
                Spacer()
                Button(L("Cài thêm plug-in khác")) { showsInstallHelp = true }
            }
        }
    }

    private var installHelp: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Tải plug-in từ trang web của hãng rồi cài. Khi trình cài đặt hỏi định dạng, nhớ chọn Audio Unit (AU). Các định dạng VST hay AAX thì không cần."))
                .fixedSize(horizontal: false, vertical: true)
            suggestion(name: "Spitfire LABS", detail: L("Miễn phí. Có tiếng piano mộc, ấm (Soft Piano)."),
                       url: "https://labs.spitfireaudio.com")
            suggestion(name: "Pianoteq", detail: L("Có bản dùng thử. Nhẹ, độ trễ thấp, chỉnh được rất nhiều."),
                       url: "https://www.modartt.com/pianoteq")
            Text(L("Cài xong, quay lại đây. Danh sách ở bước 2 tự cập nhật; nếu chưa thấy, bấm Tìm lại."))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button(L("Tìm lại"), systemImage: "arrow.clockwise") { plugins.refresh() }
                Button(L("Mở thư mục plug-in"), systemImage: "folder") { plugins.showFolder() }
            }
        }
    }

    private func suggestion(name: String, detail: String, url: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "pianokeys").foregroundStyle(palette.start).frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(name).font(.headline)
                Text(detail).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if let link = URL(string: url) {
                Link(destination: link) { Label(L("Mở trang web"), systemImage: "safari") }
            }
        }
        .padding(10)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
    }

    private var choose: some View {
        VStack(alignment: .leading, spacing: 8) {
            if plugins.installed.isEmpty {
                Label(L("Chưa thấy plug-in nhạc cụ nào trên máy. Làm bước 1 trước nhé."), systemImage: "magnifyingglass")
                    .foregroundStyle(.secondary)
            }
            ForEach(plugins.installed) { row($0) }
            if !plugins.builtIn.isEmpty {
                DisclosureGroup(L("Nhạc cụ có sẵn của macOS (để thử)"), isExpanded: Binding(
                    get: { showsBuiltIn || plugins.current?.id.isApple == true }, set: { showsBuiltIn = $0 })) {
                    VStack(spacing: 8) { ForEach(plugins.builtIn) { row($0) } }.padding(.top, 6)
                }
            }
            if let problem = plugins.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Palette.coral.start)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func row(_ item: Plugins.Item) -> some View {
        let isCurrent = plugins.current == item
        return HStack(spacing: 12) {
            Image(systemName: isCurrent ? "speaker.wave.2.fill" : "puzzlepiece.extension")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(isCurrent ? AnyShapeStyle(Color(hex: 0x2FBF71)) : AnyShapeStyle(palette.gradient), in: RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 1) {
                Text(item.name).font(.headline)
                Text([item.manufacturer, item.version, item.isV3 ? "AUv3" : "AU"].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if plugins.loading == item {
                ProgressView().controlSize(.small)
                Text(L("Đang mở…")).foregroundStyle(.secondary)
            } else if isCurrent {
                Label(L("Đang dùng"), systemImage: "checkmark.circle.fill").foregroundStyle(Color(hex: 0x2FBF71))
            } else {
                Button(L("Dùng")) { Task { await plugins.use(item) } }
                    .disabled(plugins.loading != nil)
            }
        }
        .padding(10)
        .background(isCurrent ? Color(hex: 0x2FBF71).opacity(0.1) : Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
    }

    private var tryOut: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let current = plugins.current {
                Text(L("Đang chơi bằng \(current.name). Nhấn vài phím trên đàn để nghe thử."))
                    .fixedSize(horizontal: false, vertical: true)
                if !plugins.presets.isEmpty {
                    Picker(L("Tiếng có sẵn"), selection: Binding(get: { plugins.presetIndex ?? -1 }, set: { plugins.choosePreset($0) })) {
                        if plugins.presetIndex == nil { Text(L("Đang dùng tiếng tự chọn")).tag(-1) }
                        ForEach(plugins.presets.indices, id: \.self) { Text(plugins.presets[$0]).tag($0) }
                    }
                    .frame(maxWidth: 380)
                }
                HStack {
                    Button(L("Mở bảng điều khiển của plug-in"), systemImage: "slider.horizontal.3") { plugins.openEditor() }
                    Button(L("Chơi thử"), systemImage: "play.fill") { plugins.playSample() }
                }
                Text(L("Trong bảng điều khiển, bạn chọn cây đàn, độ sáng của tiếng, vị trí micro… tùy plug-in. Keyra nhớ plug-in và các chỉnh sửa này cho lần sau."))
                    .font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if plugins.latencyMs >= 1 {
                    Label(L("Plug-in này trễ thêm khoảng \(Int(plugins.latencyMs.rounded())) ms."), systemImage: "timer")
                        .font(.callout).foregroundStyle(.secondary)
                }
            } else {
                Text(L("Chọn một plug-in ở bước 2 trước."))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var troubleshooting: some View {
        DisclosureGroup(L("Gặp sự cố?"), isExpanded: $showsHelp) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach([
                    L("Không có tiếng: mở bảng điều khiển của plug-in và chọn một tiếng đàn. Một số plug-in cần đăng nhập hoặc kích hoạt bản quyền trong bảng điều khiển trước."),
                    L("Bản dùng thử im một vài nốt hoặc thỉnh thoảng tắt tiếng: đó là giới hạn của bản dùng thử, không phải lỗi."),
                    L("Tiếng bị rè hoặc lụp bụp: plug-in đang dùng nhiều CPU. Đóng bớt app khác, hoặc chọn tiếng nhẹ hơn trong plug-in."),
                    L("Cài rồi mà không thấy: plug-in có thể chỉ được cài định dạng VST. Chạy lại trình cài đặt và chọn Audio Unit (AU)."),
                    L("Plug-in bị treo hoặc mất tiếng: chọn lại plug-in ở bước 2, hoặc quay về tiếng có sẵn. Keyra chạy plug-in ở tiến trình riêng khi có thể, để app không bị tắt theo."),
                ], id: \.self) { tip in
                    Label(tip, systemImage: "lightbulb").fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, 6)
        }
        .card(padding: 16, radius: 18)
    }
}
