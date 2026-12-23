import KeyraCore
import SwiftUI

/// Illustrations drawn in code, on a 240 × 180 board, so they stay sharp at any size.
enum Artwork: Hashable {
    case hero, reading, listening, falling, monsters, echo, tower, race, dynamics, studio, chords, trophy
    case search, staff, hands, stairs, drum
    case fireflies, frog, mountain, heartbeat, plugin
    case unplugged, plugged
}


struct ArtworkView: View {
    let artwork: Artwork

    var body: some View {
        Canvas { context, size in
            var board = context
            let scale = min(size.width / 240, size.height / 180)
            board.translateBy(x: (size.width - 240 * scale) / 2, y: (size.height - 180 * scale) / 2)
            board.scaleBy(x: scale, y: scale)
            artwork.draw(in: board)
        }
        .accessibilityHidden(true)
    }
}

/// Mèo, the tuxedo cat that keeps the learner company.
struct MascotView: View {
    var mood = Mood.calm
    /// Off for pictures that must hold still, such as a PDF.
    var isAnimated = true
    /// The phase of its steps while walking.
    var walk: Double?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isAnimated || reduceMotion)) { timeline in
            let time = isAnimated && !reduceMotion ? timeline.date.timeIntervalSinceReferenceDate : nil
            Canvas { context, size in
                var board = context
                let scale = min(size.width, size.height) / 110
                board.translateBy(x: size.width / 2, y: size.height / 2 + 4 * scale)
                board.scaleBy(x: scale, y: scale)
                if [.happy, .excited, .proud].contains(mood) {
                    let twinkle = time.map { 1 + sin($0 * 5) * 0.25 } ?? 1
                    Draw.sparkle(in: board, x: -46, y: -40, radius: 9 * twinkle, color: Draw.sun)
                    Draw.sparkle(in: board, x: 48, y: -30, radius: 7 / twinkle, color: Draw.mint)
                    Draw.sparkle(in: board, x: 44, y: 26, radius: 5 * twinkle, color: Draw.coral)
                }
                Self.move(&board, mood: mood, time: time, walk: walk)
                Draw.cat(in: board, mood: mood, time: time, walk: walk)
            }
        }
        .accessibilityHidden(true)
    }

    /// How the whole cat moves for each mood: a hop when happy, a jolt when startled, a sway to the music.
    static func move(_ board: inout GraphicsContext, mood: Mood, time: Double?, walk: Double?) {
        guard let t = time else { return }
        if let walk {
            board.translateBy(x: 0, y: -abs(sin(walk)) * 3)
            board.rotate(by: .degrees(sin(walk) * 3))
            return
        }
        switch mood {
        case .happy:
            board.translateBy(x: 0, y: -abs(sin(t * 7)) * 4)
        case .excited:
            board.translateBy(x: 0, y: -abs(sin(t * 9)) * 9)
        case .surprised:
            board.translateBy(x: sin(t * 40) * 1.6, y: -2)
        case .sad:
            board.translateBy(x: 0, y: 3)
            board.rotate(by: .degrees(-4))
        case .listening:
            board.translateBy(x: 0, y: 40)
            board.rotate(by: .degrees(sin(t * 3.2) * 7))
            board.translateBy(x: 0, y: -40)
        case .thinking:
            board.translateBy(x: 0, y: 40)
            board.rotate(by: .degrees(6))
            board.translateBy(x: 0, y: -40)
        case .proud:
            board.scaleBy(x: 1 + sin(t * 2) * 0.015, y: 1 + sin(t * 2) * 0.015)
        default:
            break
        }
    }
}

/// Reusable drawing pieces.
enum Draw {
    static let ink = Color(hex: 0x2B2350)
    static let sun = Color(hex: 0xFFC94D)
    static let coral = Color(hex: 0xFF7A6B)
    static let mint = Color(hex: 0x4FD6B0)
    static let sky = Color(hex: 0x5FB4FF)
    static let grape = Color(hex: 0x9B7BFF)
    static let cream = Color(hex: 0xFFF6E6)

    /// A five-pointed star with rounded look.
    static func star(in context: GraphicsContext, x: Double, y: Double, radius: Double, color: Color) {
        var path = Path()
        for index in 0..<10 {
            let angle = Double(index) * .pi / 5 - .pi / 2
            let r = index % 2 == 0 ? radius : radius * 0.48
            let point = CGPoint(x: x + cos(angle) * r, y: y + sin(angle) * r)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        context.fill(path, with: .color(color))
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: radius * 0.25, lineJoin: .round))
    }

    /// A four-pointed twinkle.
    static func sparkle(in context: GraphicsContext, x: Double, y: Double, radius: Double, color: Color) {
        var path = Path()
        path.move(to: CGPoint(x: x, y: y - radius))
        path.addQuadCurve(to: CGPoint(x: x + radius, y: y), control: CGPoint(x: x + radius * 0.15, y: y - radius * 0.15))
        path.addQuadCurve(to: CGPoint(x: x, y: y + radius), control: CGPoint(x: x + radius * 0.15, y: y + radius * 0.15))
        path.addQuadCurve(to: CGPoint(x: x - radius, y: y), control: CGPoint(x: x - radius * 0.15, y: y + radius * 0.15))
        path.addQuadCurve(to: CGPoint(x: x, y: y - radius), control: CGPoint(x: x - radius * 0.15, y: y - radius * 0.15))
        context.fill(path, with: .color(color))
    }

    /// A playful wavy stroke.
    static func squiggle(in context: GraphicsContext, x: Double, y: Double, width: Double, color: Color) {
        var path = Path()
        path.move(to: CGPoint(x: x - width / 2, y: y))
        let step = width / 4
        for index in 0..<4 {
            let start = x - width / 2 + Double(index) * step
            path.addQuadCurve(to: CGPoint(x: start + step, y: y), control: CGPoint(x: start + step / 2, y: y + (index % 2 == 0 ? -step * 0.7 : step * 0.7)))
        }
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
    }

    static func circle(_ x: Double, _ y: Double, _ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }

    static func box(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ radius: Double) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: radius)
    }

    static func shade(_ top: Color, _ bottom: Color, from: Double, to: Double) -> GraphicsContext.Shading {
        .linearGradient(Gradient(colors: [top, bottom]), startPoint: CGPoint(x: 0, y: from), endPoint: CGPoint(x: 0, y: to))
    }

    static func curve(_ start: CGPoint, _ control1: CGPoint, _ control2: CGPoint, _ end: CGPoint) -> Path {
        var path = Path()
        path.move(to: start)
        path.addCurve(to: end, control1: control1, control2: control2)
        return path
    }

    static func note(in context: GraphicsContext, x: Double, y: Double, size: Double, color: Color, tilt: Double = -12, double: Bool = false) {
        var board = context
        board.translateBy(x: x, y: y)
        board.rotate(by: .degrees(tilt))
        board.scaleBy(x: size / 40, y: size / 40)
        let round = StrokeStyle(lineWidth: 4, lineCap: .round)
        func head(_ x: Double) {
            board.fill(Path(ellipseIn: CGRect(x: x - 9, y: 8, width: 18, height: 14)), with: .color(color))
            var stem = Path()
            stem.move(to: CGPoint(x: x + 7, y: 14))
            stem.addLine(to: CGPoint(x: x + 7, y: -18))
            board.stroke(stem, with: .color(color), style: round)
        }
        if double {
            head(-12)
            head(12)
            var beam = Path()
            beam.move(to: CGPoint(x: -5, y: -17))
            beam.addLine(to: CGPoint(x: 19, y: -17))
            board.stroke(beam, with: .color(color), style: StrokeStyle(lineWidth: 8, lineCap: .round))
        } else {
            head(0)
            board.stroke(curve(CGPoint(x: 7, y: -18), CGPoint(x: 9, y: -8), CGPoint(x: 22, y: -8), CGPoint(x: 18, y: 5)), with: .color(color), style: round)
        }
    }

    /// Centred on the body, about 90 points tall.
    static let fur = Color(hex: 0x25222E)
    static let furLight = Color(hex: 0x403A52)
    static let bib = Color(hex: 0xFDFBF7)
    static let nose = Color(hex: 0xFF8FA3)

    /// Mèo, the tuxedo cat that keeps the learner company: black coat, white bib, muzzle and socks,
    /// a red bow tie and a cheeky look. Drawn around (0, 0) on a board about 110 wide.
    /// `time` (seconds) brings it to life: the tail sways and the eyes blink. `walk` is the phase of its steps.
    static func cat(in context: GraphicsContext, mood: Mood, headphones: Bool = true, time: Double? = nil, walk: Double? = nil) {
        let t = time ?? 0
        let round = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
        let white = StrokeStyle(lineWidth: 3.2, lineCap: .round)
        let rim = Color(hex: 0x8C83A8).opacity(0.55)
        let iris = Color(hex: 0xC7E85A)
        let blinks: Set<Mood> = [.calm, .sad, .surprised, .thinking]
        let isBlinking = time != nil && blinks.contains(mood) && (t + 1.3).truncatingRemainder(dividingBy: 4.3) < 0.14
        func text(_ string: String, _ x: Double, _ y: Double, _ size: Double, _ color: Color) {
            context.draw(Text(string).font(.system(size: size, weight: .heavy, design: .rounded)).foregroundStyle(color), at: CGPoint(x: x, y: y))
        }
        func arm(to end: CGPoint, from start: CGPoint, bend: CGPoint) {
            var path = Path()
            path.move(to: start)
            path.addQuadCurve(to: end, control: bend)
            context.stroke(path, with: .color(rim), style: StrokeStyle(lineWidth: 13, lineCap: .round))
            context.stroke(path, with: .color(fur), style: StrokeStyle(lineWidth: 10, lineCap: .round))
            context.fill(circle(end.x, end.y - 3, 7.5), with: .color(bib))
            for dx in [-3.5, 0, 3.5] {
                context.stroke(Path { $0.move(to: CGPoint(x: end.x + dx, y: end.y - 9.5)); $0.addLine(to: CGPoint(x: end.x + dx, y: end.y - 6.5)) },
                               with: .color(nose), lineWidth: 1.3)
            }
        }

        // Tail, curling up behind on the right, with a white tip; it sways while the cat is alive.
        let sway = time == nil ? 0 : sin(t * (walk != nil ? 7 : mood == .excited ? 5 : 1.8)) * (mood == .sleepy ? 2 : 8)
        var tail = Path()
        tail.move(to: CGPoint(x: 20, y: 38))
        tail.addCurve(to: CGPoint(x: 46 + sway, y: -6), control1: CGPoint(x: 52, y: 40), control2: CGPoint(x: 58 + sway * 0.6, y: 10))
        tail.addQuadCurve(to: CGPoint(x: 40 + sway * 1.3, y: -18), control: CGPoint(x: 40 + sway, y: -14))
        context.stroke(tail, with: .color(rim), style: StrokeStyle(lineWidth: 12, lineCap: .round))
        context.stroke(tail, with: .color(fur), style: StrokeStyle(lineWidth: 9, lineCap: .round))
        context.fill(circle(41 + sway * 1.3, -16, 4.6), with: .color(bib))
        // Body, sitting, with a white bib; asleep it breathes.
        let breath = mood == .sleepy && time != nil ? sin(t * 2.2) * 1.5 : 0
        let body = Path(ellipseIn: CGRect(x: -29 - breath, y: 2 - breath, width: 58 + breath * 2, height: 44 + breath))
        context.stroke(body, with: .color(rim), lineWidth: 3)
        context.fill(body, with: shade(furLight, fur, from: 2, to: 46))
        var chest = Path()
        chest.move(to: CGPoint(x: -14, y: 6))
        chest.addQuadCurve(to: CGPoint(x: 0, y: 40), control: CGPoint(x: -18, y: 32))
        chest.addQuadCurve(to: CGPoint(x: 14, y: 6), control: CGPoint(x: 18, y: 32))
        chest.closeSubpath()
        context.fill(chest, with: .color(bib))
        // White socks, stepping in turn while walking.
        let step = walk.map { sin($0) } ?? 0
        let raised: Set<Mood> = [.happy, .excited]
        if !raised.contains(mood) || walk != nil {
            context.fill(Path(ellipseIn: CGRect(x: -20, y: 36 - max(step, 0) * 7, width: 16, height: 10)), with: .color(bib))
        }
        if mood != .excited || walk != nil {
            context.fill(Path(ellipseIn: CGRect(x: 4, y: 36 - max(-step, 0) * 7, width: 16, height: 10)), with: .color(bib))
        }
        // Ears: pricked up, tall when startled, folded down when sad.
        for side in [-1.0, 1.0] {
            var ear = Path(), inner = Path()
            if mood == .sad {
                ear.move(to: CGPoint(x: side * 22, y: -40)); ear.addLine(to: CGPoint(x: side * 50, y: -40)); ear.addLine(to: CGPoint(x: side * 34, y: -24))
                inner.move(to: CGPoint(x: side * 27, y: -37)); inner.addLine(to: CGPoint(x: side * 43, y: -38)); inner.addLine(to: CGPoint(x: side * 34, y: -29))
            } else {
                let tall = mood == .surprised ? 6.0 : 0
                ear.move(to: CGPoint(x: side * 36, y: -26)); ear.addLine(to: CGPoint(x: side * 32, y: -60 - tall)); ear.addLine(to: CGPoint(x: side * 10, y: -42))
                inner.move(to: CGPoint(x: side * 31, y: -32)); inner.addLine(to: CGPoint(x: side * 30, y: -51 - tall)); inner.addLine(to: CGPoint(x: side * 17, y: -41))
            }
            ear.closeSubpath(); inner.closeSubpath()
            context.stroke(ear, with: .color(rim), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
            context.fill(ear, with: .color(fur))
            context.fill(inner, with: .color(nose.opacity(0.85)))
        }
        // Head, round and big, with the tuxedo blaze and a white muzzle.
        let head = Path(ellipseIn: CGRect(x: -38, y: -46, width: 76, height: 56))
        context.stroke(head, with: .color(rim), lineWidth: 3)
        context.fill(head, with: shade(furLight, fur, from: -46, to: 10))
        var blaze = Path()
        blaze.move(to: CGPoint(x: -3, y: -40))
        blaze.addQuadCurve(to: CGPoint(x: -15, y: -6), control: CGPoint(x: -4, y: -16))
        blaze.addLine(to: CGPoint(x: 15, y: -6))
        blaze.addQuadCurve(to: CGPoint(x: 3, y: -40), control: CGPoint(x: 4, y: -16))
        blaze.closeSubpath()
        context.fill(blaze, with: .color(bib))
        context.fill(Path(ellipseIn: CGRect(x: -21, y: -14, width: 42, height: 24)), with: .color(bib))
        // Bow tie, slightly crooked, as a cat would wear it.
        var tie = context
        tie.translateBy(x: 0, y: 8)
        tie.rotate(by: .degrees(-8))
        var bow = Path()
        bow.move(to: CGPoint(x: 0, y: 0)); bow.addLine(to: CGPoint(x: -13, y: -7)); bow.addLine(to: CGPoint(x: -13, y: 7)); bow.closeSubpath()
        bow.move(to: CGPoint(x: 0, y: 0)); bow.addLine(to: CGPoint(x: 13, y: -7)); bow.addLine(to: CGPoint(x: 13, y: 7)); bow.closeSubpath()
        tie.fill(bow, with: .color(Color(hex: 0xE5484D)))
        tie.fill(box(-3.5, -3.5, 7, 7, 2), with: .color(Color(hex: 0xB3262B)))

        // Eyes.
        func closed(_ x: Double, smiling: Bool) {
            // ^ when smiling, a sleepy curve otherwise.
            let dip = smiling ? -8.0 : 5.0
            context.stroke(curve(CGPoint(x: x - 7, y: -20), CGPoint(x: x - 4, y: -20 + dip), CGPoint(x: x + 4, y: -20 + dip), CGPoint(x: x + 7, y: -20)),
                           with: .color(bib), style: white)
        }
        func open(_ x: Double, pupil: CGPoint, size: Double = 1, pupilWidth: Double = 6) {
            context.fill(Path(ellipseIn: CGRect(x: x - 8 * size, y: -21 - 9 * size, width: 16 * size, height: 18 * size)), with: .color(iris))
            context.fill(Path(ellipseIn: CGRect(x: x + pupil.x - pupilWidth / 2, y: -21 + pupil.y - 6.5, width: pupilWidth, height: 13)), with: .color(ink))
            context.fill(circle(x + pupil.x + 2, -25 + pupil.y, 1.8), with: .color(.white))
        }
        func brow(_ x: Double, raise: Double, tilt: Double) {
            context.stroke(curve(CGPoint(x: x - 8, y: -36 - raise + tilt), CGPoint(x: x - 4, y: -40 - raise), CGPoint(x: x + 3, y: -40 - raise), CGPoint(x: x + 8, y: -37 - raise - tilt)),
                           with: .color(bib.opacity(0.9)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        }
        for side in [-1.0, 1.0] {
            let x = side * 15
            if isBlinking { closed(x, smiling: false); continue }
            switch mood {
            case .happy:
                closed(x, smiling: true)
            case .excited:
                // Star-struck.
                star(in: context, x: x, y: -21, outer: 9.5, inner: 4, color: sun)
            case .calm:
                open(x, pupil: CGPoint(x: 2.5, y: 0))
                if side > 0 { brow(x, raise: 0, tilt: 0) }
            case .sad:
                open(x, pupil: CGPoint(x: 0, y: 3), size: 0.95)
                brow(x, raise: -2, tilt: side * 4)
            case .surprised:
                context.fill(Path(ellipseIn: CGRect(x: x - 10, y: -32, width: 20, height: 22)), with: .color(iris))
                context.fill(circle(x, -21, 3), with: .color(ink))
                context.fill(circle(x + 2.5, -25, 1.6), with: .color(.white))
                brow(x, raise: 5, tilt: 0)
            case .sleepy, .listening:
                closed(x, smiling: false)
            case .thinking:
                open(x, pupil: CGPoint(x: -1.5, y: -3.5))
                if side < 0 { brow(x, raise: 3, tilt: 0) }
            case .proud:
                // Half-closed, very pleased with itself.
                open(x, pupil: CGPoint(x: 0, y: 2))
                context.fill(Path(CGRect(x: x - 9, y: -32, width: 18, height: 11)), with: .color(fur))
                context.stroke(Path { $0.move(to: CGPoint(x: x - 8, y: -21)); $0.addLine(to: CGPoint(x: x + 8, y: -21)) }, with: .color(bib), style: white)
            case .wink:
                if side < 0 { closed(x, smiling: true) } else { open(x, pupil: CGPoint(x: 0, y: 0)); brow(x, raise: 2, tilt: 0) }
            }
        }
        if mood == .sad {
            var tear = Path()
            tear.move(to: CGPoint(x: -21, y: -12))
            tear.addQuadCurve(to: CGPoint(x: -21, y: -2), control: CGPoint(x: -26, y: -5))
            tear.addQuadCurve(to: CGPoint(x: -21, y: -12), control: CGPoint(x: -16, y: -5))
            context.fill(tear, with: .color(sky))
        }
        // Blush, nose and mouth.
        for side in [-1.0, 1.0] {
            let glow = [.excited, .proud, .wink].contains(mood) ? 0.8 : 0.55
            context.fill(Path(ellipseIn: CGRect(x: side * 13 - 4, y: -6, width: 8, height: 5)), with: .color(coral.opacity(glow)))
        }
        var snout = Path()
        snout.move(to: CGPoint(x: -3.5, y: -9)); snout.addLine(to: CGPoint(x: 3.5, y: -9)); snout.addLine(to: CGPoint(x: 0, y: -5)); snout.closeSubpath()
        context.fill(snout, with: .color(nose))
        func grin(_ width: Double, _ depth: Double) {
            var mouth = Path()
            mouth.move(to: CGPoint(x: -width, y: -3))
            mouth.addQuadCurve(to: CGPoint(x: width, y: -3), control: CGPoint(x: 0, y: depth))
            mouth.closeSubpath()
            context.fill(mouth, with: .color(Color(hex: 0x7A2E3E)))
            context.fill(Path(ellipseIn: CGRect(x: -3, y: depth / 2 - 6, width: 7, height: 7)), with: .color(nose))
        }
        func smile(_ width: Double) {
            context.stroke(curve(CGPoint(x: 0, y: -5), CGPoint(x: -1, y: -1), CGPoint(x: -width + 2, y: -1), CGPoint(x: -width, y: -4)), with: .color(ink), style: round)
            context.stroke(curve(CGPoint(x: 0, y: -5), CGPoint(x: 1, y: -1), CGPoint(x: width - 2, y: -1), CGPoint(x: width, y: -4)), with: .color(ink), style: round)
        }
        switch mood {
        case .happy: grin(8, 12)
        case .excited: grin(10, 16)
        case .calm:
            // A lopsided smirk.
            context.stroke(curve(CGPoint(x: 0, y: -5), CGPoint(x: -1, y: -1), CGPoint(x: -5, y: -1), CGPoint(x: -7, y: -3)), with: .color(ink), style: round)
            context.stroke(curve(CGPoint(x: 0, y: -5), CGPoint(x: 2, y: 0), CGPoint(x: 7, y: 0), CGPoint(x: 9, y: -5)), with: .color(ink), style: round)
        case .sad:
            context.stroke(curve(CGPoint(x: -6, y: 2), CGPoint(x: -3, y: -3), CGPoint(x: 3, y: -3), CGPoint(x: 6, y: 2)), with: .color(ink), style: round)
        case .surprised:
            context.fill(Path(ellipseIn: CGRect(x: -3.5, y: -3, width: 7, height: 8)), with: .color(Color(hex: 0x7A2E3E)))
        case .sleepy:
            context.fill(Path(ellipseIn: CGRect(x: -2.5, y: -3, width: 5, height: 4 + (time == nil ? 0 : sin(t * 2.2) * 1.2))), with: .color(Color(hex: 0x7A2E3E)))
        case .listening, .proud: smile(mood == .proud ? 9 : 6)
        case .thinking:
            context.stroke(curve(CGPoint(x: -5, y: -1), CGPoint(x: -2, y: -3), CGPoint(x: 2, y: 1), CGPoint(x: 6, y: -2)), with: .color(ink), style: round)
        case .wink:
            smile(8)
            context.fill(Path(ellipseIn: CGRect(x: 2, y: -2, width: 6, height: 6)), with: .color(nose))
        }
        // Whiskers, twitching now and then.
        let twitch = time == nil ? 0 : max(0, sin(t * 9)) * (t.truncatingRemainder(dividingBy: 6) < 0.7 ? 2.5 : 0)
        for side in [-1.0, 1.0] {
            for (offset, droop) in [(-3.0, -5.0), (0.0, 0.0), (3.0, 5.0)] {
                var whisker = Path()
                whisker.move(to: CGPoint(x: side * 16, y: -5 + offset))
                whisker.addQuadCurve(to: CGPoint(x: side * 44, y: -8 + offset + droop + (mood == .sad ? 6 : 0) - twitch),
                                     control: CGPoint(x: side * 30, y: -9 + offset))
                context.stroke(whisker, with: .color(Color(hex: 0xC9C4D8)), lineWidth: 1.2)
            }
        }
        // Headphones over the ears.
        if headphones {
            context.stroke(curve(CGPoint(x: -38, y: -14), CGPoint(x: -40, y: -64), CGPoint(x: 40, y: -64), CGPoint(x: 38, y: -14)), with: .color(ink), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            context.fill(box(-46, -26, 13, 24, 6), with: .color(coral))
            context.fill(box(33, -26, 13, 24, 6), with: .color(coral))
        }
        // Paws in front of everything: a wave, both up, or one at the chin.
        if walk == nil {
            switch mood {
            case .happy:
                arm(to: CGPoint(x: -55, y: -2), from: CGPoint(x: -22, y: 16), bend: CGPoint(x: -46, y: 18))
            case .excited:
                let pump = time == nil ? 0 : sin(t * 12) * 3
                arm(to: CGPoint(x: -52, y: -24 + pump), from: CGPoint(x: -22, y: 16), bend: CGPoint(x: -48, y: 10))
                arm(to: CGPoint(x: 52, y: -24 - pump), from: CGPoint(x: 22, y: 16), bend: CGPoint(x: 48, y: 10))
            case .thinking:
                arm(to: CGPoint(x: 10, y: 10), from: CGPoint(x: 22, y: 24), bend: CGPoint(x: 28, y: 12))
            default:
                break
            }
        }
        // Little signs over the head.
        switch mood {
        case .surprised:
            text("!", 44, -56, 22, coral)
        case .thinking:
            text("?", 46, -54, 20, sun)
        case .sleepy:
            let drift = time == nil ? 0 : (t * 0.6).truncatingRemainder(dividingBy: 1)
            text("z", 40 + drift * 6, -48 - drift * 14, 12, sky.opacity(1 - drift * 0.6))
            text("Z", 50 + drift * 6, -62 - drift * 14, 16, sky.opacity(1 - drift * 0.6))
        case .listening:
            for (index, color) in [(0, mint), (1, sun)] {
                let drift = time == nil ? Double(index) * 0.5 : (t * 0.5 + Double(index) * 0.5).truncatingRemainder(dividingBy: 1)
                let x = (index == 0 ? -50.0 : 48) + sin(drift * 6) * 3, y = -40 - drift * 22
                context.fill(Path(ellipseIn: CGRect(x: x - 4, y: y, width: 7, height: 5.5)), with: .color(color.opacity(1 - drift * 0.7)))
                context.stroke(Path { $0.move(to: CGPoint(x: x + 2.6, y: y + 2)); $0.addLine(to: CGPoint(x: x + 2.6, y: y - 11)) }, with: .color(color.opacity(1 - drift * 0.7)), lineWidth: 1.6)
            }
        case .proud:
            // A small golden crown between the ears.
            var crown = Path()
            crown.move(to: CGPoint(x: -14, y: -50))
            for (x, y) in [(-14.0, -64.0), (-7, -56), (0, -68), (7, -56), (14, -64), (14, -50)] { crown.addLine(to: CGPoint(x: x, y: y)) }
            crown.closeSubpath()
            context.fill(crown, with: .color(sun))
            context.stroke(crown, with: .color(Color(hex: 0xD9971E)), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
            for x in [-14.0, 0, 14] { context.fill(circle(x, x == 0 ? -68 : -64, 2.2), with: .color(coral)) }
        default:
            break
        }
    }

    /// A five-pointed star centred on a point.
    static func star(in context: GraphicsContext, x: Double, y: Double, outer: Double, inner: Double, color: Color) {
        var path = Path()
        for index in 0..<10 {
            let angle = Double(index) * .pi / 5 - .pi / 2
            let radius = index % 2 == 0 ? outer : inner
            let point = CGPoint(x: x + cos(angle) * radius, y: y + sin(angle) * radius)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        context.fill(path, with: .color(color))
    }

    /// A keyboard bent along an arch.
    static func archedKeys(in context: GraphicsContext, center: CGPoint, radius: Double, depth: Double, count: Int, spread: Double) {
        func point(_ angle: Double, _ radius: Double) -> CGPoint {
            CGPoint(x: center.x + sin(angle) * radius, y: center.y - cos(angle) * radius)
        }
        func key(_ from: Double, _ to: Double, _ inner: Double, _ color: Color) {
            var path = Path()
            path.move(to: point(from, radius))
            path.addLine(to: point(to, radius))
            path.addLine(to: point(to, inner))
            path.addLine(to: point(from, inner))
            path.closeSubpath()
            context.fill(path, with: .color(color))
        }
        let step = spread / Double(count)
        key(-spread / 2 - 0.015, spread / 2 + 0.015, radius - depth - 5, ink)
        for index in 0..<count {
            let start = -spread / 2 + Double(index) * step
            key(start + 0.004, start + step - 0.004, radius - depth, index == count / 2 - 2 ? sun : index == count / 2 + 2 ? mint : .white)
        }
        for index in 1..<count where [1, 2, 4, 5, 6].contains(index % 7) {
            let middle = -spread / 2 + Double(index) * step
            key(middle - step * 0.28, middle + step * 0.28, radius - depth * 0.6, ink)
        }
    }

    static func monster(in context: GraphicsContext, x: Double, y: Double, radius: Double, color: Color) {
        var body = Path()
        body.move(to: CGPoint(x: x - radius, y: y + radius * 0.8))
        body.addCurve(to: CGPoint(x: x + radius, y: y + radius * 0.8),
                      control1: CGPoint(x: x - radius * 1.1, y: y - radius * 1.7), control2: CGPoint(x: x + radius * 1.1, y: y - radius * 1.7))
        // Wavy feet
        for step in 0..<3 {
            let right = x + radius - Double(step) * radius * 2 / 3
            body.addQuadCurve(to: CGPoint(x: right - radius * 2 / 3, y: y + radius * 0.8), control: CGPoint(x: right - radius / 3, y: y + radius * 1.35))
        }
        body.closeSubpath()
        context.fill(body, with: .color(color))
        for side in [-1.0, 1.0] {
            context.fill(circle(x + side * radius * 0.36, y - radius * 0.35, radius * 0.24), with: .color(.white))
            context.fill(circle(x + side * radius * 0.36, y - radius * 0.3, radius * 0.12), with: .color(ink))
        }
    }

    static func car(in context: GraphicsContext, x: Double, y: Double, scale: Double) {
        var board = context
        board.translateBy(x: x, y: y)
        board.scaleBy(x: scale, y: scale)
        var cabin = Path()
        cabin.move(to: CGPoint(x: -16, y: -8))
        cabin.addCurve(to: CGPoint(x: 16, y: -8), control1: CGPoint(x: -10, y: -28), control2: CGPoint(x: 8, y: -28))
        cabin.closeSubpath()
        board.fill(cabin, with: .color(sky))
        board.fill(box(-28, -10, 58, 16, 8), with: shade(Color(hex: 0xFF6B5E), Color(hex: 0xD93A4A), from: -10, to: 6))
        board.fill(circle(27, -3, 3), with: .color(sun))
        for wheel in [-15.0, 16.0] {
            board.fill(circle(wheel, 7, 7), with: .color(ink))
            board.fill(circle(wheel, 7, 3), with: .color(.white))
        }
    }
}

extension Artwork {
    func draw(in context: GraphicsContext) {
        func at(_ x: Double, _ y: Double, _ scale: Double, _ content: (GraphicsContext) -> Void) {
            var board = context
            board.translateBy(x: x, y: y)
            board.scaleBy(x: scale, y: scale)
            content(board)
        }
        func bubble(_ x: Double, _ y: Double, _ radius: Double, _ color: Color = .white, _ opacity: Double = 0.16) {
            context.fill(Draw.circle(x, y, radius), with: .color(color.opacity(opacity)))
        }
        switch self {
        case .hero:
            bubble(120, 84, 78)
            bubble(196, 40, 20)
            Draw.archedKeys(in: context, center: CGPoint(x: 120, y: 360), radius: 228, depth: 42, count: 14, spread: 0.96)
            at(120, 88, 1.05) { Draw.cat(in: $0, mood: .happy) }
            Draw.note(in: context, x: 38, y: 62, size: 32, color: Draw.sun)
            Draw.note(in: context, x: 200, y: 44, size: 30, color: Draw.mint, tilt: 10, double: true)
            Draw.note(in: context, x: 210, y: 100, size: 22, color: .white, tilt: 16)
            Draw.note(in: context, x: 62, y: 20, size: 20, color: .white, tilt: -20)
        case .reading:
            bubble(120, 86, 74)
            at(120, 74, 1) { Draw.cat(in: $0, mood: .calm, headphones: false) }
            for side in [-1.0, 1.0] {
                var page = Path()
                page.move(to: CGPoint(x: 120, y: 112))
                page.addQuadCurve(to: CGPoint(x: 120 + side * 76, y: 108), control: CGPoint(x: 120 + side * 40, y: 94))
                page.addLine(to: CGPoint(x: 120 + side * 76, y: 156))
                page.addQuadCurve(to: CGPoint(x: 120, y: 162), control: CGPoint(x: 120 + side * 40, y: 144))
                page.closeSubpath()
                context.fill(page, with: .color(side < 0 ? Draw.cream : .white))
                for line in 0..<4 {
                    let y = 118 + Double(line) * 9
                    context.stroke(Draw.curve(CGPoint(x: 120 + side * 10, y: y), CGPoint(x: 120 + side * 30, y: y - 9), CGPoint(x: 120 + side * 50, y: y - 9), CGPoint(x: 120 + side * 68, y: y - 4)),
                                   with: .color(Draw.ink.opacity(0.25)), lineWidth: 1.5)
                }
            }
            Draw.note(in: context, x: 78, y: 124, size: 22, color: Draw.coral, tilt: 0)
            Draw.note(in: context, x: 162, y: 124, size: 22, color: Draw.grape, tilt: 0, double: true)
        case .listening, .echo:
            for radius in [84.0, 66, 48] { bubble(120, 92, radius, .white, 0.12) }
            at(self == .echo ? 82 : 120, 96, 1) { Draw.cat(in: $0, mood: self == .echo ? .calm : .happy) }
            if self == .echo {
                at(176, 112, 0.62) { Draw.cat(in: $0, mood: .happy, headphones: false) }
                Draw.note(in: context, x: 128, y: 50, size: 26, color: Draw.sun)
                Draw.note(in: context, x: 172, y: 58, size: 20, color: Draw.sun.opacity(0.7))
            } else {
                Draw.note(in: context, x: 40, y: 70, size: 28, color: Draw.sun)
                Draw.note(in: context, x: 202, y: 70, size: 28, color: Draw.mint, tilt: 12, double: true)
            }
        case .falling:
            let colors = [Draw.sun, Draw.mint, Draw.coral, Draw.sky, Draw.grape]
            for (index, top) in [58.0, 18, 84, 36, 66].enumerated() {
                let x = 30 + Double(index) * 38
                context.fill(Draw.box(x, 6, 28, top + 30, 12), with: Draw.shade(colors[index].opacity(0), colors[index].opacity(0.45), from: 6, to: top + 30))
                context.fill(Draw.box(x, top, 28, 40, 12), with: .color(colors[index]))
            }
            context.fill(Draw.box(18, 128, 204, 46, 10), with: .color(Draw.ink))
            for index in 0..<7 { context.fill(Draw.box(23 + Double(index) * 28, 134, 26, 36, 5), with: .color(index == 2 ? Draw.coral : .white)) }
            for index in [1, 2, 4, 5, 6] { context.fill(Draw.box(14 + Double(index) * 28, 134, 17, 22, 3), with: .color(Draw.ink)) }
        case .monsters:
            for (index, star) in [(24.0, 30.0), (60, 14), (110, 26), (160, 12), (214, 34), (222, 96), (16, 100), (132, 70)].enumerated() {
                context.fill(Draw.circle(star.0, star.1, index % 2 == 0 ? 2.5 : 1.6), with: .color(.white.opacity(0.85)))
            }
            Draw.monster(in: context, x: 62, y: 62, radius: 26, color: Draw.mint)
            Draw.monster(in: context, x: 176, y: 54, radius: 30, color: Draw.sun)
            Draw.monster(in: context, x: 116, y: 38, radius: 17, color: Draw.sky)
            var beam = Path()
            beam.move(to: CGPoint(x: 126, y: 118))
            beam.addLine(to: CGPoint(x: 166, y: 88))
            context.stroke(beam, with: .color(.white), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            at(114, 140, 0.78) { Draw.cat(in: $0, mood: .happy) }
        case .tower:
            var hill = Path()
            hill.move(to: CGPoint(x: 0, y: 180))
            hill.addCurve(to: CGPoint(x: 240, y: 180), control1: CGPoint(x: 60, y: 130), control2: CGPoint(x: 180, y: 130))
            hill.closeSubpath()
            context.fill(hill, with: .color(Draw.mint))
            bubble(200, 36, 18, Draw.sun, 1)
            let colors = [Draw.coral, Draw.sun, Draw.sky, Draw.grape]
            for (index, name) in ["C", "Am", "F", "G"].enumerated() {
                let width = 92 - Double(index) * 10
                let y = 128 - Double(index) * 27
                let x = 108 - width / 2 + (index % 2 == 0 ? 3 : -3)
                context.fill(Draw.box(x, y, width, 26, 7), with: .color(colors[index]))
                context.draw(Text(name).font(.system(size: 15, weight: .bold)).foregroundStyle(index == 1 ? Draw.ink : Color.white), at: CGPoint(x: x + width / 2, y: y + 13))
            }
            at(108, 27, 0.44) { Draw.cat(in: $0, mood: .happy) }
        case .race:
            bubble(48, 40, 18, Draw.sun, 1)
            var hills = Path()
            hills.move(to: CGPoint(x: 0, y: 116))
            hills.addCurve(to: CGPoint(x: 120, y: 100), control1: CGPoint(x: 30, y: 66), control2: CGPoint(x: 80, y: 70))
            hills.addCurve(to: CGPoint(x: 240, y: 90), control1: CGPoint(x: 160, y: 56), control2: CGPoint(x: 210, y: 60))
            hills.addLine(to: CGPoint(x: 240, y: 180))
            hills.addLine(to: CGPoint(x: 0, y: 180))
            hills.closeSubpath()
            context.fill(hills, with: .color(Draw.mint))
            let road = Draw.curve(CGPoint(x: -6, y: 158), CGPoint(x: 70, y: 176), CGPoint(x: 130, y: 104), CGPoint(x: 246, y: 128))
            context.stroke(road, with: .color(Draw.ink), lineWidth: 34)
            context.stroke(road, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [12, 10]))
            Draw.car(in: context, x: 104, y: 124, scale: 1.25)
            Draw.note(in: context, x: 190, y: 40, size: 28, color: .white, double: true)
        case .dynamics:
            bubble(120, 90, 80, .white, 0.1)
            for (index, height) in [18.0, 34, 58, 92, 124, 96, 62, 36, 20].enumerated() {
                let color = [Draw.mint, Draw.sun, Draw.coral][height < 40 ? 0 : height < 90 ? 1 : 2]
                context.fill(Draw.box(24 + Double(index) * 22, 90 - height / 2, 14, height, 7), with: .color(color))
            }
        case .studio:
            bubble(110, 92, 80, .white, 0.12)
            context.fill(Draw.circle(104, 94, 62), with: .color(Draw.ink))
            for radius in [52.0, 42, 32] { context.stroke(Draw.circle(104, 94, radius), with: .color(.white.opacity(0.18)), lineWidth: 1.5) }
            context.fill(Draw.circle(104, 94, 22), with: .color(Draw.coral))
            context.fill(Draw.circle(104, 94, 5), with: .color(.white))
            context.stroke(Draw.curve(CGPoint(x: 204, y: 30), CGPoint(x: 206, y: 80), CGPoint(x: 190, y: 110), CGPoint(x: 142, y: 116)), with: .color(Draw.cream), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            context.fill(Draw.circle(204, 30, 11), with: .color(Draw.sun))
            Draw.note(in: context, x: 212, y: 140, size: 30, color: Draw.mint, tilt: 10)
        case .chords:
            bubble(120, 90, 80, .white, 0.12)
            for (index, color) in [Draw.coral, Draw.sun, Draw.mint].enumerated() {
                let y = 128 - Double(index) * 38
                context.stroke(Draw.curve(CGPoint(x: 28, y: y + 14), CGPoint(x: 80, y: y - 24), CGPoint(x: 160, y: y + 34), CGPoint(x: 212, y: y - 6)), with: .color(color.opacity(0.6)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                context.fill(Draw.circle(120, y + 4, 19), with: .color(color))
                context.draw(Text(["C", "E", "G"][index]).font(.system(size: 17, weight: .bold)).foregroundStyle(Draw.ink), at: CGPoint(x: 120, y: y + 4))
            }
        case .unplugged, .plugged:
            let isOn = self == .plugged
            bubble(120, 88, 80, .white, 0.12)
            // Laptop
            context.fill(Draw.box(136, 22, 88, 58, 7), with: .color(Draw.ink))
            context.fill(Draw.box(141, 27, 78, 48, 4), with: isOn ? Draw.shade(Draw.sky, Draw.grape, from: 27, to: 75) : .color(Color(hex: 0x4A4370)))
            context.fill(Draw.box(126, 80, 108, 8, 4), with: .color(Draw.cream))
            Draw.note(in: context, x: 179, y: 50, size: 28, color: .white.opacity(isOn ? 1 : 0.35), tilt: 0, double: true)
            // Cable, with a gap when nothing is plugged in
            let line = StrokeStyle(lineWidth: 5, lineCap: .round)
            let color = isOn ? Draw.mint : Draw.cream
            if isOn {
                context.stroke(Draw.curve(CGPoint(x: 60, y: 116), CGPoint(x: 50, y: 60), CGPoint(x: 94, y: 48), CGPoint(x: 126, y: 84)), with: .color(color), style: line)
                context.fill(Draw.circle(74, 70, 15), with: .color(Draw.mint))
                var tick = Path()
                tick.move(to: CGPoint(x: 67, y: 70))
                tick.addLine(to: CGPoint(x: 72, y: 76))
                tick.addLine(to: CGPoint(x: 82, y: 64))
                context.stroke(tick, with: .color(Draw.ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            } else {
                context.stroke(Draw.curve(CGPoint(x: 60, y: 116), CGPoint(x: 56, y: 94), CGPoint(x: 60, y: 80), CGPoint(x: 70, y: 72)), with: .color(color), style: line)
                context.stroke(Draw.curve(CGPoint(x: 98, y: 66), CGPoint(x: 108, y: 66), CGPoint(x: 118, y: 72), CGPoint(x: 126, y: 84)), with: .color(color), style: line)
                context.fill(Draw.box(66, 62, 14, 12, 3), with: .color(Draw.coral))
                context.fill(Draw.box(88, 60, 12, 12, 3), with: .color(Draw.sun))
            }
            // Keyboard
            context.fill(Draw.box(18, 114, 176, 52, 10), with: .color(Draw.ink))
            context.fill(Draw.circle(184, 121, 3), with: .color(isOn ? Draw.mint : Draw.coral))
            for index in 0..<8 { context.fill(Draw.box(25 + Double(index) * 20.4, 128, 18.6, 33, 4), with: .color(isOn && index == 4 ? Draw.sun : .white)) }
            for index in [1, 2, 4, 5, 6] { context.fill(Draw.box(18.5 + Double(index) * 20.4, 128, 12, 19, 2), with: .color(Draw.ink)) }
        case .search:
            bubble(120, 88, 80)
            // A key with a big magnifying glass over it.
            context.fill(Draw.box(40, 104, 160, 58, 12), with: .color(Draw.ink))
            for index in 0..<7 { context.fill(Draw.box(46 + Double(index) * 21.6, 110, 19.6, 46, 5), with: .color(index == 3 ? Draw.sun : .white)) }
            for index in [1, 2, 4, 5, 6] { context.fill(Draw.box(39 + Double(index) * 21.6, 110, 13, 28, 3), with: .color(Draw.ink)) }
            context.stroke(Draw.curve(CGPoint(x: 150, y: 92), CGPoint(x: 165, y: 108), CGPoint(x: 172, y: 116), CGPoint(x: 184, y: 128)),
                           with: .color(Color(hex: 0xC8742A)), style: StrokeStyle(lineWidth: 14, lineCap: .round))
            context.fill(Draw.circle(124, 66, 40), with: .color(.white.opacity(0.35)))
            context.stroke(Draw.circle(124, 66, 40), with: .color(Draw.sun), lineWidth: 10)
            Draw.note(in: context, x: 122, y: 66, size: 36, color: Draw.ink, tilt: 0)
            Draw.sparkle(in: context, x: 196, y: 38, radius: 11, color: .white)
            Draw.sparkle(in: context, x: 52, y: 44, radius: 8, color: Draw.mint)
        case .staff:
            bubble(120, 90, 80)
            context.fill(Draw.box(22, 40, 196, 100, 18), with: .color(.white))
            for line in 0..<5 {
                let y = 62 + Double(line) * 12
                var path = Path()
                path.move(to: CGPoint(x: 36, y: y))
                path.addLine(to: CGPoint(x: 204, y: y))
                context.stroke(path, with: .color(Draw.ink.opacity(0.7)), lineWidth: 1.6)
            }
            context.draw(Text("𝄞").font(.system(size: 64)).foregroundStyle(Draw.ink), at: CGPoint(x: 56, y: 84))
            for (index, color) in [Draw.coral, Draw.sun, Draw.mint, Draw.sky].enumerated() {
                let x = 98 + Double(index) * 28, y = 110 - Double(index) * 12
                context.fill(Path(ellipseIn: CGRect(x: x - 9, y: y - 6.5, width: 18, height: 13)), with: .color(color))
                var stem = Path()
                stem.move(to: CGPoint(x: x + 8, y: y))
                stem.addLine(to: CGPoint(x: x + 8, y: y - 34))
                context.stroke(stem, with: .color(color), lineWidth: 3)
            }
            at(206, 138, 0.42) { Draw.cat(in: $0, mood: .happy) }
        case .hands:
            bubble(120, 90, 80)
            for (index, color) in [Draw.coral, Draw.sun, Draw.mint, Draw.sky, Draw.grape].enumerated() {
                // Five fingers as round, bouncy bars, each with its number.
                let x = 52 + Double(index) * 34
                let height = [70.0, 104, 116, 106, 82][index]
                context.fill(Draw.box(x - 13, 150 - height, 26, height, 13), with: .color(color))
                context.fill(Draw.circle(x, 150 - height + 14, 10), with: .color(.white.opacity(0.85)))
                context.draw(Text("\(index + 1)").font(.system(size: 13, weight: .heavy)).foregroundStyle(Draw.ink), at: CGPoint(x: x, y: 150 - height + 14))
            }
            context.fill(Draw.box(30, 140, 180, 26, 13), with: .color(Draw.ink))
            Draw.sparkle(in: context, x: 206, y: 30, radius: 10, color: .white)
        case .stairs:
            bubble(120, 90, 80)
            let colors = [Draw.coral, Draw.sun, Draw.mint, Draw.sky, Draw.grape, Draw.coral, Draw.sun]
            for index in 0..<7 {
                let x = 22 + Double(index) * 28
                let top = 150 - Double(index + 1) * 17
                context.fill(Draw.box(x, top, 28, 162 - top, 6), with: .color(colors[index]))
                context.draw(Text(["C", "D", "E", "F", "G", "A", "B"][index]).font(.system(size: 12, weight: .heavy)).foregroundStyle(Draw.ink.opacity(0.8)),
                             at: CGPoint(x: x + 14, y: top + 10))
            }
            at(176, 26, 0.42) { Draw.cat(in: $0, mood: .happy) }
            Draw.note(in: context, x: 44, y: 54, size: 28, color: .white, tilt: -10)
        case .drum:
            bubble(120, 90, 80)
            // A snare drum with two sticks.
            context.fill(Draw.box(62, 82, 116, 64, 14), with: Draw.shade(Draw.coral, Color(hex: 0xD93A4A), from: 82, to: 146))
            for index in 0..<6 {
                var zig = Path()
                let x = 70 + Double(index) * 20
                zig.move(to: CGPoint(x: x, y: 90))
                zig.addLine(to: CGPoint(x: x + 10, y: 138))
                zig.addLine(to: CGPoint(x: x + 20, y: 90))
                context.stroke(zig, with: .color(.white.opacity(0.75)), lineWidth: 2.5)
            }
            context.fill(Path(ellipseIn: CGRect(x: 60, y: 66, width: 120, height: 32)), with: .color(Draw.cream))
            context.stroke(Path(ellipseIn: CGRect(x: 60, y: 66, width: 120, height: 32)), with: .color(Draw.sun), lineWidth: 5)
            for (from, to) in [(CGPoint(x: 52, y: 22), CGPoint(x: 108, y: 76)), (CGPoint(x: 196, y: 26), CGPoint(x: 136, y: 76))] {
                var stick = Path()
                stick.move(to: from)
                stick.addLine(to: to)
                context.stroke(stick, with: .color(Color(hex: 0xE9B872)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                context.fill(Draw.circle(to.x, to.y, 6), with: .color(Color(hex: 0xE9B872)))
            }
            Draw.sparkle(in: context, x: 122, y: 40, radius: 12, color: .white)
            Draw.note(in: context, x: 30, y: 120, size: 26, color: Draw.sun)
            Draw.note(in: context, x: 212, y: 116, size: 24, color: Draw.mint, double: true)
        case .fireflies:
            context.fill(Draw.circle(196, 34, 16), with: .color(Draw.cream.opacity(0.9)))
            context.fill(Draw.circle(203, 29, 14), with: .color(Color(hex: 0x2A2160).opacity(0.9)))
            // A glass jar full of light.
            context.fill(Draw.box(84, 62, 72, 92, 18), with: .color(.white.opacity(0.18)))
            context.stroke(Draw.box(84, 62, 72, 92, 18), with: .color(.white.opacity(0.7)), lineWidth: 3)
            context.fill(Draw.box(90, 50, 60, 14, 5), with: .color(Color(hex: 0xC8742A)))
            for (x, y) in [(104.0, 92.0), (132, 110), (112, 132), (138, 82)] {
                context.fill(Draw.circle(x, y, 14), with: .color(Draw.sun.opacity(0.3)))
                context.fill(Draw.circle(x, y, 5), with: .color(Draw.sun))
            }
            for (x, y) in [(40.0, 60.0), (58, 120), (190, 100), (206, 142), (30, 150)] {
                context.fill(Draw.circle(x, y, 10), with: .color(Draw.sun.opacity(0.25)))
                context.fill(Draw.circle(x, y, 3.5), with: .color(Draw.sun))
            }
            at(200, 140, 0.4) { Draw.cat(in: $0, mood: .happy) }
        case .frog:
            context.fill(Path(ellipseIn: CGRect(x: 0, y: 112, width: 240, height: 90)), with: .color(Draw.sky.opacity(0.55)))
            for (x, y, r) in [(54.0, 140.0, 34.0), (150, 150, 30), (214, 132, 22)] {
                context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r * 0.35, width: r * 2, height: r * 0.7)), with: .color(Draw.mint))
            }
            at(54, 118, 1) { FrogView.frog(in: $0, x: 0, y: 0, size: 40) }
            context.fill(Draw.box(118, 34, 92, 62, 12), with: .color(.white))
            for line in 0..<5 {
                var path = Path()
                path.move(to: CGPoint(x: 126, y: 46 + Double(line) * 9))
                path.addLine(to: CGPoint(x: 202, y: 46 + Double(line) * 9))
                context.stroke(path, with: .color(Draw.ink.opacity(0.6)), lineWidth: 1.2)
            }
            context.fill(Path(ellipseIn: CGRect(x: 158, y: 59, width: 13, height: 9)), with: .color(Draw.ink))
            var arc = Path()
            arc.move(to: CGPoint(x: 70, y: 96))
            arc.addQuadCurve(to: CGPoint(x: 140, y: 128), control: CGPoint(x: 100, y: 40))
            context.stroke(arc, with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [4, 7]))
        case .mountain:
            bubble(196, 36, 18, Draw.sun, 1)
            var back = Path()
            back.move(to: CGPoint(x: 110, y: 180))
            back.addLine(to: CGPoint(x: 190, y: 70))
            back.addLine(to: CGPoint(x: 260, y: 180))
            context.fill(back, with: .color(.white.opacity(0.3)))
            var peak = Path()
            peak.move(to: CGPoint(x: 10, y: 180))
            peak.addLine(to: CGPoint(x: 110, y: 28))
            peak.addLine(to: CGPoint(x: 210, y: 180))
            context.fill(peak, with: .color(.white.opacity(0.85)))
            var snow = Path()
            snow.move(to: CGPoint(x: 110, y: 28))
            snow.addLine(to: CGPoint(x: 132, y: 62))
            snow.addLine(to: CGPoint(x: 110, y: 54))
            snow.addLine(to: CGPoint(x: 88, y: 62))
            snow.closeSubpath()
            context.fill(snow, with: .color(Draw.sky))
            let ledges = [CGPoint(x: 70, y: 160), CGPoint(x: 134, y: 136), CGPoint(x: 90, y: 110), CGPoint(x: 124, y: 84)]
            for (index, point) in ledges.enumerated() {
                context.fill(Draw.box(point.x - 16, point.y - 7, 32, 14, 7), with: .color([Draw.coral, Draw.sun, Draw.mint, Draw.grape][index]))
            }
            var pole = Path()
            pole.move(to: CGPoint(x: 110, y: 30))
            pole.addLine(to: CGPoint(x: 110, y: 4))
            context.stroke(pole, with: .color(Draw.ink), lineWidth: 3)
            var flag = Path()
            flag.move(to: CGPoint(x: 110, y: 4))
            flag.addLine(to: CGPoint(x: 132, y: 11))
            flag.addLine(to: CGPoint(x: 110, y: 18))
            context.fill(flag, with: .color(Draw.coral))
            at(124, 66, 0.4) { Draw.cat(in: $0, mood: .happy) }
        case .heartbeat:
            bubble(120, 90, 80)
            var heart = Path()
            heart.move(to: CGPoint(x: 120, y: 150))
            heart.addCurve(to: CGPoint(x: 62, y: 70), control1: CGPoint(x: 100, y: 130), control2: CGPoint(x: 62, y: 104))
            heart.addCurve(to: CGPoint(x: 120, y: 56), control1: CGPoint(x: 62, y: 30), control2: CGPoint(x: 112, y: 30))
            heart.addCurve(to: CGPoint(x: 178, y: 70), control1: CGPoint(x: 128, y: 30), control2: CGPoint(x: 178, y: 30))
            heart.addCurve(to: CGPoint(x: 120, y: 150), control1: CGPoint(x: 178, y: 104), control2: CGPoint(x: 140, y: 130))
            context.fill(heart, with: Draw.shade(Color(hex: 0xFF8AA0), Color(hex: 0xE0335E), from: 40, to: 150))
            var line = Path()
            line.move(to: CGPoint(x: 14, y: 96))
            for point in [(70.0, 96.0), (86, 70), (100, 124), (114, 60), (128, 110), (140, 96), (226, 96)] { line.addLine(to: CGPoint(x: point.0, y: point.1)) }
            context.stroke(line, with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            Draw.note(in: context, x: 206, y: 50, size: 26, color: Draw.sun)
            Draw.note(in: context, x: 34, y: 140, size: 22, color: .white, double: true)
        case .plugin:
            bubble(120, 90, 80)
            // A sound module with knobs, plugged into a small keyboard.
            context.fill(Draw.box(112, 26, 108, 70, 14), with: .color(Draw.ink))
            context.fill(Draw.box(120, 34, 92, 22, 6), with: Draw.shade(Draw.sky, Draw.grape, from: 34, to: 56))
            for (index, color) in [Draw.sun, Draw.mint, Draw.coral].enumerated() {
                let x = 134 + Double(index) * 32
                context.fill(Draw.circle(x, 74, 10), with: .color(color))
                var mark = Path()
                mark.move(to: CGPoint(x: x, y: 74))
                mark.addLine(to: CGPoint(x: x + 5, y: 67))
                context.stroke(mark, with: .color(Draw.ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            }
            Draw.note(in: context, x: 166, y: 46, size: 18, color: .white, tilt: 0)
            context.stroke(Draw.curve(CGPoint(x: 112, y: 70), CGPoint(x: 80, y: 74), CGPoint(x: 96, y: 112), CGPoint(x: 70, y: 122)),
                           with: .color(Draw.cream), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            context.fill(Draw.box(18, 120, 150, 46, 10), with: .color(Draw.ink))
            for index in 0..<7 { context.fill(Draw.box(24 + Double(index) * 20.4, 127, 18.6, 34, 4), with: .color(index == 2 ? Draw.sun : .white)) }
            for index in [1, 2, 4, 5, 6] { context.fill(Draw.box(17.5 + Double(index) * 20.4, 127, 12, 19, 2), with: .color(Draw.ink)) }
            Draw.sparkle(in: context, x: 206, y: 124, radius: 11, color: .white)
            Draw.sparkle(in: context, x: 40, y: 50, radius: 8, color: Draw.sun)
        case .trophy:
            bubble(120, 88, 78)
            for side in [-1.0, 1.0] {
                context.stroke(Draw.curve(CGPoint(x: 120 + side * 30, y: 48), CGPoint(x: 120 + side * 66, y: 44), CGPoint(x: 120 + side * 58, y: 92), CGPoint(x: 120 + side * 22, y: 90)), with: .color(Draw.sun), style: StrokeStyle(lineWidth: 8, lineCap: .round))
            }
            var cup = Path()
            cup.move(to: CGPoint(x: 82, y: 34))
            cup.addLine(to: CGPoint(x: 158, y: 34))
            cup.addCurve(to: CGPoint(x: 82, y: 34), control1: CGPoint(x: 156, y: 130), control2: CGPoint(x: 84, y: 130))
            cup.closeSubpath()
            context.fill(cup, with: Draw.shade(Color(hex: 0xFFD96B), Color(hex: 0xF2A52C), from: 34, to: 106))
            context.fill(Draw.box(113, 100, 14, 28, 3), with: .color(Color(hex: 0xE0932A)))
            context.fill(Draw.box(90, 126, 60, 16, 6), with: .color(Draw.ink))
            Draw.note(in: context, x: 118, y: 64, size: 34, color: .white, tilt: 0)
        }
    }
}

/// The app icon: the cat with headphones sitting on a keyboard, in a macOS rounded square.
/// Drawn on a 1024 board like Apple's icon grid: an 824 square with a 100 margin.
struct AppIconView: View {
    var body: some View {
        Canvas { context, size in
            var board = context
            let scale = min(size.width, size.height) / 1024
            board.scaleBy(x: scale, y: scale)
            let tile = Path(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerRadius: 185, style: .continuous)
            board.drawLayer { shadow in
                shadow.addFilter(.shadow(color: .black.opacity(0.28), radius: 18, y: 12))
                shadow.fill(tile, with: .color(Color(hex: 0x7A4BF5)))
            }
            board.clip(to: tile)
            board.fill(tile, with: .linearGradient(Gradient(colors: [Color(hex: 0x8F5CFF), Color(hex: 0x5B3FD6), Color(hex: 0x2F6FDF)]),
                                                   startPoint: CGPoint(x: 100, y: 100), endPoint: CGPoint(x: 924, y: 924)))
            // A soft glow behind the cat, and a few notes in the air.
            board.fill(Path(ellipseIn: CGRect(x: 230, y: 150, width: 564, height: 564)),
                       with: .radialGradient(Gradient(colors: [Color.white.opacity(0.28), Color.white.opacity(0)]),
                                             center: CGPoint(x: 512, y: 430), startRadius: 0, endRadius: 290))
            for (x, y, r, color) in [(205.0, 260.0, 1.0, Draw.sun), (812, 330, 0.8, Draw.mint), (770, 200, 0.6, Draw.coral)] {
                var note = board
                note.translateBy(x: x, y: y)
                note.scaleBy(x: r, y: r)
                note.fill(Path(ellipseIn: CGRect(x: -26, y: 20, width: 40, height: 30)), with: .color(color))
                note.fill(Path(CGRect(x: 8, y: -60, width: 8, height: 92)), with: .color(color))
                var flag = Path()
                flag.move(to: CGPoint(x: 16, y: -60))
                flag.addQuadCurve(to: CGPoint(x: 46, y: -14), control: CGPoint(x: 50, y: -40))
                note.stroke(flag, with: .color(color), style: StrokeStyle(lineWidth: 8, lineCap: .round))
            }
            // Keys along the bottom.
            let top = 770.0, white = 824.0 / 10
            board.fill(Path(CGRect(x: 100, y: top - 14, width: 824, height: 14)), with: .color(Draw.ink))
            for index in 0..<10 {
                let x = 100 + Double(index) * white
                board.fill(Path(roundedRect: CGRect(x: x + 3, y: top, width: white - 6, height: 170), cornerRadius: 10), with: .color(.white))
            }
            for index in [0, 1, 3, 4, 5, 7, 8] {
                let x = 100 + Double(index + 1) * white - 22
                board.fill(Path(roundedRect: CGRect(x: x, y: top, width: 44, height: 96), cornerRadius: 8), with: .color(Draw.ink))
            }
            // The cat, sitting on the keys.
            var cat = board
            cat.translateBy(x: 512, y: 500)
            cat.scaleBy(x: 5.6, y: 5.6)
            Draw.cat(in: cat, mood: .calm)
        }
        .accessibilityHidden(true)
    }
}
