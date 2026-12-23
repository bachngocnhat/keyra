import KeyraCore
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// Every section has its own pair of colours; white text stays readable on both.
struct Palette: Equatable {
    let start: Color
    let end: Color

    var gradient: LinearGradient { LinearGradient(colors: [start, end], startPoint: .topLeading, endPoint: .bottomTrailing) }

    static let violet = Palette(start: Color(hex: 0x7A4BF5), end: Color(hex: 0xA13FD0))
    static let blue = Palette(start: Color(hex: 0x2F74DF), end: Color(hex: 0x4B4FD8))
    static let pink = Palette(start: Color(hex: 0xD0408A), end: Color(hex: 0x9A3BB5))
    static let orange = Palette(start: Color(hex: 0xDB5A26), end: Color(hex: 0xCB3352))
    static let teal = Palette(start: Color(hex: 0x0E857B), end: Color(hex: 0x1F6FA3))

    private init(_ start: UInt32, _ end: UInt32) { self.init(start: Color(hex: start), end: Color(hex: end)) }
    init(start: Color, end: Color) { self.start = start; self.end = end }

    // One pair per screen, so every corner of the app has its own mood.
    static let sunrise = Palette(0xFF7A3D, 0xE8456B)
    static let lagoon = Palette(0x12A3A0, 0x2F74DF)
    static let indigo = Palette(0x5B5CE6, 0x8A3FD0)
    static let leaf = Palette(0x1FA66A, 0x0E8A7B)
    static let sky = Palette(0x1E9BE0, 0x2F6FDF)
    static let coral = Palette(0xF25F5C, 0xD9437F)
    static let amber = Palette(0xEE8A16, 0xD9532B)
    static let orchid = Palette(0xB847D6, 0x6E4BE8)
    static let rose = Palette(0xE5487A, 0xB33FB0)
    static let aqua = Palette(0x0FA3B1, 0x2A7DE1)
    static let plum = Palette(0x9B4DDB, 0x5D46D6)
    static let night = Palette(0x5A47D1, 0x2A1F7A)
    static let lime = Palette(0x34B55A, 0x138A7B)
    static let flamingo = Palette(0xF0477F, 0xB23ACB)
    static let cherry = Palette(0xE8505B, 0xB83A8E)
    static let dusk = Palette(0x3F51C7, 0x1B7A9C)
    static let pond = Palette(0x23A55A, 0x1C86B8)
    static let peak = Palette(0x7B5BE0, 0xE0628A)
    static let berry = Palette(0xEC4466, 0xF08A3C)
    static let meadow = Palette(0x2E9E6B, 0x3F6FD8)
}

extension Screen {
    var palette: Palette {
        switch self {
        case .today: .violet
        case .roadmap: .sunrise
        case .course: .meadow
        case .stats: .lagoon
        case .findNote: .blue
        case .staff: .indigo
        case .exercises: .leaf
        case .scales: .sky
        case .songs: .coral
        case .rhythm: .amber
        case .chords: .pink
        case .progressions: .orchid
        case .circle: .rose
        case .ear: .aqua
        case .theory: .plum
        case .fallingNotes: .orange
        case .shooter: .night
        case .echo: .aqua
        case .chordTower: .sky
        case .scaleRace: .lime
        case .dynamics: .flamingo
        case .fireflies: .dusk
        case .frog: .pond
        case .mountain: .peak
        case .heartbeat: .berry
        case .freePlay: .teal
        case .studio: .cherry
        }
    }

    /// One line under the screen's name in its banner.
    var tagline: String {
        switch self {
        case .today: L("Bốn việc nhỏ mỗi ngày")
        case .roadmap: L("Từng bước một, từ nốt đầu tiên")
        case .course: L("Mười bài đầu tiên, đọc nhạc và chơi bằng cả hai tay")
        case .stats: L("Nhìn lại quãng đường đã đi")
        case .findNote: L("Tìm phím thật nhanh, quãng tám nào cũng được")
        case .staff: L("Nhìn nốt trên khuông, nhấn đúng phím")
        case .exercises: L("Mỗi ngày một chút cho mười ngón tay")
        case .scales: L("Lên xuống đều tay như leo cầu thang")
        case .songs: L("Chơi giai điệu quen, app chờ bạn từng nốt")
        case .rhythm: L("Nghe một ô nhịp, rồi gõ lại thật đúng")
        case .chords: L("Ba nốt cùng vang lên một lúc")
        case .progressions: L("Vài hợp âm đủ đệm cả trăm bài hát")
        case .circle: L("Bản đồ của các giọng nhạc")
        case .ear: L("Nhắm mắt, lắng nghe, đoán thử")
        case .theory: L("Tám ý ngắn, mỗi ý một câu đố")
        case .fallingNotes: L("Nhấn đúng lúc nốt chạm vạch")
        case .shooter: L("Bắn hạ quái vật bằng tên nốt")
        case .echo: L("Nghe rồi chơi lại y hệt")
        case .chordTower: L("Mỗi hợp âm đúng thêm một tầng")
        case .scaleRace: L("Nhanh và đều thì về nhất")
        case .dynamics: L("Lúc thì thầm, lúc vang to")
        case .fireflies: L("Đom đóm đậu đâu, nhấn ngay phím đó")
        case .frog: L("Đọc nốt trên lá sen để ếch nhảy qua")
        case .mountain: L("Mỗi quãng đúng là một bước lên đỉnh")
        case .heartbeat: L("Tiếng gõ tắt rồi, nhịp vẫn phải đều")
        case .freePlay: L("Chơi gì cũng được, app đoán hợp âm")
        case .studio: L("Ghi lại, nghe lại, chỉnh sửa")
        }
    }

    var artwork: Artwork {
        switch self {
        case .today: .hero
        case .roadmap, .stats: .trophy
        case .findNote: .search
        case .staff: .staff
        case .exercises: .hands
        case .theory, .course: .reading
        case .scales: .stairs
        case .scaleRace: .race
        case .rhythm: .drum
        case .songs, .ear: .listening
        case .dynamics: .dynamics
        case .fireflies: .fireflies
        case .frog: .frog
        case .mountain: .mountain
        case .heartbeat: .heartbeat
        case .chords, .progressions, .circle: .chords
        case .fallingNotes: .falling
        case .shooter: .monsters
        case .echo: .echo
        case .chordTower: .tower
        case .freePlay, .studio: .studio
        }
    }
}

extension AppModel {
    var tint: Color { screen.palette.start }
}

/// Two soft overlapping waves; `phase` shifts them so neighbours differ.
struct Wave: Shape {
    var level = 0.5
    var height = 0.18
    var phase = 0.0

    func path(in rect: CGRect) -> Path {
        var path = Path()
        func y(_ share: Double) -> Double { rect.minY + rect.height * (level + sin((share + phase) * 2 * .pi) * height) }
        path.move(to: CGPoint(x: rect.minX, y: y(0)))
        for step in 1...40 {
            let share = Double(step) / 40
            path.addLine(to: CGPoint(x: rect.minX + rect.width * share, y: y(share)))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// The page behind every screen: the screen's colours, two soft glows and a scatter of little drawings.
/// Nothing here moves, so the page costs nothing while the player is playing.
struct AppBackground: View {
    let palette: Palette

    var body: some View {
        ZStack {
            Color.canvas
            LinearGradient(colors: [palette.start.opacity(0.26), palette.end.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing)
            GeometryReader { geometry in
                let size = geometry.size
                Circle().fill(RadialGradient(colors: [palette.start.opacity(0.3), .clear], center: .center, startRadius: 0, endRadius: size.width * 0.32))
                    .frame(width: size.width * 0.64, height: size.width * 0.64)
                    .position(x: size.width * 0.92, y: size.height * 0.08)
                Circle().fill(RadialGradient(colors: [palette.end.opacity(0.22), .clear], center: .center, startRadius: 0, endRadius: size.width * 0.28))
                    .frame(width: size.width * 0.56, height: size.width * 0.56)
                    .position(x: size.width * 0.02, y: size.height * 0.62)
            }
            Wave(level: 0.58, height: 0.06, phase: 0.55).fill(palette.end.opacity(0.08))
            Wave(level: 0.74, height: 0.05, phase: 0.3).fill(palette.start.opacity(0.1))
            Doodles(palette: palette)
        }
        .ignoresSafeArea()
    }
}

/// Notes, stars, sparkles, rings and squiggles scattered thinly over a page.
struct Doodles: View {
    let palette: Palette
    var opacity = 0.32
    var count = 26
    /// Drawings start this far across, so text on the left stays clear.
    var startX = 0.0

    var body: some View {
        Canvas { context, size in
            let colors = [palette.start, Draw.sun, Draw.coral, Draw.mint, Draw.sky, palette.end, Draw.grape]
            for index in 0..<count {
                // Repeatable scatter, a little denser near the edges where content rarely sits.
                let a = Double((index * 73 + 11) % 97) / 97, b = Double((index * 41 + 7) % 89) / 89
                let spread = a < 0.5 ? a * a * 2 : 1 - (1 - a) * (1 - a) * 2
                let x = (startX + spread * (1 - startX)) * size.width
                let y = b * size.height
                let color = colors[index % colors.count].opacity(opacity)
                let scale = 0.7 + Double(index % 4) * 0.25
                var board = context
                board.translateBy(x: x, y: y)
                board.rotate(by: .degrees(Double((index * 37) % 60) - 30))
                switch index % 6 {
                case 0: Draw.note(in: board, x: 0, y: 0, size: 26 * scale, color: color, tilt: 0)
                case 1: Draw.star(in: board, x: 0, y: 0, radius: 10 * scale, color: color)
                case 2: Draw.sparkle(in: board, x: 0, y: 0, radius: 9 * scale, color: color)
                case 3: board.stroke(Draw.circle(0, 0, 7 * scale), with: .color(color), lineWidth: 3)
                case 4: Draw.note(in: board, x: 0, y: 0, size: 24 * scale, color: color, tilt: 0, double: true)
                default: Draw.squiggle(in: board, x: 0, y: 0, width: 30 * scale, color: color)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A slim coloured header with the screen's name, a line about it and a small drawing.
struct ScreenBanner<Accessory: View>: View {
    @Environment(AppModel.self) private var model
    var detail: String?
    @ViewBuilder var accessory: Accessory

    var body: some View {
        let screen = model.screen
        HStack(spacing: 16) {
            Image(systemName: screen.icon)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(screen.palette.end)
                .frame(width: 48, height: 48)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 15))
                .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(screen.title).font(.system(size: 26, weight: .heavy, design: .rounded))
                Text(detail ?? screen.tagline).font(.callout.weight(.medium)).opacity(0.9).lineLimit(1)
            }
            .foregroundStyle(Color.white)
            Spacer(minLength: 8)
            accessory
            ArtworkView(artwork: screen.artwork).frame(width: 140, height: 86).bobbing()
        }
        .padding(.leading, 18)
        .padding(.trailing, 10)
        .frame(height: 92)
        .background {
            ZStack {
                screen.palette.gradient
                Wave(level: 0.66, height: 0.16, phase: 0.2).fill(Color.white.opacity(0.1))
                Doodles(palette: Palette(start: .white, end: .white), opacity: 0.22, count: 8, startX: 0.5)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .shadow(color: screen.palette.end.opacity(0.3), radius: 12, y: 6)
    }
}

extension ScreenBanner where Accessory == EmptyView {
    init(detail: String? = nil) { self.init(detail: detail) { EmptyView() } }
}

/// A coloured banner with waves and an illustration.
struct HeroCard<Content: View>: View {
    let palette: Palette
    let artwork: Artwork
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 14) { content }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            ArtworkView(artwork: artwork).frame(width: 270, height: 200).bobbing()
        }
        .padding(.horizontal, 30)
        .padding(.vertical, 18)
        .background {
            ZStack {
                palette.gradient
                Circle().fill(Color.white.opacity(0.08)).frame(width: 260).offset(x: -260, y: -120)
                Wave(level: 0.62, height: 0.14, phase: 0.15).fill(Color.white.opacity(0.1))
                Wave(level: 0.78, height: 0.1, phase: 0.6).fill(Color.white.opacity(0.1))
                Doodles(palette: Palette(start: .white, end: .white), opacity: 0.2, count: 10, startX: 0.45)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28))
        }
        .shadow(color: palette.end.opacity(0.35), radius: 18, y: 8)
    }
}

/// A big rounded call to action.
struct PillButtonStyle: ButtonStyle {
    /// On a coloured banner the button is white with coloured text.
    var palette: Palette
    var isInverted = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.bold())
            .foregroundStyle(isInverted ? palette.end : Color.white)
            .padding(.horizontal, 26)
            .padding(.vertical, 13)
            .background {
                if isInverted { Capsule().fill(Color.white) } else { Capsule().fill(palette.gradient) }
            }
            .shadow(color: palette.end.opacity(configuration.isPressed ? 0.1 : 0.4), radius: configuration.isPressed ? 3 : 10, y: configuration.isPressed ? 1 : 5)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// Lifts slightly under the pointer.
struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Lift(label: configuration.label, isPressed: configuration.isPressed) }

    private struct Lift<Label: View>: View {
        let label: Label
        let isPressed: Bool
        @State private var isHovered = false

        var body: some View {
            label
                .contentShape(Rectangle())
                .scaleEffect(isPressed ? 0.98 : isHovered ? 1.02 : 1)
                .animation(.snappy(duration: 0.18), value: isHovered)
                .animation(.snappy(duration: 0.12), value: isPressed)
                .onHover { isHovered = $0 }
        }
    }
}

/// The section icon on a small coloured tile.
struct IconTile: View {
    let screen: Screen
    var size = 24.0

    var body: some View {
        Image(systemName: screen.icon)
            .font(.system(size: size * 0.52, weight: .semibold))
            .foregroundStyle(Color.white)
            .frame(width: size, height: size)
            .background(screen.palette.gradient, in: RoundedRectangle(cornerRadius: size * 0.3))
    }
}

struct ProgressRing: View {
    let value: Double
    let palette: Palette
    var width = 10.0

    var body: some View {
        ZStack {
            Circle().stroke(palette.start.opacity(0.16), lineWidth: width)
            Circle().trim(from: 0, to: min(max(value, 0), 1))
                .stroke(palette.gradient, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.snappy(duration: 0.5), value: value)
        }
        .padding(width / 2)
    }
}

/// A short burst of paper notes when something is finished.
struct Confetti: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var isDone = false

    var body: some View {
        if !reduceMotion, !isDone {
            TimelineView(.animation) { timeline in
                let time = timeline.date.timeIntervalSince(start)
                Canvas { context, size in Self.draw(in: context, size: size, time: time) }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task {
                start = Date()
                try? await Task.sleep(for: .seconds(3.5))
                isDone = true
            }
        }
    }

    private static func draw(in context: GraphicsContext, size: CGSize, time: Double) {
        let colors = [Draw.sun, Draw.coral, Draw.mint, Draw.sky, Draw.grape]
        for index in 0..<70 {
            // Cheap, repeatable scatter.
            let a = Double((index * 73) % 101) / 101, b = Double((index * 37) % 89) / 89
            let fall = time * (0.28 + b * 0.25) - a * 0.35
            guard fall > 0, fall < 1.1 else { continue }
            var piece = context
            piece.opacity = min(1, max(0, 3.4 - time))
            piece.translateBy(x: (Double(index) + 0.5) / 70 * size.width + sin(time * 3 + a * 6) * 14, y: fall * size.height)
            piece.rotate(by: .degrees(time * 200 * (a - 0.5) + b * 180))
            piece.fill(Draw.box(-5, -3.5, 10, 7, index % 3 == 0 ? 3.5 : 1.5), with: .color(colors[index % colors.count]))
        }
    }
}

private struct Bobbing: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isUp = false

    func body(content: Content) -> some View {
        content
            .offset(y: isUp ? -4 : 4)
            .animation(reduceMotion ? nil : .easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: isUp)
            .onAppear { if !reduceMotion { isUp = true } }
    }
}

/// Screens slide up gently when opened.
private struct Entrance: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .opacity(isShown ? 1 : 0)
            .offset(y: isShown || reduceMotion ? 0 : 18)
            .animation(.snappy(duration: 0.35), value: isShown)
            .onAppear { isShown = true }
    }
}

extension View {
    func entrance() -> some View { modifier(Entrance()) }

    func bobbing() -> some View { modifier(Bobbing()) }

    /// A raised rounded panel.
    func card(padding: Double = 18, radius: Double = 22) -> some View {
        self.padding(padding)
            .background(.background, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Color.primary.opacity(0.06), lineWidth: 1))
            .shadow(color: .black.opacity(0.08), radius: 12, y: 5)
    }

    /// The dark stage used behind moving game pieces.
    func stage(_ palette: Palette) -> some View {
        self.background {
            LinearGradient(colors: [Color(hex: 0x1C1838), Color(hex: 0x33265E)], startPoint: .top, endPoint: .bottom)
            Wave(level: 0.8, height: 0.06, phase: 0.2).fill(palette.start.opacity(0.35))
            Wave(level: 0.88, height: 0.05, phase: 0.65).fill(palette.end.opacity(0.4))
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }
}
