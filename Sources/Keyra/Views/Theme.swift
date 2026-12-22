import KeyraCore
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// Every section has its own pair of colours; white text stays readable on both.
struct Palette {
    let start: Color
    let end: Color

    var gradient: LinearGradient { LinearGradient(colors: [start, end], startPoint: .topLeading, endPoint: .bottomTrailing) }

    static let violet = Palette(start: Color(hex: 0x7A4BF5), end: Color(hex: 0xA13FD0))
    static let blue = Palette(start: Color(hex: 0x2F74DF), end: Color(hex: 0x4B4FD8))
    static let pink = Palette(start: Color(hex: 0xD0408A), end: Color(hex: 0x9A3BB5))
    static let orange = Palette(start: Color(hex: 0xDB5A26), end: Color(hex: 0xCB3352))
    static let teal = Palette(start: Color(hex: 0x0E857B), end: Color(hex: 0x1F6FA3))
}

extension Screen {
    var palette: Palette {
        let index = Self.sections.firstIndex { $0.screens.contains(self) } ?? 0
        return [Palette.violet, .blue, .pink, .orange, .teal][index]
    }

    var artwork: Artwork {
        switch self {
        case .today: .hero
        case .roadmap, .stats: .trophy
        case .findNote, .staff, .exercises, .theory: .reading
        case .scales, .scaleRace: .race
        case .songs, .ear: .listening
        case .rhythm, .dynamics: .dynamics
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

/// The page behind every screen, washed with the section's colours.
struct AppBackground: View {
    let palette: Palette

    var body: some View {
        ZStack {
            Color.canvas
            LinearGradient(colors: [palette.start.opacity(0.22), palette.end.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Wave(level: 0.42, height: 0.07, phase: 0.1).fill(palette.start.opacity(0.08))
            Wave(level: 0.58, height: 0.06, phase: 0.55).fill(palette.end.opacity(0.09))
            Wave(level: 0.74, height: 0.05, phase: 0.3).fill(palette.start.opacity(0.1))
        }
        .ignoresSafeArea()
    }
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
                Wave(level: 0.62, height: 0.14, phase: 0.15).fill(Color.white.opacity(0.1))
                Wave(level: 0.78, height: 0.1, phase: 0.6).fill(Color.white.opacity(0.1))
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
