import KeyraCore
import SwiftUI

/// A score drawn as on paper: clefs, time signature, bars, notes and rests of every length, beams, ties,
/// slurs, staccato dots, fingers, dynamics and lyrics. The page turns by itself to keep `focus` in view.
struct ScoreView: View {
    enum NoteState { case waiting, next, right, wrong }

    let score: Score
    var states: [Int: NoteState] = [:]
    /// Beat of the moving line in timed mode.
    var cursor: Double?
    /// Beat to keep on the page; usually the next note or the cursor.
    var focus: Double = 0
    var noteNames: ((Int) -> String)?
    var palette = Palette.violet
    var isCompact = false

    private var gap: Double { isCompact ? 8 : 10 }
    private var beatWidth: Double { isCompact ? 42 : 58 }
    private var barPadding: Double { gap * 1.6 }
    private var header: Double { gap * 9 }
    private var hasTwo: Bool { score.hasUpper && score.hasLower }
    private var showsNames: Bool { noteNames != nil }

    /// Tops of the staves and the full height.
    private var layout: (upper: Double?, lower: Double?, height: Double) {
        let top = gap * 4.5
        let between = gap * (showsNames || !score.lyrics.isEmpty ? 10.5 : 8)
        switch (score.hasUpper || !score.hasLower, score.hasLower) {
        case (true, true): return (top, top + gap * 4 + between, top + gap * 8 + between + gap * 4.5)
        case (true, false): return (top, nil, top + gap * 4 + between * 0.85)
        default: return (nil, top, top + gap * 4 + gap * 6)
        }
    }

    var height: Double { layout.height }

    func x(_ beat: Double) -> Double {
        let bar = min(Int(beat / Double(score.beatsPerBar)), max(score.bars - 1, 0))
        return header + beat * beatWidth + Double(bar) * barPadding + gap * 1.5
    }

    private var width: Double { x(score.length) + gap * 2 }

    var body: some View {
        GeometryReader { geometry in
            let visible = geometry.size.width
            // Turn the page when the focus nears the right edge, like a reader would.
            let page = width <= visible ? 0 : min(max(x(focus) - visible * 0.2, 0), width - visible)
            Canvas { context, size in draw(in: &context) }
                .frame(width: max(width, visible), height: layout.height)
                .offset(x: -page)
                .animation(.easeInOut(duration: 0.35), value: page)
        }
        .frame(height: layout.height)
        .clipped()
        // Music is written left to right in every language.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement()
        .accessibilityLabel(L("Khuông nhạc"))
    }

    // MARK: Drawing

    private func draw(in context: inout GraphicsContext) {
        let ink = Color.primary
        let (upper, lower, _) = layout
        let staves = [(Score.Staff.upper, upper), (.lower, lower)].compactMap { staff, top in top.map { (staff, $0) } }
        func line(_ from: CGPoint, _ to: CGPoint, width: Double = 1.2, color: Color = ink) {
            var path = Path()
            path.move(to: from)
            path.addLine(to: to)
            context.stroke(path, with: .color(color), lineWidth: width)
        }
        let end = x(score.length) - barPadding + gap
        for (staff, top) in staves {
            for index in 0..<5 { line(CGPoint(x: gap, y: top + Double(index) * gap), CGPoint(x: end, y: top + Double(index) * gap), color: ink.opacity(0.75)) }
            let isTreble = staff == .upper
            context.draw(Text(isTreble ? "𝄞" : "𝄢").font(.system(size: gap * (isTreble ? 6.4 : 4.2))).foregroundStyle(ink),
                         at: CGPoint(x: gap * 3, y: top + gap * (isTreble ? 2.25 : 1.6)))
            for (offset, number) in [(1.0, score.beatsPerBar), (3.0, 4)] {
                context.draw(Text("\(number)").font(.system(size: gap * 2.3, weight: .heavy, design: .serif)).foregroundStyle(ink),
                             at: CGPoint(x: gap * 6.6, y: top + gap * offset))
            }
        }
        // Bar lines run through both staves, like a grand staff.
        if let first = staves.first?.1, let last = staves.last?.1 {
            line(CGPoint(x: gap, y: first), CGPoint(x: gap, y: last + gap * 4), width: 1.5)
            for bar in 1...max(score.bars, 1) {
                let barX = x(Double(bar * score.beatsPerBar)) - barPadding + gap * 0.2
                let isLast = bar == score.bars
                line(CGPoint(x: barX, y: first), CGPoint(x: barX, y: last + gap * 4), width: isLast ? 1.2 : 1.2)
                if isLast {
                    context.fill(Path(CGRect(x: barX + gap * 0.35, y: first, width: gap * 0.45, height: last + gap * 4 - first)), with: .color(ink))
                }
            }
        }
        if let cursor {
            let cursorX = x(cursor)
            context.fill(Path(roundedRect: CGRect(x: cursorX - 2, y: (staves.first?.1 ?? 0) - gap * 2.5, width: 4,
                                                  height: (staves.last?.1 ?? 0) - (staves.first?.1 ?? 0) + gap * 9), cornerRadius: 2),
                         with: .color(palette.start.opacity(0.55)))
        }
        for (staff, top) in staves { drawNotes(on: staff, top: top, in: &context) }
    }

    private func color(_ index: Int) -> Color {
        switch states[index] ?? .waiting {
        case .waiting: .primary
        case .next: palette.start
        case .right: Color(hex: 0x1FA463)
        case .wrong: Color(hex: 0xE5484D)
        }
    }

    private func position(_ pitch: Int, _ staff: Score.Staff) -> Int { Staff.position(of: pitch, clef: staff == .upper ? .treble : .bass) }

    private func drawNotes(on staff: Score.Staff, top: Double, in context: inout GraphicsContext) {
        let indices = score.notes.indices.filter { score.notes[$0].staff == staff }
        func y(_ position: Int) -> Double { top + gap * 4 - Double(position) * gap / 2 }
        func stroke(_ path: Path, _ color: Color, _ width: Double = 1.4) { context.stroke(path, with: .color(color), lineWidth: width) }

        // Two eighths on the same beat share a beam.
        var beamed: [Int: Int] = [:]
        for (a, b) in zip(indices, indices.dropFirst()) {
            let first = score.notes[a], second = score.notes[b]
            if first.baseLength == 0.5, second.baseLength == 0.5, !first.isRest, !second.isRest,
               first.start.truncatingRemainder(dividingBy: 1) == 0, second.start == first.start + 0.5, beamed[a] == nil {
                beamed[a] = b
                beamed[b] = a
            }
        }

        var stemTips: [Int: CGPoint] = [:]
        for index in indices {
            let note = score.notes[index]
            let noteX = x(note.start)
            let tint = color(index)
            if states[index] == .next {
                context.fill(Path(roundedRect: CGRect(x: noteX - gap * 1.5, y: top - gap * 3, width: gap * 3, height: gap * 10), cornerRadius: gap),
                             with: .color(palette.start.opacity(0.13)))
            }
            guard let pitch = note.pitch else {
                drawRest(note, x: noteX, top: top, in: &context)
                continue
            }
            let place = position(pitch, staff)
            let headY = y(place)
            // Ledger lines outside the staff.
            for step in stride(from: -2, through: place, by: -2) where place <= -2 {
                stroke(Path { $0.move(to: CGPoint(x: noteX - gap * 1.2, y: y(step))); $0.addLine(to: CGPoint(x: noteX + gap * 1.2, y: y(step))) }, .primary, 1.2)
            }
            for step in stride(from: 10, through: place, by: 2) where place >= 10 {
                stroke(Path { $0.move(to: CGPoint(x: noteX - gap * 1.2, y: y(step))); $0.addLine(to: CGPoint(x: noteX + gap * 1.2, y: y(step))) }, .primary, 1.2)
            }
            if Note.isBlack(pitch) {
                context.draw(Text("♯").font(.system(size: gap * 2)).foregroundStyle(tint), at: CGPoint(x: noteX - gap * 1.7, y: headY))
            }
            // Head, tilted like engraved music; open for halves and wholes.
            var head = context
            head.translateBy(x: noteX, y: headY)
            head.rotate(by: .degrees(-20))
            let shape = Path(ellipseIn: CGRect(x: -gap * 0.66, y: -gap * 0.47, width: gap * 1.32, height: gap * 0.94))
            if note.baseLength >= 2 {
                head.stroke(shape, with: .color(tint), lineWidth: gap * 0.22)
            } else {
                head.fill(shape, with: .color(tint))
            }
            if note.isDotted {
                let dotY = place % 2 == 0 ? headY - gap / 2 : headY
                context.fill(Draw.circle(noteX + gap * 1.1, dotY, gap * 0.17), with: .color(tint))
            }
            // Stem, pointing away from the middle line; a beamed pair agrees on one direction.
            var stemUp = place < 4
            if let partner = beamed[index], let other = score.notes[partner].pitch {
                stemUp = (place + position(other, staff)) < 8
            }
            if note.baseLength < 4 {
                let stemX = stemUp ? noteX + gap * 0.6 : noteX - gap * 0.6
                let tip = CGPoint(x: stemX, y: headY + (stemUp ? -gap * 3.4 : gap * 3.4))
                stroke(Path { $0.move(to: CGPoint(x: stemX, y: headY)); $0.addLine(to: tip) }, tint, 1.3)
                stemTips[index] = tip
                if note.baseLength == 0.5, beamed[index] == nil {
                    var flag = Path()
                    flag.move(to: tip)
                    flag.addCurve(to: CGPoint(x: tip.x + gap * 0.9, y: tip.y + (stemUp ? gap * 2.4 : -gap * 2.4)),
                                  control1: CGPoint(x: tip.x + gap * 0.2, y: tip.y + (stemUp ? gap : -gap)),
                                  control2: CGPoint(x: tip.x + gap * 1.2, y: tip.y + (stemUp ? gap * 1.3 : -gap * 1.3)))
                    stroke(flag, tint, 1.5)
                }
            }
            if note.isStaccato {
                context.fill(Draw.circle(noteX, headY + (stemUp ? gap * 1.1 : -gap * 1.1), gap * 0.17), with: .color(tint))
            }
            if let finger = note.finger {
                let fingerY = staff == .upper ? min(headY - gap * (stemUp ? 4.4 : 1.6), top - gap * 1.2)
                    : max(headY + gap * (stemUp ? 1.6 : 4.4), top + gap * 5.2)
                context.draw(Text("\(finger)").font(.system(size: gap * 1.25, weight: .bold)).foregroundStyle(tint.opacity(0.85)),
                             at: CGPoint(x: noteX, y: fingerY))
            }
            if let noteNames, !note.isTiedFromPrevious {
                let nameY = staff == .upper ? top + gap * 6.3 + max(0, Double(-place - 2)) * gap / 2 : top - gap * 2.4
                context.draw(Text(noteNames(pitch)).font(.system(size: gap * 1.15, weight: .semibold, design: .rounded)).foregroundStyle(tint.opacity(0.8)),
                             at: CGPoint(x: noteX, y: nameY))
            }
            // A tie curves to the next note of the same pitch.
            if note.tiedToNext, let next = indices.first(where: { score.notes[$0].start > note.start && score.notes[$0].pitch == pitch }) {
                let toX = x(score.notes[next].start)
                let side = stemUp ? 1.0 : -1.0
                var tie = Path()
                tie.move(to: CGPoint(x: noteX + gap * 0.5, y: headY + side * gap * 0.7))
                tie.addQuadCurve(to: CGPoint(x: toX - gap * 0.5, y: headY + side * gap * 0.7), control: CGPoint(x: (noteX + toX) / 2, y: headY + side * gap * 1.9))
                stroke(tie, tint, 1.3)
            }
        }
        // Beams over each pair.
        for (a, b) in beamed where a < b {
            guard let from = stemTips[a], let to = stemTips[b] else { continue }
            var beam = Path()
            let thickness = gap * 0.45
            let up = from.y < y(position(score.notes[a].pitch ?? 60, staff))
            beam.move(to: from)
            beam.addLine(to: to)
            beam.addLine(to: CGPoint(x: to.x, y: to.y + (up ? thickness : -thickness)))
            beam.addLine(to: CGPoint(x: from.x, y: from.y + (up ? thickness : -thickness)))
            beam.closeSubpath()
            context.fill(beam, with: .color(color(a)))
        }
        // Slurs arch over the notes they join.
        for slur in score.slurs where slur.staff == staff {
            let fromX = x(slur.from), toX = x(slur.to)
            let arcY = staff == .upper ? top - gap * 2.6 : top + gap * 6.6
            var arc = Path()
            arc.move(to: CGPoint(x: fromX, y: arcY + (staff == .upper ? gap : -gap)))
            arc.addQuadCurve(to: CGPoint(x: toX, y: arcY + (staff == .upper ? gap : -gap)),
                             control: CGPoint(x: (fromX + toX) / 2, y: arcY + (staff == .upper ? -gap * 1.2 : gap * 1.2)))
            stroke(arc, .primary.opacity(0.75), 1.4)
        }
        for mark in score.marks where mark.staff == staff {
            let markY = staff == .upper ? top + gap * (showsNames ? 8.4 : 6.2) : top + gap * 7
            context.draw(Text(mark.text).font(.system(size: gap * 1.7, weight: .bold, design: .serif).italic()).foregroundStyle(Color.primary),
                         at: CGPoint(x: x(mark.start) - gap * 0.4, y: markY))
        }
        if staff == .upper {
            let lyricY = top + gap * (showsNames ? 8.4 : 6.6)
            for (beat, syllable) in score.lyrics {
                context.draw(Text(syllable).font(.system(size: gap * 1.3, design: .serif).italic()).foregroundStyle(Color.secondary),
                             at: CGPoint(x: x(beat), y: lyricY + (score.marks.isEmpty ? 0 : gap * 1.8)))
            }
        }
    }

    private func drawRest(_ note: Score.Note, x noteX: Double, top: Double, in context: inout GraphicsContext) {
        let ink = Color.primary.opacity(0.85)
        switch note.baseLength {
        case 4:
            // Hangs from the fourth line, in the middle of the bar.
            let bar = Double(Int(note.start / Double(score.beatsPerBar)) * score.beatsPerBar)
            let middle = (x(bar) + x(bar + Double(score.beatsPerBar)) - barPadding) / 2 - gap
            context.fill(Path(CGRect(x: middle - gap * 0.6, y: top + gap, width: gap * 1.2, height: gap * 0.55)), with: .color(ink))
        case 2:
            context.fill(Path(CGRect(x: noteX - gap * 0.6, y: top + gap * 2 - gap * 0.55, width: gap * 1.2, height: gap * 0.55)), with: .color(ink))
        case 1:
            var path = Path()
            path.move(to: CGPoint(x: noteX - gap * 0.3, y: top + gap * 0.6))
            path.addLine(to: CGPoint(x: noteX + gap * 0.45, y: top + gap * 1.6))
            path.addLine(to: CGPoint(x: noteX - gap * 0.3, y: top + gap * 2.4))
            path.addLine(to: CGPoint(x: noteX + gap * 0.45, y: top + gap * 3.2))
            path.addQuadCurve(to: CGPoint(x: noteX, y: top + gap * 3.9), control: CGPoint(x: noteX - gap * 0.9, y: top + gap * 3))
            context.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: gap * 0.3, lineCap: .round, lineJoin: .round))
        default:
            context.fill(Draw.circle(noteX - gap * 0.25, top + gap * 1.6, gap * 0.3), with: .color(ink))
            var path = Path()
            path.move(to: CGPoint(x: noteX - gap * 0.25, y: top + gap * 1.8))
            path.addQuadCurve(to: CGPoint(x: noteX + gap * 0.55, y: top + gap * 1.4), control: CGPoint(x: noteX + gap * 0.2, y: top + gap * 2))
            path.addLine(to: CGPoint(x: noteX - gap * 0.1, y: top + gap * 3.2))
            context.stroke(path, with: .color(ink), lineWidth: gap * 0.18)
        }
    }
}
