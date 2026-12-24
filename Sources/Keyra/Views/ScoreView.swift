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
    /// Bars to tint as trouble spots, by index from 0.
    var marked: Set<Int> = []
    /// Bars being practised, tinted when it is not the whole piece.
    var section: ClosedRange<Int>?
    /// Space between staff lines, for a smaller staff than `isCompact` gives.
    var lineGap: Double?
    /// For comping: the written left hand is only a hint, drawn faint so the chord symbols lead.
    var fadesLower = false

    private var gap: Double { lineGap ?? (isCompact ? 8 : 10) }
    private var beatWidth: Double { (lineGap.map { $0 * 5.4 } ?? (isCompact ? 42 : 58)) * score.spacing }
    private var barPadding: Double { gap * 1.6 }
    private var header: Double { gap * (9 + Double(abs(score.key)) * 1.1) }
    private var hasTwo: Bool { score.hasUpper && score.hasLower }
    private var showsNames: Bool { noteNames != nil }
    /// Notes in the largest chord, counting only notes that pass `include`.
    private func largestChord(_ include: (Score.Note) -> Bool) -> Int {
        let sizes = Dictionary(grouping: score.notes.filter { $0.pitch != nil && include($0) }) { "\($0.staff)-\($0.start)" }.values.map(\.count)
        return sizes.max() ?? 1
    }
    /// Extra room for note names stacked under a chord.
    private var chordRoom: Double { showsNames ? Double(largestChord { _ in true } - 1) * gap * 1.3 : 0 }
    /// Room under the lowest staff for pedal marks.
    private var pedalRoom: Double { score.pedals.isEmpty ? 0 : gap * 3 }
    /// Extra room for fingers stacked over or under a chord.
    private var fingerRoom: Double { Double(largestChord { $0.finger != nil } - 1) * gap * 1.35 }

    /// Tops of the staves and the full height.
    private var layout: (upper: Double?, lower: Double?, height: Double) {
        let top = gap * 4.5 + chordRoom + fingerRoom + (score.chords.isEmpty ? 0 : gap * 2.6)
        let between = gap * (showsNames || !score.lyrics.isEmpty ? 10.5 : 8) + chordRoom * 2
        switch (score.hasUpper || !score.hasLower, score.hasLower) {
        case (true, true): return (top, top + gap * 4 + between, top + gap * 8 + between + gap * 4.5 + fingerRoom + pedalRoom)
        case (true, false): return (top, nil, top + gap * 4 + between * 0.85 + pedalRoom)
        default: return (nil, top, top + gap * 4 + gap * 6 + fingerRoom + pedalRoom)
        }
    }

    var height: Double { layout.height }

    func x(_ beat: Double) -> Double {
        header + beat * beatWidth + Double(score.bar(at: beat)) * barPadding + gap * 1.5
    }

    /// Width of the whole score at full size.
    var width: Double { x(score.length) + gap * 2 }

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
        if let first = staves.first?.1, let last = staves.last?.1 {
            func shade(_ bar: Int, _ color: Color) {
                let from = bar == 0 ? header : x(score.barLines[bar]) - barPadding + gap * 0.2
                let to = x(score.barLines[safe: bar + 1] ?? score.length) - barPadding + gap * 0.2
                context.fill(Path(roundedRect: CGRect(x: from, y: first - gap * 3, width: to - from, height: last - first + gap * 10), cornerRadius: gap * 0.6),
                             with: .color(color))
            }
            if let section, section != 0...max(score.bars - 1, 0) {
                for bar in section where bar < score.bars { shade(bar, palette.start.opacity(0.1)) }
            }
            for bar in marked where bar < score.bars { shade(bar, Draw.sun.opacity(0.18)) }
            // Bar numbers, small, above the top staff.
            if !isCompact {
                for bar in 1..<max(score.bars, 1) {
                    context.draw(Text("\(score.barNumber(bar))").font(.system(size: gap * 1.05, weight: .semibold)).foregroundStyle(Color.secondary),
                                 at: CGPoint(x: x(score.barLines[bar]) - barPadding - gap * 0.5, y: first - gap * 3.4))
                }
            }
        }
        for (staff, top) in staves {
            for index in 0..<5 { line(CGPoint(x: gap, y: top + Double(index) * gap), CGPoint(x: end, y: top + Double(index) * gap), color: ink.opacity(0.75)) }
            let isTreble = staff == .upper
            context.draw(Text(isTreble ? "𝄞" : "𝄢").font(.system(size: gap * (isTreble ? 6.4 : 4.2))).foregroundStyle(ink),
                         at: CGPoint(x: gap * 3, y: top + gap * (isTreble ? 2.25 : 1.6)))
            // Key signature: sharps or flats in their usual order and places.
            let sharpPlaces = [8, 5, 9, 6, 3, 7, 4], flatPlaces = [4, 7, 3, 6, 2, 5, 1]
            for index in 0..<min(abs(score.key), 7) {
                let place = (score.key > 0 ? sharpPlaces : flatPlaces)[index] - (isTreble ? 0 : 2)
                context.draw(Text(score.key > 0 ? "♯" : "♭").font(.system(size: gap * 2.1)).foregroundStyle(ink),
                             at: CGPoint(x: gap * 5.6 + Double(index) * gap * 1.1, y: top + gap * 4 - Double(place) * gap / 2 - (score.key < 0 ? gap * 0.3 : 0)))
            }
            let meterX = gap * 6.6 + Double(abs(score.key)) * gap * 1.1
            for (offset, number) in [(1.0, score.meter.top), (3.0, score.meter.bottom)] {
                context.draw(Text("\(number)").font(.system(size: gap * 2.3, weight: .heavy, design: .serif)).foregroundStyle(ink),
                             at: CGPoint(x: meterX, y: top + gap * offset))
            }
        }
        // Bar lines run through both staves, like a grand staff.
        if let first = staves.first?.1, let last = staves.last?.1 {
            line(CGPoint(x: gap, y: first), CGPoint(x: gap, y: last + gap * 4), width: 1.5)
            for bar in 1...max(score.bars, 1) {
                let barX = x(score.barLines[safe: bar] ?? score.length) - barPadding + gap * 0.2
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
        // Chord symbols in a row of their own above everything else.
        for symbol in score.chords {
            context.draw(Text(symbol.text).font(.system(size: gap * 1.7, weight: .bold, design: .serif)).foregroundStyle(palette.start),
                         at: CGPoint(x: x(symbol.start) - gap * 0.4, y: gap * 1.7), anchor: .leading)
        }
        let accidentals = score.accidentals()
        for (staff, top) in staves {
            if fadesLower, staff == .lower {
                var faint = context
                faint.opacity = 0.22
                drawNotes(on: staff, top: top, accidentals: accidentals, in: &faint)
            } else {
                drawNotes(on: staff, top: top, accidentals: accidentals, in: &context)
            }
        }
    }

    private func color(_ index: Int) -> Color {
        switch states[index] ?? .waiting {
        case .waiting: .primary
        case .next: palette.start
        case .right: Color(hex: 0x1FA463)
        case .wrong: Color(hex: 0xE5484D)
        }
    }

    private func position(_ index: Int) -> Int { score.position(of: score.notes[index]) ?? 4 }

    private func drawNotes(on staff: Score.Staff, top: Double, accidentals: [Int: Int], in context: inout GraphicsContext) {
        let indices = score.notes.indices.filter { score.notes[$0].drawnStaff == staff }
        func y(_ position: Int) -> Double { top + gap * 4 - Double(position) * gap / 2 }
        func stroke(_ path: Path, _ color: Color, _ width: Double = 1.4) { context.stroke(path, with: .color(color), lineWidth: width) }

        // Eighths and sixteenths within one felt beat share beams: a quarter, or a dotted quarter in 6/8.
        func pulseIndex(_ beat: Double) -> Int { Int(floor((beat - score.meterOrigin) / score.pulse + 0.0001)) }
        var groups: [[Int]] = []
        var group: [Int] = []
        func closeGroup() {
            if group.count > 1 { groups.append(group) }
            group = []
        }
        // Notes struck together in the same voice make one chord.
        func together(_ a: Int, _ b: Int) -> Bool {
            score.notes[a].start == score.notes[b].start && score.notes[a].voice == score.notes[b].voice
        }
        let heads = indices.filter { index in
            // One head per chord for grouping: the first note at each start.
            indices.first { together($0, index) } == index
        }

        for index in heads {
            let note = score.notes[index]
            // Each voice beams on its own.
            if let last = group.last, score.notes[last].voice != note.voice {
                closeGroup()
            }
            guard note.baseLength <= 0.5, !note.isRest else { closeGroup(); continue }
            if let last = group.last {
                let previous = score.notes[last]
                if pulseIndex(previous.start) != pulseIndex(note.start) || abs(previous.start + previous.length - note.start) > 0.001 { closeGroup() }
            }
            group.append(index)
        }
        closeGroup()
        var beamed: [Int: [Int]] = [:]
        for members in groups { for member in members { beamed[member] = members } }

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
                // With two voices, rests move up or down out of each other's way.
                drawRest(note, x: noteX, top: top + (note.voice == 1 ? -gap * 1.5 : note.voice == 2 ? gap * 1.5 : 0), in: &context)
                continue
            }
            let place = position(index)
            let headY = y(place)
            // Ledger lines outside the staff.
            for step in stride(from: -2, through: place, by: -2) where place <= -2 {
                stroke(Path { $0.move(to: CGPoint(x: noteX - gap * 1.2, y: y(step))); $0.addLine(to: CGPoint(x: noteX + gap * 1.2, y: y(step))) }, .primary, 1.2)
            }
            for step in stride(from: 10, through: place, by: 2) where place >= 10 {
                stroke(Path { $0.move(to: CGPoint(x: noteX - gap * 1.2, y: y(step))); $0.addLine(to: CGPoint(x: noteX + gap * 1.2, y: y(step))) }, .primary, 1.2)
            }
            if let alter = accidentals[index] {
                let sign = alter > 0 ? "♯" : alter < 0 ? "♭" : "♮"
                context.draw(Text(sign).font(.system(size: gap * 2)).foregroundStyle(tint),
                             at: CGPoint(x: noteX - gap * 1.7, y: headY - (alter < 0 ? gap * 0.3 : 0)))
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
            // Notes struck together, lowest first, so their fingers and names stack instead of overlapping.
            let chord = indices.filter { together($0, index) && score.notes[$0].pitch != nil }
                .sorted { (score.notes[$0].pitch ?? 0) < (score.notes[$1].pitch ?? 0) }
            let rank = Double(chord.firstIndex(of: index) ?? 0)
            let above = Double(chord.count - 1) - rank
            // Stem, pointing away from the middle line; a chord or a beamed group agrees on one direction.
            // With two voices in a staff, the first always points up and the second down.
            let key = indices.first { together($0, index) } ?? index
            let places = (beamed[key] ?? chord).map { position($0) }
            // A note from the other hand, crossing over, points its stem away from this staff's own notes.
            let stemUp = note.shownStaff != nil ? note.staff == .upper : note.voice == 1 ? true : note.voice == 2 ? false
                : places.isEmpty ? place < 4 : Double(places.reduce(0, +)) / Double(places.count) < 4
            if note.baseLength < 4 {
                let stemX = stemUp ? noteX + gap * 0.6 : noteX - gap * 0.6
                let tip = CGPoint(x: stemX, y: headY + (stemUp ? -gap * 3.4 : gap * 3.4))
                stroke(Path { $0.move(to: CGPoint(x: stemX, y: headY)); $0.addLine(to: tip) }, tint, 1.3)
                stemTips[index] = tip
                if note.baseLength <= 0.5, beamed[index] == nil {
                    for flagIndex in 0..<(note.baseLength <= 0.25 ? 2 : 1) {
                        let from = CGPoint(x: tip.x, y: tip.y + Double(flagIndex) * (stemUp ? gap * 0.9 : -gap * 0.9))
                        var flag = Path()
                        flag.move(to: from)
                        flag.addCurve(to: CGPoint(x: from.x + gap * 0.9, y: from.y + (stemUp ? gap * 2.4 : -gap * 2.4)),
                                      control1: CGPoint(x: from.x + gap * 0.2, y: from.y + (stemUp ? gap : -gap)),
                                      control2: CGPoint(x: from.x + gap * 1.2, y: from.y + (stemUp ? gap * 1.3 : -gap * 1.3)))
                        stroke(flag, tint, 1.5)
                    }
                }
            }
            if note.isStaccato {
                context.fill(Draw.circle(noteX, headY + (stemUp ? gap * 1.1 : -gap * 1.1), gap * 0.17), with: .color(tint))
            }
            if note.isAccented, rank == 0 || chord.count == 1 {
                // An accent sits on the side away from the stem, past any staccato dot.
                let edge = stemUp ? y(position(chord.first ?? index)) + gap * 2 : y(position(chord.last ?? index)) - gap * 2
                var accent = Path()
                accent.move(to: CGPoint(x: noteX - gap * 0.7, y: edge - gap * 0.4))
                accent.addLine(to: CGPoint(x: noteX + gap * 0.7, y: edge))
                accent.addLine(to: CGPoint(x: noteX - gap * 0.7, y: edge + gap * 0.4))
                stroke(accent, tint, 1.4)
            }
            // Fingers stand clear of a triplet's 3 when it sits on their side, and an ornament goes above the top finger.
            let fingersOutward = note.tuplet != nil && (staff == .upper) == stemUp ? gap * 1.7 : 0
            let topFingerY = min(y(position(chord.last ?? index)) - gap * (stemUp ? 4.4 : 1.6), top - gap * 1.2) - fingersOutward
            if let finger = note.finger {
                let lowY = y(position(chord.first ?? index))
                let fingerY = staff == .upper ? topFingerY - rank * gap * 1.35
                    : max(lowY + gap * (stemUp ? 1.6 : 4.4), top + gap * 5.2) + fingersOutward + above * gap * 1.35
                context.draw(Text("\(finger)").font(.system(size: gap * 1.25, weight: .bold)).foregroundStyle(tint.opacity(0.85)),
                             at: CGPoint(x: noteX, y: fingerY))
            }
            if let ornament = note.ornament, rank == Double(chord.count - 1) {
                let hasFingerAbove = staff == .upper && chord.contains { score.notes[$0].finger != nil }
                let markY = hasFingerAbove ? topFingerY - Double(chord.count - 1) * gap * 1.35 - gap * 1.6
                    : min(headY - gap * (stemUp ? 4.6 : 2), top - gap * 1.4)
                drawOrnament(ornament, x: noteX, y: markY, color: tint, in: &context)
            }
            if let noteNames, !note.isTiedFromPrevious {
                let lowest = position(chord.first ?? index)
                let nameY = staff == .upper ? top + gap * 6.3 + max(0, Double(-lowest - 2)) * gap / 2 + above * gap * 1.3
                    : top - gap * 2.4 - rank * gap * 1.3
                // A flat is named from the white key above it, as it is written.
                let name = note.alter < 0 ? noteNames(pitch + 1) + "♭" : noteNames(pitch)
                context.draw(Text(name).font(.system(size: gap * 1.15, weight: .semibold, design: .rounded)).foregroundStyle(tint.opacity(0.8)),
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
        // Beams: one across each group, a second over sixteenths.
        for members in groups {
            let tips = members.compactMap { stemTips[$0] }
            guard tips.count == members.count, let first = tips.first, let last = tips.last else { continue }
            let up = first.y < y(position(members[0]))
            let thickness = gap * 0.45
            let slope = last.x > first.x ? (last.y - first.y) / (last.x - first.x) : 0
            func beamY(_ x: Double, level: Int) -> Double { first.y + slope * (x - first.x) + Double(level) * (up ? gap * 0.8 : -gap * 0.8) }
            func beam(from: Double, to: Double, level: Int, color: Color) {
                var path = Path()
                path.move(to: CGPoint(x: from, y: beamY(from, level: level)))
                path.addLine(to: CGPoint(x: to, y: beamY(to, level: level)))
                path.addLine(to: CGPoint(x: to, y: beamY(to, level: level) + (up ? thickness : -thickness)))
                path.addLine(to: CGPoint(x: from, y: beamY(from, level: level) + (up ? thickness : -thickness)))
                path.closeSubpath()
                context.fill(path, with: .color(color))
            }
            beam(from: first.x, to: last.x, level: 0, color: color(members[0]))
            // Stems that stopped short of a sloped beam reach it.
            for (member, tip) in zip(members, tips) {
                stroke(Path { $0.move(to: tip); $0.addLine(to: CGPoint(x: tip.x, y: beamY(tip.x, level: 0))) }, color(member), 1.3)
            }
            for (offset, member) in members.enumerated() where score.notes[member].baseLength <= 0.25 {
                let x = tips[offset].x
                if offset + 1 < members.count, score.notes[members[offset + 1]].baseLength <= 0.25 {
                    beam(from: x, to: tips[offset + 1].x, level: 1, color: color(member))
                } else if offset == 0 || score.notes[members[offset - 1]].baseLength > 0.25 {
                    // A lone sixteenth gets a short stub, pointing into its group.
                    let stub = offset + 1 < members.count ? gap : -gap
                    beam(from: min(x, x + stub), to: max(x, x + stub), level: 1, color: color(member))
                }
            }
        }
        // A small 3 over or under each triplet, beside its beam.
        for tuplet in score.tuplets where tuplet.staff == staff {
            let members = indices.filter {
                let note = score.notes[$0]
                return note.voice == tuplet.voice && note.start >= tuplet.from - 0.001 && note.start < tuplet.to - 0.001
            }
            guard !members.isEmpty else { continue }
            let tipYs: [Double] = members.compactMap { stemTips[$0].map { Double($0.y) } }
            let headYs: [Double] = members.filter { score.notes[$0].pitch != nil }.map { y(position($0)) }
            var up = tuplet.voice != 2
            if let tipY = tipYs.first, let headY = headYs.first { up = tipY < headY }
            let edge: Double
            if up {
                let candidates: [Double] = tipYs + headYs.map { $0 - gap * 2 }
                edge = candidates.min() ?? top - gap
            } else {
                let candidates: [Double] = tipYs + headYs.map { $0 + gap * 2 }
                edge = candidates.max() ?? top + gap * 5
            }
            let lastStart: Double = members.last.map { score.notes[$0].start } ?? tuplet.from
            let middle: Double = (x(tuplet.from) + x(lastStart)) / 2
            context.draw(Text("\(tuplet.number)").font(.system(size: gap * 1.3, weight: .bold, design: .serif).italic()).foregroundStyle(Color.primary.opacity(0.85)),
                         at: CGPoint(x: middle, y: edge + (up ? -gap * 1.1 : gap * 1.1)))
        }
        // Grace notes: small eighths with a slash, just before their note.
        let graces = score.graces.filter { $0.staff == staff }
        for grace in graces {
            let count = graces.filter { $0.start == grace.start && $0.voice == grace.voice }.count
            let graceX = x(grace.start) - gap * (2.5 + Double(count - 1 - grace.order) * 1.3)
            let place = grace.step - (staff == .upper ? 37 : 25)
            let headY = y(place)
            let tint = Color.primary.opacity(0.85)
            for step in stride(from: -2, through: place, by: -2) where place <= -2 {
                stroke(Path { $0.move(to: CGPoint(x: graceX - gap * 0.8, y: y(step))); $0.addLine(to: CGPoint(x: graceX + gap * 0.8, y: y(step))) }, .primary, 1)
            }
            for step in stride(from: 10, through: place, by: 2) where place >= 10 {
                stroke(Path { $0.move(to: CGPoint(x: graceX - gap * 0.8, y: y(step))); $0.addLine(to: CGPoint(x: graceX + gap * 0.8, y: y(step))) }, .primary, 1)
            }
            var head = context
            head.translateBy(x: graceX, y: headY)
            head.rotate(by: .degrees(-20))
            head.fill(Path(ellipseIn: CGRect(x: -gap * 0.44, y: -gap * 0.32, width: gap * 0.88, height: gap * 0.64)), with: .color(tint))
            if grace.alter != 0, grace.alter != Score.keyAlter(letter: grace.step % 7, key: score.key) {
                context.draw(Text(grace.alter > 0 ? "♯" : "♭").font(.system(size: gap * 1.3)).foregroundStyle(tint),
                             at: CGPoint(x: graceX - gap * 1.1, y: headY - (grace.alter < 0 ? gap * 0.2 : 0)))
            }
            let stemX = graceX + gap * 0.4
            let tipY = headY - gap * 2.5
            stroke(Path { $0.move(to: CGPoint(x: stemX, y: headY)); $0.addLine(to: CGPoint(x: stemX, y: tipY)) }, tint, 1)
            var flag = Path()
            flag.move(to: CGPoint(x: stemX, y: tipY))
            flag.addQuadCurve(to: CGPoint(x: stemX + gap * 0.7, y: tipY + gap * 1.6), control: CGPoint(x: stemX + gap * 0.8, y: tipY + gap * 0.6))
            stroke(flag, tint, 1.1)
            // The slash that marks a quick grace note.
            stroke(Path { $0.move(to: CGPoint(x: stemX - gap * 0.5, y: tipY + gap * 1.5)); $0.addLine(to: CGPoint(x: stemX + gap * 0.8, y: tipY + gap * 0.4)) }, tint, 1)
        }
        // Wedges under the staff.
        for wedge in score.hairpins where wedge.staff == staff {
            let fromX = x(wedge.from) - gap * 0.4, toX = x(wedge.to) - gap * 0.8
            let wedgeY = staff == .upper ? top + gap * (showsNames ? 8.4 : 6.2) : top + gap * 7
            let open = gap * 0.75
            var path = Path()
            if wedge.isCrescendo {
                path.move(to: CGPoint(x: toX, y: wedgeY - open)); path.addLine(to: CGPoint(x: fromX, y: wedgeY)); path.addLine(to: CGPoint(x: toX, y: wedgeY + open))
            } else {
                path.move(to: CGPoint(x: fromX, y: wedgeY - open)); path.addLine(to: CGPoint(x: toX, y: wedgeY)); path.addLine(to: CGPoint(x: fromX, y: wedgeY + open))
            }
            stroke(path, .primary.opacity(0.8), 1.3)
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
        // The sustain pedal, under the lowest staff: “Ped.” then a line to where it is let up.
        if staff == (score.hasLower ? .lower : .upper) {
            let pedalY = top + gap * (staff == .lower ? 9.6 : (showsNames ? 10.2 : 8.4))
            for pedal in score.pedals {
                let fromX = x(pedal.from), toX = x(pedal.to) - gap * 0.9
                context.draw(Text("Ped.").font(.system(size: gap * 1.25, weight: .semibold, design: .serif).italic()).foregroundStyle(Color.primary),
                             at: CGPoint(x: fromX + gap * 1.3, y: pedalY))
                if toX > fromX + gap * 3.2 {
                    var line = Path()
                    line.move(to: CGPoint(x: fromX + gap * 2.9, y: pedalY + gap * 0.5))
                    line.addLine(to: CGPoint(x: toX, y: pedalY + gap * 0.5))
                    line.addLine(to: CGPoint(x: toX, y: pedalY - gap * 0.6))
                    stroke(line, .primary.opacity(0.7), 1.2)
                }
            }
        }
        for mark in score.marks where mark.staff == staff {
            // Lower when an accent hangs under the note it marks.
            let accented = score.notes.contains { $0.staff == staff && $0.isAccented && abs($0.start - mark.start) < 0.001 }
            let markY = (staff == .upper ? top + gap * (showsNames ? 8.4 : 6.2) : top + gap * 7) + (accented ? gap * 1.4 : 0)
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

    /// “tr” for a trill, a short zigzag for a mordent, above the note.
    private func drawOrnament(_ ornament: Score.Ornament, x noteX: Double, y markY: Double, color: Color, in context: inout GraphicsContext) {
        switch ornament {
        case .trill:
            context.draw(Text("tr").font(.system(size: gap * 1.6, weight: .bold, design: .serif).italic()).foregroundStyle(color),
                         at: CGPoint(x: noteX, y: markY))
        case .mordent:
            var path = Path()
            let width = gap * 0.45
            path.move(to: CGPoint(x: noteX - width * 2, y: markY + gap * 0.3))
            for step in 1...4 {
                path.addLine(to: CGPoint(x: noteX - width * 2 + Double(step) * width, y: markY + (step % 2 == 1 ? -gap * 0.35 : gap * 0.3)))
            }
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: gap * 0.22, lineCap: .round, lineJoin: .round))
        }
    }

    private func drawRest(_ note: Score.Note, x noteX: Double, top: Double, in context: inout GraphicsContext) {
        let ink = Color.primary.opacity(0.85)
        // A rest filling a whole bar is written as a whole rest, whatever the time signature.
        let fillsBar = abs(note.length - Double(score.beatsPerBar)) < 0.001 && score.barLines.contains { abs($0 - note.start) < 0.001 }
        if note.isDotted, note.baseLength < 4, !fillsBar {
            context.fill(Draw.circle(noteX + gap * 1.1, top + gap * 1.5, gap * 0.17), with: .color(ink))
        }
        switch fillsBar ? 4 : note.baseLength {
        case 4:
            // Hangs from the fourth line, in the middle of the bar.
            let bar = score.bar(at: note.start)
            let middle = (x(score.barLines[bar]) + x(score.barLines[safe: bar + 1] ?? score.length) - barPadding) / 2 - gap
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
            if note.baseLength <= 0.25 {
                context.fill(Draw.circle(noteX - gap * 0.55, top + gap * 2.5, gap * 0.3), with: .color(ink))
            }
            context.fill(Draw.circle(noteX - gap * 0.25, top + gap * 1.6, gap * 0.3), with: .color(ink))
            var path = Path()
            path.move(to: CGPoint(x: noteX - gap * 0.25, y: top + gap * 1.8))
            path.addQuadCurve(to: CGPoint(x: noteX + gap * 0.55, y: top + gap * 1.4), control: CGPoint(x: noteX + gap * 0.2, y: top + gap * 2))
            path.addLine(to: CGPoint(x: noteX - gap * 0.1, y: top + gap * 3.2))
            context.stroke(path, with: .color(ink), lineWidth: gap * 0.18)
        }
    }
}
