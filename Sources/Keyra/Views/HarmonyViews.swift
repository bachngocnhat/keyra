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
                Picker("Loại", selection: $quality) { ForEach(Chord.Quality.allCases, id: \.self) { Text($0.title).tag($0) } }
                    .frame(width: 210)
                Picker("Thế bấm", selection: $inversion) {
                    ForEach(0..<chord.inversionCount, id: \.self) { Text($0 == 0 ? "Gốc" : "Đảo \($0)").tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 230)
                Picker("Tay", selection: $hand) {
                    Text("Tay trái").tag(Chord.Hand.left)
                    Text("Tay phải").tag(Chord.Hand.right)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 160)
                Button("Nghe", systemImage: "speaker.wave.2") {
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
        if isHeld { return "Đúng rồi" }
        return model.latchesMouse ? "Click lần lượt các phím có viền" : "Nhấn cùng lúc các phím có viền"
    }
}

/// A stylised hand from above, fingertips on the keys to press.
struct HandView: View {
    let notes: [Int]
    let fingers: [Int]
    let hand: Chord.Hand

    var body: some View {
        Canvas { context, size in
            let low = notes[0] / 12 * 12
            // Just enough white keys to hold the chord with some air around it.
            let high = max(notes[notes.count - 1] + 3, low + 16)
            let layout = PianoLayout(range: low...(Note.isBlack(high) ? high + 1 : high))
            let unit = size.width / Double(layout.whiteCount)
            let keyHeight = size.height * 0.6
            for key in layout.keys.filter({ !$0.isBlack }) + layout.keys.filter(\.isBlack) {
                let rect = CGRect(x: key.x * unit + 1, y: 0, width: key.width * unit - 2, height: key.height * keyHeight)
                let shade = key.isBlack ? Draw.shade(Color(white: 0.32), Color(white: 0.08), from: 0, to: rect.maxY)
                    : Draw.shade(.white, Color(white: 0.92), from: 0, to: rect.maxY)
                context.fill(Path(roundedRect: rect, cornerRadius: 5), with: shade)
                if !key.isBlack { context.stroke(Path(roundedRect: rect, cornerRadius: 5), with: .color(.black.opacity(0.18)), lineWidth: 0.7) }
            }

            // Tips of the playing fingers, by finger number.
            var tips: [Int: CGPoint] = [:]
            for (note, finger) in zip(notes, fingers) {
                guard let key = layout.keys.first(where: { $0.note == note }) else { continue }
                let y = key.isBlack ? 0.5 : (finger == 1 ? 0.88 : finger == 5 ? 0.82 : 0.74)
                tips[finger] = CGPoint(x: (key.x + key.width / 2) * unit, y: y * keyHeight)
            }
            let playing = Set(tips.keys)
            let direction = hand == .right ? 1.0 : -1.0
            for finger in 1...5 where !playing.contains(finger) {
                let below = playing.filter { $0 < finger }.max(), above = playing.filter { $0 > finger }.min()
                if let below, let above, let a = tips[below], let b = tips[above] {
                    let share = Double(finger - below) / Double(above - below)
                    tips[finger] = CGPoint(x: a.x + (b.x - a.x) * share, y: keyHeight * 0.95)
                } else if let near = below ?? above, let point = tips[near] {
                    tips[finger] = CGPoint(x: point.x + direction * Double(finger - near) * unit * 0.8, y: keyHeight * 0.95)
                }
            }

            let xs = tips.values.map(\.x)
            let center = ((xs.min() ?? 0) + (xs.max() ?? 0)) / 2
            let top = Color(hex: 0xF9CFB2), bottom = Color(hex: 0xE9A982)
            let skin = Draw.shade(top, bottom, from: keyHeight * 0.4, to: size.height)
            let half = min(unit * 1.75, size.height * 0.34)
            let palmTop = size.height * 0.78
            func knuckle(_ finger: Int) -> CGPoint {
                finger == 1 ? CGPoint(x: center - direction * half * 0.78, y: size.height * 0.96)
                    : CGPoint(x: center + direction * (Double(finger) - 3.4) * half * 0.48, y: palmTop + (finger == 5 ? 12 : 6))
            }
            func fingerPath(_ finger: Int, _ tip: CGPoint) -> Path {
                let base = knuckle(finger)
                var path = Path()
                path.move(to: base)
                path.addQuadCurve(to: tip, control: CGPoint(x: base.x + (tip.x - base.x) * (finger == 1 ? 0.95 : 0.85), y: base.y + (tip.y - base.y) * 0.45))
                return path
            }
            var palm = Path()
            palm.move(to: CGPoint(x: center - half * 0.78, y: size.height + 4))
            palm.addCurve(to: CGPoint(x: center - half * 0.55, y: palmTop), control1: CGPoint(x: center - half * 1.15, y: size.height - 10), control2: CGPoint(x: center - half * 1.1, y: palmTop + 2))
            palm.addQuadCurve(to: CGPoint(x: center + half * 0.55, y: palmTop), control: CGPoint(x: center, y: palmTop - 12))
            palm.addCurve(to: CGPoint(x: center + half * 0.78, y: size.height + 4), control1: CGPoint(x: center + half * 1.1, y: palmTop + 2), control2: CGPoint(x: center + half * 1.15, y: size.height - 10))
            palm.closeSubpath()

            let width = min(unit * 0.56, half * 0.46)
            // One outline under everything, so the parts read as a single hand.
            let outline = GraphicsContext.Shading.color(Color(hex: 0xB9734F))
            context.stroke(palm, with: outline, lineWidth: 3)
            for finger in 1...5 {
                if let tip = tips[finger] { context.stroke(fingerPath(finger, tip), with: outline, style: StrokeStyle(lineWidth: width + 3, lineCap: .round)) }
            }
            context.fill(palm, with: skin)
            for finger in 1...5 {
                guard let tip = tips[finger] else { continue }
                context.stroke(fingerPath(finger, tip), with: skin, style: StrokeStyle(lineWidth: width, lineCap: .round))
                context.fill(Draw.circle(tip.x, tip.y, 11), with: .color(playing.contains(finger) ? Palette.pink.start : Color(hex: 0xC98B68)))
                context.draw(Text("\(finger)").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.white), at: tip)
            }
        }
        .accessibilityLabel("Hình bàn tay, các ngón \(fingers.map { "\($0)" }.joined(separator: ", "))")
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
                Picker("Vòng", selection: $progression) { ForEach(Progression.all) { Text($0.title).tag($0) } }.frame(width: 270)
                Picker("Giọng", selection: $key) { ForEach(0..<12, id: \.self) { Text(model.name($0)).tag($0) } }.frame(width: 140)
                Picker("Kiểu đệm", selection: $style) { ForEach(Accompaniment.allCases, id: \.self) { Text($0.title).tag($0) } }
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
                Text("\(Harmony.circleLabels[position]) trưởng").font(.largeTitle.bold())
                Text("\(Harmony.signature(position: position)), giọng thứ song song \(Harmony.relativeMinorLabels[position])")
                    .foregroundStyle(.secondary)
                Text("Hợp âm thuộc giọng này, click để nghe:")
                HStack {
                    ForEach(Harmony.diatonic(key: key), id: \.numeral) { item in
                        Button {
                            model.play(item.chord.notes(inversion: 0).map { RecordedNote(note: $0, velocity: 85, start: 0, duration: 1) }, id: "circle")
                        } label: {
                            VStack { Text(item.chord.symbol).font(.headline); Text(item.numeral).font(.caption) }.frame(minWidth: 40)
                        }
                    }
                }
                Text("Hai giọng đứng cạnh nhau chỉ khác một nốt, nên chuyển qua lại nghe rất tự nhiên.").foregroundStyle(.secondary)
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
            ArtworkView(artwork: .studio).frame(width: 170, height: 126).background(model.screen.palette.gradient, in: RoundedRectangle(cornerRadius: 26))
            Text(Chord.identify(model.userHeld) ?? (model.userHeld.isEmpty ? "Chơi bất kỳ" : "…"))
                .font(.system(size: 80, weight: .bold, design: .rounded))
                .foregroundStyle(model.screen.palette.gradient)
            Text(model.userHeld.isEmpty ? "App hiện tên hợp âm bạn đang bấm." : model.userHeld.sorted().map { model.name($0) }.joined(separator: "  "))
                .font(.title2).foregroundStyle(.secondary)
            HStack(spacing: 20) {
                Toggle("Chia đàn: trái bass, phải tiếng chính", isOn: $model.splitsKeyboard)
                Button("Nhả hết phím") { model.releaseMouse() }
            }
            HStack(spacing: 24) {
                Slider(value: $model.reverb, in: 0...1) { Text("Vang") }.frame(width: 260)
                Slider(value: $model.echo, in: 0...1) { Text("Dội") }.frame(width: 260)
            }
            .card()
            Text("Bật nhịp trống ở thanh công cụ để chơi cùng.").foregroundStyle(.secondary)
        }
    }
}

struct EarView: View {
    @Environment(AppModel.self) private var model
    @State private var mode = EarQuestion.Mode.note
    @State private var question = EarQuestion.random(.note)
    @State private var correct = 0
    @State private var wrong = 0
    @State private var message = "Nhấn Nghe để bắt đầu."

    var body: some View {
        VStack(spacing: 16) {
            Picker("Bài", selection: $mode) {
                Text("Đoán nốt").tag(EarQuestion.Mode.note)
                Text("Đoán quãng").tag(EarQuestion.Mode.interval)
                Text("Đoán hợp âm").tag(EarQuestion.Mode.chord)
            }
            .pickerStyle(.segmented).labelsHidden().frame(width: 380)
            HStack(spacing: 24) {
                Companion(size: 130)
                MainButton(title: "Nghe") { listen() }
            }
            Text(message).font(.title2)
            if mode == .note {
                Button("Nghe Đô giữa để so sánh") {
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
        .onChange(of: mode) { question = .random(mode); message = "Nhấn Nghe để bắt đầu." }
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
        message = mode == .note ? "Tìm phím vừa nghe." : "Bạn nghe thấy gì?"
    }

    private func grade(_ isRight: Bool) {
        if isRight {
            correct += 1
            model.count()
            question = .random(mode)
            message = "Đúng rồi. Nghe câu tiếp theo nhé."
        } else {
            wrong += 1
            message = "Chưa đúng, nghe lại thử xem."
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

    private static let cards = [
        Card(id: 0, title: "Tên nốt", text: "Có 7 nốt trắng: C D E F G A B, tức Đô Rê Mi Fa Sol La Si, rồi lặp lại. Nốt C luôn nằm ngay bên trái nhóm hai phím đen.",
             question: "Nốt nào nằm bên trái nhóm hai phím đen?", options: ["C", "F", "A"], answer: 0),
        Card(id: 1, title: "Cung và nửa cung", text: "Hai phím sát nhau, kể cả phím đen, cách nhau nửa cung. Hai nửa cung là một cung. E–F và B–C không có phím đen ở giữa nên chỉ cách nửa cung.",
             question: "Cặp nào cách nhau nửa cung?", options: ["C–D", "E–F", "G–A"], answer: 1),
        Card(id: 2, title: "Dấu thăng và giáng", text: "Dấu thăng ♯ nâng nốt lên nửa cung, dấu giáng ♭ hạ xuống nửa cung. C♯ và D♭ là cùng một phím.",
             question: "F♯ cùng phím với nốt nào?", options: ["E♭", "A♭", "G♭"], answer: 2),
        Card(id: 3, title: "Âm giai trưởng", text: "Công thức: cung, cung, nửa, cung, cung, cung, nửa. Bắt đầu từ C thì toàn phím trắng.",
             question: "Sol trưởng có nốt nào là phím đen?", options: ["F♯", "C♯", "B♭"], answer: 0),
        Card(id: 4, title: "Hợp âm ba nốt", text: "Hợp âm trưởng gồm nốt gốc, cách 4 nửa cung và cách 7 nửa cung. Hạ nốt giữa xuống nửa cung thì thành hợp âm thứ, nghe buồn hơn.",
             question: "Đô thứ gồm những nốt nào?", options: ["C E G", "C E♭ G", "C F G"], answer: 1),
        Card(id: 5, title: "Đảo hợp âm", text: "Đảo hợp âm là đổi nốt thấp nhất, các nốt vẫn như cũ. Nhờ đó tay di chuyển ít hơn khi chuyển hợp âm.",
             question: "Đảo 1 của C có nốt thấp nhất là gì?", options: ["C", "G", "E"], answer: 2),
        Card(id: 6, title: "Trường độ", text: "Trong nhịp 4/4: nốt tròn 4 phách, nốt trắng 2 phách, nốt đen 1 phách, nốt móc đơn nửa phách.",
             question: "Một ô nhịp 4/4 chứa bao nhiêu nốt móc đơn?", options: ["8", "4", "16"], answer: 0),
        Card(id: 7, title: "Bậc I, IV, V", text: "Ba hợp âm bậc 1, 4 và 5 đủ để đệm rất nhiều bài hát. Trong Đô trưởng đó là C, F và G.",
             question: "Trong Sol trưởng, bậc I, IV, V là gì?", options: ["G A B", "G C D", "G D E"], answer: 1),
    ]

    @Environment(AppModel.self) private var model
    @State private var answers: [Int: Int] = [:]

    var body: some View {
        ScrollView {
            HeroCard(palette: model.screen.palette, artwork: .reading) {
                Text("Nhạc lý dễ hiểu").font(.system(size: 34, weight: .bold, design: .rounded))
                Text("Tám ý ngắn, mỗi ý một câu đố.").font(.title3)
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
                                Text(chosen == card.answer ? "✓ Đúng" : "✕ Thử lại")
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
