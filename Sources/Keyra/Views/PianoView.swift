import KeyraCore
import SwiftUI

/// A black-and-white keyboard. Colour only appears on keys that are pressed or requested.
///
/// Drawn in two layers so a key press stays cheap: the resting keyboard is drawn only when the
/// keyboard itself changes, and a light layer on top redraws just the keys that are down.
struct PianoView: View {
    @Environment(AppModel.self) private var model
    /// Keys to press next, with the text shown on them (a finger number, for example).
    var targets: [Int: String] = [:]
    @State private var mouseNote: Int?

    var body: some View {
        let layout = PianoLayout(range: model.keyRange)
        let look = PianoLook(naming: model.naming, palette: model.screen.palette)
        GeometryReader { geometry in
            let unit = geometry.size.width / Double(layout.whiteCount)
            ZStack {
                RestingKeys(layout: layout, targets: targets, look: look, unit: unit).equatable()
                PressedKeys(layout: layout, targets: targets, look: look, unit: unit)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let y = value.location.y / geometry.size.height
                        // Clicking nearer the front edge of a key plays louder.
                        moveMouse(to: layout.note(atX: value.location.x / unit, y: y), velocity: Int(30 + min(max(y, 0), 1) * 95))
                    }
                    .onEnded { _ in moveMouse(to: nil, velocity: 0) }
            )
        }
        .onDisappear { moveMouse(to: nil, velocity: 0) }
    }

    private func moveMouse(to note: Int?, velocity: Int) {
        guard note != mouseNote else { return }
        if let mouseNote { model.mouseUp(mouseNote) }
        if let note { model.mouseDown(note, velocity: velocity) }
        mouseNote = note
    }
}

struct PianoLook: Equatable {
    let naming: NoteNaming
    let palette: Palette
}

/// The keyboard at rest. Does not read the model, so key presses do not redraw it.
private struct RestingKeys: View, Equatable {
    let layout: PianoLayout
    let targets: [Int: String]
    let look: PianoLook
    let unit: Double

    var body: some View {
        Canvas { context, size in
            for key in layout.keys.filter({ !$0.isBlack }) + layout.keys.filter(\.isBlack) {
                PianoKeyDrawing(key: key, isPressed: false, feedback: nil, target: targets[key.note], look: look)
                    .draw(in: &context, size: size, unit: unit)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Keys that are down or showing feedback, drawn over the resting keyboard.
private struct PressedKeys: View {
    @Environment(AppModel.self) private var model
    let layout: PianoLayout
    let targets: [Int: String]
    let look: PianoLook
    let unit: Double

    var body: some View {
        // Read everything the canvas shows here: its closure does not track changes by itself.
        let pressed = model.pressed
        let feedback = model.feedback
        Canvas { context, size in
            MainActor.assumeIsolated { model.keysDrawn() }
            var lit = pressed
            if let feedback { lit.insert(feedback.note) }
            guard !lit.isEmpty else { return }
            let keys = Dictionary(uniqueKeysWithValues: layout.keys.map { ($0.note, $0) })
            // A lit white key covers the edges of the black keys beside it, so draw those again on top.
            var whites: [PianoLayout.Key] = [], blacks = Set<Int>()
            for note in lit {
                guard let key = keys[note] else { continue }
                if key.isBlack {
                    blacks.insert(note)
                } else {
                    whites.append(key)
                    for side in [note - 1, note + 1] where keys[side]?.isBlack == true { blacks.insert(side) }
                }
            }
            func draw(_ key: PianoLayout.Key) {
                PianoKeyDrawing(key: key, isPressed: pressed.contains(key.note),
                                feedback: feedback?.note == key.note ? feedback?.correct : nil,
                                target: targets[key.note], look: look)
                    .draw(in: &context, size: size, unit: unit)
            }
            whites.forEach(draw)
            blacks.sorted().compactMap { keys[$0] }.forEach(draw)
        }
        .allowsHitTesting(false)
        .accessibilityLabel(L("Đàn piano"))
        .accessibilityValue(pressed.sorted().map { Note.name($0, naming: look.naming) }.joined(separator: ", "))
    }
}

/// How one key looks: shape, shine, colour, outline and labels.
private struct PianoKeyDrawing {
    let key: PianoLayout.Key
    let isPressed: Bool
    /// Whether the last answer on this key was right, nil when there is none.
    let feedback: Bool?
    let target: String?
    let look: PianoLook

    func draw(in context: inout GraphicsContext, size: CGSize, unit: Double) {
        let press = isPressed ? 3.0 : 0
        let rect = CGRect(x: key.x * unit + 1, y: -8, width: key.width * unit - 2,
                          height: key.height * (size.height - 6) + 8 + press)
        let shape = Path(roundedRect: rect, cornerRadius: min(7, unit * 0.18))
        let light: Color = key.isBlack ? Color(white: 0.3) : .white
        let dark: Color = key.isBlack ? Color(white: 0.06) : Color(white: 0.9)
        let fill = Draw.shade(light, dark, from: rect.minY, to: rect.maxY)

        var shadowed = context
        shadowed.addFilter(.shadow(color: .black.opacity(isPressed ? 0.15 : 0.35), radius: isPressed ? 1 : 3, y: isPressed ? 1 : 2))
        shadowed.fill(shape, with: fill)

        if key.isBlack, !isPressed {
            // A soft shine along the top of the black keys.
            context.fill(Draw.box(rect.minX + rect.width * 0.18, 0, rect.width * 0.64, rect.maxY - 14, 4), with: .color(.white.opacity(0.09)))
        }

        if let feedback {
            context.fill(shape, with: .color(feedback ? .green : .red))
        } else if isPressed {
            context.fill(shape, with: Draw.shade(look.palette.start, look.palette.end, from: rect.minY, to: rect.maxY))
        } else if !key.isBlack {
            context.stroke(shape, with: .color(.black.opacity(0.15)), lineWidth: 0.5)
        }
        if target != nil {
            context.stroke(Path(roundedRect: rect.insetBy(dx: 2, dy: 2), cornerRadius: min(6, unit * 0.15)),
                           with: .color(look.palette.start), lineWidth: 4)
        }

        let ink: Color = key.isBlack || isPressed || feedback != nil ? .white : .black
        let fontSize = min(16, unit * 0.36)
        guard fontSize >= 8 else { return }
        func label(_ text: String, y: Double, opacity: Double, weight: Font.Weight = .medium) {
            context.draw(Text(text).font(.system(size: fontSize, weight: weight)).foregroundStyle(ink.opacity(opacity)),
                         at: CGPoint(x: rect.midX, y: y))
        }
        if let feedback {
            label(feedback ? "✓" : "✕", y: rect.maxY - fontSize * 3.6, opacity: 1, weight: .bold)
        } else if let target, !target.isEmpty {
            label(target, y: rect.maxY - fontSize * 3.6, opacity: 1, weight: .bold)
        }
        if !key.isBlack { label(Note.name(key.note, naming: look.naming), y: rect.maxY - fontSize, opacity: 0.75) }
    }
}
