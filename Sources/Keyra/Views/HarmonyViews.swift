import KeyraCore
import SwiftUI

struct ChordsView: View {
    @Environment(AppModel.self) private var model
    @State private var root = 0
    @State private var quality = Chord.Quality.major
    @State private var inversion = 0
    @State private var hand = Chord.Hand.right

    private var chord: Chord { Chord(root: 60 + root, quality: quality) }
    private var notes: [Int] {
        let notes = chord.notes(inversion: inversion)
        // High roots would run off a 25-key view.
        return notes[notes.count - 1] > 84 ? notes.map { $0 - 12 } : notes
    }
    private var fingers: [Int] { chord.fingers(inversion: inversion, hand: hand) }
    private var isHeld: Bool { model.userHeld == Set(notes) }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 40) {
                VStack(spacing: 8) {
                    Text(chord.symbol).font(.system(size: 60, weight: .bold, design: .rounded)).foregroundStyle(model.screen.palette.gradient)
                    Text(zip(notes, fingers).map { "\(model.name($0)) (\($1))" }.joined(separator: "  ")).font(.title3)
                    Label(prompt, systemImage: isHeld ? "checkmark.circle.fill" : "hand.point.down")
                        .foregroundStyle(isHeld ? Color.green : Color.secondary)
                }
                .frame(width: 320)
                HandView(notes: notes, fingers: fingers, hand: hand).frame(width: 380, height: 220).clipShape(RoundedRectangle(cornerRadius: 14)).card(padding: 12)
            }
            HStack {
                RootPicker(root: $root)
                Picker(L("Loại"), selection: $quality) { ForEach(Chord.Quality.allCases, id: \.self) { Text($0.title).tag($0) } }
                    .frame(width: 210)
                Picker(L("Thế bấm"), selection: $inversion) {
                    ForEach(0..<chord.inversionCount, id: \.self) { Text($0 == 0 ? L("Gốc") : L("Đảo \($0)")).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 230)
                Picker(L("Tay"), selection: $hand) {
                    Text(L("Tay trái")).tag(Chord.Hand.left)
                    Text(L("Tay phải")).tag(Chord.Hand.right)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 160)
                Button(L("Nghe"), systemImage: "speaker.wave.2") {
                    model.play(notes.map { RecordedNote(note: $0, velocity: 85, start: 0, duration: 1.2) }, id: "chord")
                }
            }
        }
        .padding()
        .onChange(of: quality) { inversion = min(inversion, chord.inversionCount - 1) }
        .onChange(of: notes) { model.releaseMouse() }
        .onChange(of: isHeld) { if isHeld { model.count() } }
        .preference(key: TargetsKey.self, value: Dictionary(uniqueKeysWithValues: zip(notes, fingers.map { "\($0)" })))
    }

    private var prompt: String {
        if isHeld { return L("Đúng rồi") }
        return model.latchesMouse ? L("Click lần lượt các phím có viền") : L("Nhấn cùng lúc các phím có viền")
    }
}

/// A hand seen from above, fingertips resting on the keys to press.
///
/// Fingers are drawn as tapered shapes along a gentle curve, with knuckle creases and nails,
/// coming out of a palm whose wrist runs off the bottom edge. The thumb joins at the side of the palm.
struct HandView: View {
    let notes: [Int]
    let fingers: [Int]
    let hand: Chord.Hand

    private enum Skin {
        static let light = Color(hex: 0xF8D3B5)
        static let mid = Color(hex: 0xEFB994)
        static let shadow = Color(hex: 0xD99872)
        static let outline = Color(hex: 0xB0694A)
        static let crease = Color(hex: 0xC27E5C)
        static let nail = Color(hex: 0xFCE6DC)
        static let nailEdge = Color(hex: 0xE7B6A2)
    }

    var body: some View {
        Canvas { context, size in
            // Room on the thumb side for the thumb and palm, and about eleven white keys in all,
            // so fingers come out about as wide as the keys.
            var low = notes.min()! - (hand == .right ? 5 : 3)
            var high = notes.max()! + (hand == .right ? 4 : 6)
            while (low...high).filter({ !Note.isBlack($0) }).count < 11 {
                if hand == .right { low -= 1 } else { high += 1 }
                if (low...high).filter({ !Note.isBlack($0) }).count < 11 { if hand == .right { high += 1 } else { low -= 1 } }
            }
            if Note.isBlack(low) { low -= 1 }
            if Note.isBlack(high) { high += 1 }
            let layout = PianoLayout(range: low...high)
            let unit = size.width / Double(layout.whiteCount)
            let keyHeight = size.height * 0.62
            let pressed = Set(notes)
            for key in layout.keys.filter({ !$0.isBlack }) + layout.keys.filter(\.isBlack) {
                let rect = CGRect(x: key.x * unit + 1, y: 0, width: key.width * unit - 2, height: key.height * keyHeight)
                let isPressed = pressed.contains(key.note)
                let shade: GraphicsContext.Shading = isPressed
                    ? Draw.shade(Palette.pink.start.opacity(key.isBlack ? 0.95 : 0.35), Palette.pink.start.opacity(key.isBlack ? 0.75 : 0.18), from: 0, to: rect.maxY)
                    : key.isBlack ? Draw.shade(Color(white: 0.32), Color(white: 0.08), from: 0, to: rect.maxY)
                    : Draw.shade(.white, Color(white: 0.92), from: 0, to: rect.maxY)
                context.fill(Path(roundedRect: rect, cornerRadius: 5), with: shade)
                if !key.isBlack { context.stroke(Path(roundedRect: rect, cornerRadius: 5), with: .color(.black.opacity(0.18)), lineWidth: 0.7) }
            }

            // Where each fingertip rests, by finger number.
            var tips: [Int: CGPoint] = [:]
            for (note, finger) in zip(notes, fingers) {
                guard let key = layout.keys.first(where: { $0.note == note }) else { continue }
                let depth = key.isBlack ? 0.42 : (finger == 1 ? 0.84 : finger == 5 ? 0.7 : 0.6)
                tips[finger] = CGPoint(x: (key.x + key.width / 2) * unit, y: depth * keyHeight)
            }
            let playing = Set(tips.keys)
            let direction = hand == .right ? 1.0 : -1.0
            let spacing = min(unit * 0.95, size.width * 0.12)
            // Resting fingers sit between their neighbours, near the front of the keys.
            for finger in 1...5 where !playing.contains(finger) {
                let below = playing.filter { $0 < finger }.max(), above = playing.filter { $0 > finger }.min()
                if let below, let above, let a = tips[below], let b = tips[above] {
                    let share = Double(finger - below) / Double(above - below)
                    tips[finger] = CGPoint(x: a.x + (b.x - a.x) * share, y: keyHeight * 0.98)
                } else if let near = below ?? above, let point = tips[near] {
                    tips[finger] = CGPoint(x: point.x + direction * Double(finger - near) * spacing, y: keyHeight * 0.98)
                }
            }
            guard tips.count == 5 else { return }

            // Knuckles of fingers 2 to 5 lie on a soft arch; the hand centres under fingers 2 to 5.
            let center = (2...5).compactMap { tips[$0]?.x }.reduce(0, +) / 4
            let knuckleY = size.height * 0.8
            func knuckle(_ finger: Int) -> CGPoint {
                let offset = Double(finger) - 3.5
                return CGPoint(x: center + direction * offset * spacing, y: knuckleY + abs(offset) * abs(offset) * 3)
            }
            let width = min(spacing * 0.76, 30)
            let thumbBase = CGPoint(x: center - direction * spacing * 1.75, y: knuckleY + width * 1.3)

            // The back of the hand, wrist running off the bottom.
            let outer = knuckle(5), inner = knuckle(2)
            var palm = Path()
            palm.move(to: CGPoint(x: outer.x + direction * width * 0.55, y: outer.y - 2))
            palm.addCurve(to: CGPoint(x: outer.x - direction * width * 0.1, y: size.height + 30),
                          control1: CGPoint(x: outer.x + direction * width * 0.9, y: outer.y + 30),
                          control2: CGPoint(x: outer.x + direction * width * 0.3, y: size.height))
            palm.addLine(to: CGPoint(x: thumbBase.x + direction * width * 0.6, y: size.height + 30))
            palm.addCurve(to: CGPoint(x: thumbBase.x - direction * width * 0.2, y: thumbBase.y - width * 0.6),
                          control1: CGPoint(x: thumbBase.x - direction * width * 0.2, y: size.height + 10),
                          control2: CGPoint(x: thumbBase.x - direction * width * 0.5, y: thumbBase.y))
            palm.addCurve(to: CGPoint(x: inner.x - direction * width * 0.55, y: inner.y - 2),
                          control1: CGPoint(x: thumbBase.x + direction * width * 0.2, y: thumbBase.y - width * 1.6),
                          control2: CGPoint(x: inner.x - direction * width * 0.9, y: inner.y + 6))
            for finger in 3...5 {
                let point = knuckle(finger)
                palm.addLine(to: CGPoint(x: point.x, y: point.y - width * 0.35))
            }
            palm.closeSubpath()

            /// One finger from its base to its tip, wider at the base, with a rounded end.
            func fingerShape(from base: CGPoint, to tip: CGPoint, baseWidth: Double, tipWidth: Double, bend: Double) -> (shape: Path, along: (Double) -> (point: CGPoint, normal: CGPoint, width: Double)) {
                let control = CGPoint(x: (base.x + tip.x) / 2 + bend, y: (base.y + tip.y) / 2)
                func along(_ t: Double) -> (point: CGPoint, normal: CGPoint, width: Double) {
                    let point = CGPoint(x: (1 - t) * (1 - t) * base.x + 2 * (1 - t) * t * control.x + t * t * tip.x,
                                        y: (1 - t) * (1 - t) * base.y + 2 * (1 - t) * t * control.y + t * t * tip.y)
                    let dx = 2 * (1 - t) * (control.x - base.x) + 2 * t * (tip.x - control.x)
                    let dy = 2 * (1 - t) * (control.y - base.y) + 2 * t * (tip.y - control.y)
                    let length = max((dx * dx + dy * dy).squareRoot(), 0.001)
                    // Slightly fuller around the middle joint, like a real finger.
                    let swell = sin(t * .pi) * 0.06
                    return (point, CGPoint(x: -dy / length, y: dx / length), (baseWidth + (tipWidth - baseWidth) * t) * (1 + swell))
                }
                let steps = 14
                let samples = (0...steps).map { along(Double($0) / Double(steps)) }
                var path = Path()
                path.move(to: CGPoint(x: samples[0].point.x + samples[0].normal.x * samples[0].width / 2, y: samples[0].point.y + samples[0].normal.y * samples[0].width / 2))
                for sample in samples.dropFirst() {
                    path.addLine(to: CGPoint(x: sample.point.x + sample.normal.x * sample.width / 2, y: sample.point.y + sample.normal.y * sample.width / 2))
                }
                // Round off the tip with two curves through the point just beyond it.
                let end = samples[steps]
                let forward = CGPoint(x: end.normal.y, y: -end.normal.x)
                let half = end.width / 2
                let left = CGPoint(x: end.point.x + end.normal.x * half, y: end.point.y + end.normal.y * half)
                let right = CGPoint(x: end.point.x - end.normal.x * half, y: end.point.y - end.normal.y * half)
                let top = CGPoint(x: end.point.x + forward.x * half, y: end.point.y + forward.y * half)
                path.addQuadCurve(to: top, control: CGPoint(x: left.x + forward.x * half, y: left.y + forward.y * half))
                path.addQuadCurve(to: right, control: CGPoint(x: right.x + forward.x * half, y: right.y + forward.y * half))
                for sample in samples.reversed() {
                    path.addLine(to: CGPoint(x: sample.point.x - sample.normal.x * sample.width / 2, y: sample.point.y - sample.normal.y * sample.width / 2))
                }
                path.closeSubpath()
                return (path, along)
            }

            struct Finger { let number: Int; let shape: Path; let along: (Double) -> (point: CGPoint, normal: CGPoint, width: Double) }
            var drawn: [Finger] = []
            // The thumb lies under the index finger, so it goes first.
            for finger in [1, 5, 4, 3, 2] {
                guard let tip = tips[finger] else { continue }
                let isThumb = finger == 1
                // Bases start inside the palm; the palm is laid over them again below to hide the seam.
                let joint = isThumb ? thumbBase : knuckle(finger)
                let base = CGPoint(x: joint.x, y: joint.y + width * 0.8)
                let baseWidth = width * (isThumb ? 1.18 : finger == 5 ? 0.86 : 1)
                let bend = isThumb ? direction * width * 0.9 : (tip.x - base.x) * -0.25
                let made = fingerShape(from: base, to: tip, baseWidth: baseWidth, tipWidth: baseWidth * 0.8, bend: bend)
                drawn.append(Finger(number: finger, shape: made.shape, along: made.along))
            }

            // A soft shadow under the whole hand.
            var shadow = context
            shadow.addFilter(.blur(radius: 7))
            shadow.translateBy(x: 3, y: 6)
            shadow.fill(palm, with: .color(.black.opacity(0.22)))
            for finger in drawn { shadow.fill(finger.shape, with: .color(.black.opacity(0.22))) }

            func skin(across center: CGPoint, normal: CGPoint, width: Double) -> GraphicsContext.Shading {
                .linearGradient(Gradient(stops: [.init(color: Skin.shadow, location: 0), .init(color: Skin.light, location: 0.42), .init(color: Skin.mid, location: 1)]),
                                startPoint: CGPoint(x: center.x - normal.x * width / 2 * direction, y: center.y - normal.y * width / 2),
                                endPoint: CGPoint(x: center.x + normal.x * width / 2 * direction, y: center.y + normal.y * width / 2))
            }

            context.fill(palm, with: .linearGradient(Gradient(colors: [Skin.light, Skin.mid, Skin.shadow]),
                                                      startPoint: CGPoint(x: center, y: knuckleY - 10), endPoint: CGPoint(x: center + direction * spacing, y: size.height)))
            context.stroke(palm, with: .color(Skin.outline.opacity(0.55)), lineWidth: 1.2)
            // Knuckle bumps.
            for finger in 2...5 {
                let point = knuckle(finger)
                context.fill(Path(ellipseIn: CGRect(x: point.x - width * 0.32, y: point.y - width * 0.1, width: width * 0.64, height: width * 0.4)),
                             with: .color(Skin.light.opacity(0.9)))
            }

            for finger in drawn {
                let middle = finger.along(0.5)
                context.fill(finger.shape, with: skin(across: middle.point, normal: middle.normal, width: middle.width))
                context.stroke(finger.shape, with: .color(Skin.outline.opacity(0.6)), lineWidth: 1.1)
                // Joint creases.
                for t in (finger.number == 1 ? [0.55] : [0.42, 0.7]) {
                    let joint = finger.along(t)
                    var crease = Path()
                    crease.move(to: CGPoint(x: joint.point.x - joint.normal.x * joint.width * 0.28, y: joint.point.y - joint.normal.y * joint.width * 0.28))
                    crease.addQuadCurve(to: CGPoint(x: joint.point.x + joint.normal.x * joint.width * 0.28, y: joint.point.y + joint.normal.y * joint.width * 0.28),
                                        control: CGPoint(x: joint.point.x + joint.normal.y * 2.5, y: joint.point.y - joint.normal.x * 2.5))
                    context.stroke(crease, with: .color(Skin.crease.opacity(0.55)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                }
                // The nail, just behind the tip.
                let nail = finger.along(0.9)
                var board = context
                board.translateBy(x: nail.point.x, y: nail.point.y)
                board.rotate(by: .radians(atan2(nail.normal.y, nail.normal.x)))
                let nailRect = CGRect(x: -nail.width * 0.3, y: -nail.width * 0.36, width: nail.width * 0.6, height: nail.width * 0.62)
                board.fill(Path(roundedRect: nailRect, cornerRadius: nail.width * 0.26), with: .color(Skin.nail))
                board.stroke(Path(roundedRect: nailRect, cornerRadius: nail.width * 0.26), with: .color(Skin.nailEdge), lineWidth: 0.9)
            }

            // Cover where the fingers meet the palm, so each finger grows out of the hand without a seam.
            var cover = context
            cover.clip(to: Path(CGRect(x: 0, y: knuckleY + width * 0.15, width: size.width, height: size.height)))
            cover.fill(palm, with: .linearGradient(Gradient(colors: [Skin.light, Skin.mid, Skin.shadow]),
                                                   startPoint: CGPoint(x: center, y: knuckleY - 10), endPoint: CGPoint(x: center + direction * spacing, y: size.height)))
            cover.stroke(palm, with: .color(Skin.outline.opacity(0.55)), lineWidth: 1.2)
            for finger in 2...5 {
                let point = knuckle(finger)
                cover.fill(Path(ellipseIn: CGRect(x: point.x - width * 0.3, y: point.y + width * 0.1, width: width * 0.6, height: width * 0.36)),
                           with: .color(Skin.light.opacity(0.9)))
            }

            // Finger numbers sit just above the tips of the playing fingers.
            for finger in drawn where playing.contains(finger.number) {
                let tip = finger.along(1)
                let heading = CGPoint(x: tip.normal.y, y: -tip.normal.x)
                let badge = CGPoint(x: tip.point.x + heading.x * (tip.width / 2 + 11), y: tip.point.y + heading.y * (tip.width / 2 + 11))
                context.fill(Draw.circle(badge.x, badge.y, 10), with: .color(.white))
                context.fill(Draw.circle(badge.x, badge.y, 8.5), with: .color(Palette.pink.start))
                context.draw(Text("\(finger.number)").font(.system(size: 12, weight: .heavy)).foregroundStyle(Color.white), at: badge)
            }
        }
        .accessibilityLabel(L("Hình bàn tay, các ngón \(fingers.map { "\($0)" }.joined(separator: ", "))"))
    }
}

struct ProgressionsView: View {
    @Environment(AppModel.self) private var model
    @State private var progression = Progression.all[0]
    @State private var key = 0
    @State private var style = Accompaniment.block

    var body: some View {
        let piece = Harmony.piece(progression, key: key, style: style)
        VStack(spacing: 8) {
            HStack {
                Picker(L("Vòng"), selection: $progression) { ForEach(Progression.all) { Text($0.title).tag($0) } }.frame(width: 270)
                Picker(L("Giọng"), selection: $key) { ForEach(0..<12, id: \.self) { Text(model.name($0)).tag($0) } }.frame(width: 140)
                Picker(L("Kiểu đệm"), selection: $style) { ForEach(Accompaniment.allCases, id: \.self) { Text($0.title).tag($0) } }
                    .frame(width: 210)
            }
            .padding(.top)
            LessonPlayer(piece: piece).id(piece.id)
        }
    }
}

struct CircleView: View {
    @Environment(AppModel.self) private var model
    @State private var position = 0

    private var key: Int { Harmony.circleOfFifths[position] }

    var body: some View {
        HStack(spacing: 50) {
            ZStack {
                Circle().stroke(model.screen.palette.gradient, style: StrokeStyle(lineWidth: 3, dash: [4, 8])).opacity(0.35).frame(width: 270, height: 270)
                Companion(size: 120)
                ForEach(0..<12, id: \.self) { index in
                    let angle = Double(index) * .pi / 6 - .pi / 2
                    Button { position = index } label: {
                        VStack(spacing: 0) {
                            Text(Harmony.circleLabels[index]).font(.title3.bold())
                            Text(Harmony.relativeMinorLabels[index]).font(.caption)
                        }
                        .frame(width: 58, height: 58)
                        .foregroundStyle(index == position ? Color.white : Color.primary)
                        // Hues run around the circle, so close keys look alike.
                        .background(index == position ? model.tint : Color(hue: Double(index) / 12, saturation: 0.65, brightness: 0.95).opacity(0.3), in: Circle())
                        .shadow(color: model.tint.opacity(index == position ? 0.5 : 0), radius: 8, y: 3)
                    }
                    .buttonStyle(CardButtonStyle())
                    .offset(x: cos(angle) * 135, y: sin(angle) * 135)
                }
            }
            .frame(width: 340, height: 340)
            VStack(alignment: .leading, spacing: 14) {
                Text(L("\(Harmony.circleLabels[position]) trưởng")).font(.largeTitle.bold())
                Text(L("\(Harmony.signature(position: position)), giọng thứ song song \(Harmony.relativeMinorLabels[position])"))
                    .foregroundStyle(.secondary)
                Text(L("Hợp âm thuộc giọng này, click để nghe:"))
                HStack {
                    ForEach(Harmony.diatonic(key: key), id: \.numeral) { item in
                        Button {
                            model.play(item.chord.notes(inversion: 0).map { RecordedNote(note: $0, velocity: 85, start: 0, duration: 1) }, id: "circle")
                        } label: {
                            VStack { Text(item.chord.symbol).font(.headline); Text(item.numeral).font(.caption) }.frame(minWidth: 40)
                        }
                    }
                }
                Text(L("Hai giọng đứng cạnh nhau chỉ khác một nốt, nên chuyển qua lại nghe rất tự nhiên.")).foregroundStyle(.secondary)
            }
            .frame(maxWidth: 480)
            .card(padding: 24)
        }
        .padding()
    }
}

struct FreePlayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 14) {
            Text(Chord.identify(model.userHeld) ?? (model.userHeld.isEmpty ? L("Chơi bất kỳ") : "…"))
                .font(.system(size: 80, weight: .bold, design: .rounded))
                .foregroundStyle(model.screen.palette.gradient)
            Text(model.userHeld.isEmpty ? L("App hiện tên hợp âm bạn đang bấm.") : model.userHeld.sorted().map { model.name($0) }.joined(separator: "  "))
                .font(.title2).foregroundStyle(.secondary)
            HStack(spacing: 20) {
                Toggle(L("Chia đàn: trái bass, phải tiếng chính"), isOn: $model.splitsKeyboard)
                Button(L("Nhả hết phím")) { model.releaseMouse() }
            }
            HStack(spacing: 24) {
                Slider(value: $model.reverb, in: 0...1) { Text(L("Vang")) }.frame(width: 260)
                Slider(value: $model.echo, in: 0...1) { Text(L("Dội")) }.frame(width: 260)
            }
            .card()
            Text(L("Bật nhịp trống ở thanh công cụ để chơi cùng.")).foregroundStyle(.secondary)
        }
    }
}

struct EarView: View {
    @Environment(AppModel.self) private var model
    @State private var mode = EarQuestion.Mode.note
    @State private var question = EarQuestion.random(.note)
    @State private var correct = 0
    @State private var wrong = 0
    @State private var message = L("Nhấn Nghe để bắt đầu.")

    var body: some View {
        VStack(spacing: 16) {
            Picker(L("Bài"), selection: $mode) {
                Text(L("Đoán nốt")).tag(EarQuestion.Mode.note)
                Text(L("Đoán quãng")).tag(EarQuestion.Mode.interval)
                Text(L("Đoán hợp âm")).tag(EarQuestion.Mode.chord)
            }
            .pickerStyle(.segmented).labelsHidden().frame(width: 380)
            HStack(spacing: 24) {
                Companion(size: 130)
                MainButton(title: L("Nghe")) { listen() }
            }
            Text(message).font(.title2)
            if mode == .note {
                Button(L("Nghe Đô giữa để so sánh")) {
                    model.play([RecordedNote(note: 60, velocity: 85, start: 0, duration: 1)], id: "reference")
                }
            } else {
                HStack {
                    ForEach(Array(EarQuestion.options(mode).enumerated()), id: \.offset) { index, title in
                        Button(title) { grade(index == question.answer) }.controlSize(.large)
                    }
                }
            }
            HStack(spacing: 30) { Stat(title: "Đúng", value: "\(correct)"); Stat(title: "Sai", value: "\(wrong)") }
        }
        .onChange(of: mode) { question = .random(mode); message = L("Nhấn Nghe để bắt đầu.") }
        .onPianoKey { played in
            guard mode == .note else { return }
            let isRight = Note.pitchClass(played.note) == Note.pitchClass(question.root)
            model.mark(played.note, correct: isRight, expected: question.root)
            grade(isRight)
        }
    }

    private func listen() {
        // Hide the playing keys: they would give the answer away.
        model.play(question.sound, id: "ear", hidden: true)
        message = mode == .note ? L("Tìm phím vừa nghe.") : L("Bạn nghe thấy gì?")
    }

    private func grade(_ isRight: Bool) {
        if isRight {
            correct += 1
            model.count()
            question = .random(mode)
            message = L("Đúng rồi. Nghe câu tiếp theo nhé.")
        } else {
            wrong += 1
            message = L("Chưa đúng, nghe lại thử xem.")
        }
    }
}

struct TheoryView: View {
    private struct Card: Identifiable {
        let id: Int
        let title: String
        let text: String
        let question: String
        let options: [String]
        let answer: Int
    }

    private static var cards: [Card] { [
        Card(id: 0, title: L("Tên nốt"), text: L("Có 7 nốt trắng: C D E F G A B, tức Đô Rê Mi Fa Sol La Si, rồi lặp lại. Nốt C luôn nằm ngay bên trái nhóm hai phím đen."),
             question: L("Nốt nào nằm bên trái nhóm hai phím đen?"), options: ["C", "F", "A"], answer: 0),
        Card(id: 1, title: L("Cung và nửa cung"), text: L("Hai phím sát nhau, kể cả phím đen, cách nhau nửa cung. Hai nửa cung là một cung. E–F và B–C không có phím đen ở giữa nên chỉ cách nửa cung."),
             question: L("Cặp nào cách nhau nửa cung?"), options: ["C–D", "E–F", "G–A"], answer: 1),
        Card(id: 2, title: L("Dấu thăng và giáng"), text: L("Dấu thăng ♯ nâng nốt lên nửa cung, dấu giáng ♭ hạ xuống nửa cung. C♯ và D♭ là cùng một phím."),
             question: L("F♯ cùng phím với nốt nào?"), options: ["E♭", "A♭", "G♭"], answer: 2),
        Card(id: 3, title: L("Âm giai trưởng"), text: L("Công thức: cung, cung, nửa, cung, cung, cung, nửa. Bắt đầu từ C thì toàn phím trắng."),
             question: L("Sol trưởng có nốt nào là phím đen?"), options: ["F♯", "C♯", "B♭"], answer: 0),
        Card(id: 4, title: L("Hợp âm ba nốt"), text: L("Hợp âm trưởng gồm nốt gốc, cách 4 nửa cung và cách 7 nửa cung. Hạ nốt giữa xuống nửa cung thì thành hợp âm thứ, nghe buồn hơn."),
             question: L("Đô thứ gồm những nốt nào?"), options: ["C E G", "C E♭ G", "C F G"], answer: 1),
        Card(id: 5, title: L("Đảo hợp âm"), text: L("Đảo hợp âm là đổi nốt thấp nhất, các nốt vẫn như cũ. Nhờ đó tay di chuyển ít hơn khi chuyển hợp âm."),
             question: L("Đảo 1 của C có nốt thấp nhất là gì?"), options: ["C", "G", "E"], answer: 2),
        Card(id: 6, title: L("Trường độ"), text: L("Trong nhịp 4/4: nốt tròn 4 phách, nốt trắng 2 phách, nốt đen 1 phách, nốt móc đơn nửa phách."),
             question: L("Một ô nhịp 4/4 chứa bao nhiêu nốt móc đơn?"), options: ["8", "4", "16"], answer: 0),
        Card(id: 7, title: L("Bậc I, IV, V"), text: L("Ba hợp âm bậc 1, 4 và 5 đủ để đệm rất nhiều bài hát. Trong Đô trưởng đó là C, F và G."),
             question: L("Trong Sol trưởng, bậc I, IV, V là gì?"), options: ["G A B", "G C D", "G D E"], answer: 1),
    ] }

    @Environment(AppModel.self) private var model
    @State private var answers: [Int: Int] = [:]

    var body: some View {
        ScrollView {
            HeroCard(palette: model.screen.palette, artwork: .reading) {
                Text(L("Nhạc lý dễ hiểu")).font(.system(size: 34, weight: .bold, design: .rounded))
                Text(L("Tám ý ngắn, mỗi ý một câu đố.")).font(.title3)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 340), spacing: 16)], spacing: 16) {
                ForEach(Self.cards) { card in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(card.title).font(.title3.bold())
                            Spacer()
                            if model.data.completed.contains("theory-\(card.id)") {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.green)
                            }
                        }
                        Text(card.text)
                        Text(card.question).fontWeight(.semibold)
                        HStack {
                            ForEach(card.options.indices, id: \.self) { index in
                                Button(card.options[index]) { choose(index, in: card) }
                            }
                            if let chosen = answers[card.id] {
                                Text(chosen == card.answer ? L("✓ Đúng") : L("✕ Thử lại"))
                                    .foregroundStyle(chosen == card.answer ? Color.green : Color.red)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
                    .card()
                }
            }
            .padding(24)
        }
    }

    private func choose(_ index: Int, in card: Card) {
        answers[card.id] = index
        if index == card.answer { model.complete("theory-\(card.id)") }
    }
}
