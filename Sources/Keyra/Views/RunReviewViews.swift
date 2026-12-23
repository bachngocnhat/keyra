import KeyraCore
import SwiftUI

func reviewAdviceText(_ advice: RunReview.Advice, score: Score) -> String {
    switch advice {
    case let .early(bar): L("Ô nhịp \(score.barNumber(bar)) bị nhanh hơn nhịp. Đếm thầm và chờ đúng phách.")
    case let .late(bar): L("Ô nhịp \(score.barNumber(bar)) bị chậm hơn nhịp. Nhìn trước nốt tiếp theo.")
    case let .missed(bar, count): L("Ô nhịp \(score.barNumber(bar)) bị sót \(count) nốt. Tập riêng ô này thật chậm.")
    case let .shortHolds(bar): L("Từ ô nhịp \(score.barNumber(bar)), nốt dài bị nhấc tay sớm. Giữ phím đủ số phách.")
    case .flat: L("Mọi nốt đều to như nhau. Bản nhạc có chỗ nhẹ, chỗ mạnh: hãy làm rõ sự khác nhau.")
    case let .contrast(soft, loud):
        soft == loud ? L("Chỗ nhẹ và chỗ mạnh chưa khác nhau rõ. Chơi p thật nhẹ, f thật đầy.")
            : L("Đoạn nhẹ (ô \(score.barNumber(soft))) chưa nhẹ hơn đoạn mạnh (ô \(score.barNumber(loud))). Chơi p thật nhẹ, f thật đầy.")
    case let .hairpin(from, to, isCrescendo):
        switch (from == to, isCrescendo) {
        case (true, true): L("Ô \(score.barNumber(from)) có dấu to dần nhưng tiếng chưa to dần lên.")
        case (true, false): L("Ô \(score.barNumber(from)) có dấu nhỏ dần nhưng tiếng chưa nhỏ dần đi.")
        case (false, true): L("Ô \(score.barNumber(from))–\(score.barNumber(to)) có dấu to dần nhưng tiếng chưa to dần lên.")
        case (false, false): L("Ô \(score.barNumber(from))–\(score.barNumber(to)) có dấu nhỏ dần nhưng tiếng chưa nhỏ dần đi.")
        }
    case .balance: L("Tay trái đang to hơn giai điệu. Đệm nhẹ hơn để tay phải hát.")
    case .goodDynamics: L("Sắc thái to nhỏ rất đúng bản nhạc!")
    case .steady: L("Đều và đúng nhịp. Thử tăng tốc độ nhé!")
    }
}

func reviewAdviceIcon(_ advice: RunReview.Advice) -> String {
    switch advice {
    case .early: "hare.fill"
    case .late: "tortoise.fill"
    case .missed: "exclamationmark.triangle.fill"
    case .shortHolds: "hand.raised.fill"
    case .flat, .contrast, .hairpin: "speaker.wave.2.fill"
    case .balance: "scalemass.fill"
    case .goodDynamics, .steady: "checkmark.seal.fill"
    }
}

/// A run in time laid over the score as bars on a timeline: the written notes as outlines, what was played
/// as coloured bars (green on time, blue early, orange late, brighter when struck harder), and below,
/// the loudness asked for against the loudness played.
struct RunReviewView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let score: Score
    let review: RunReview
    /// Snapshots draw without the scroll view, which they cannot render.
    var isStill = false

    private let beatWidth = 64.0
    private let laneHeight = 100.0

    private var pitches: ClosedRange<Int> {
        let all = review.notes.map(\.pitch) + review.extras.map(\.pitch)
        return ((all.min() ?? 60) - 1)...((all.max() ?? 72) + 1)
    }
    private var rowHeight: Double { min(14, max(7, 250 / Double(pitches.count))) }
    private var rollHeight: Double { Double(pitches.count) * rowHeight }
    private var width: Double { (review.to - review.from) * beatWidth + 80 }
    private func x(_ beat: Double) -> Double { 50 + (beat - review.from) * beatWidth }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("Xem lại lượt chơi")).font(.title.bold())
                    Text(tr(score.title)).font(.title3).foregroundStyle(.secondary)
                }
                Spacer()
                Button(L("Đóng")) { dismiss() }.keyboardShortcut(.cancelAction)
            }
            HStack(spacing: 14) {
                gauge(L("Nốt đúng"), Double(review.played.count) / Double(max(review.notes.count, 1)), Palette.violet)
                gauge(L("Đúng nhịp"), review.timing, Palette.sky)
                if let dynamics = review.dynamics(in: score) { gauge(L("Sắc thái"), dynamics, Palette.orange) }
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(review.advice.prefix(4).enumerated()), id: \.offset) { _, advice in
                        Label(reviewAdviceText(advice, score: score), systemImage: reviewAdviceIcon(advice))
                            .font(.callout.weight(.medium))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Group {
                if isStill {
                    roll.frame(width: 892, alignment: .leading).clipped()
                } else {
                    ScrollView(.horizontal) { roll }
                }
            }
            .background(Color(hex: 0x15131F), in: RoundedRectangle(cornerRadius: 16))
            .environment(\.layoutDirection, .leftToRight)
            legend
        }
        .padding(24)
        .frame(width: 940)
    }

    private var roll: some View {
        Canvas { context, _ in draw(in: &context) }
            .frame(width: width, height: rollHeight + laneHeight + 46)
    }

    private func gauge(_ title: String, _ value: Double, _ palette: Palette) -> some View {
        VStack(spacing: 6) {
            ZStack {
                ProgressRing(value: value, palette: palette, width: 8)
                Text(percent(value)).font(.system(size: 17, weight: .bold, design: .rounded)).monospacedDigit()
            }
            .frame(width: 72, height: 72)
            Text(title).font(.caption.bold()).foregroundStyle(.secondary)
        }
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: 6) {
        HStack(spacing: 18) {
            swatch(Color.white.opacity(0.35), L("Bản nhạc"), outline: true)
            swatch(Self.onTime, L("Đúng lúc"))
            swatch(Self.early, L("Sớm"))
            swatch(Self.late, L("Trễ"))
            swatch(Self.wrong, L("Sót hoặc thừa"))
        }
        Text(L("Màu càng đậm, phím bấm càng mạnh. Dải dưới cùng: chấm trắng là độ to bản nhạc cần, chấm màu là bạn chơi."))
            .foregroundStyle(.secondary)
        }
        .font(.caption)
    }

    private func swatch(_ color: Color, _ title: String, outline: Bool = false) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3)
                .fill(outline ? Color.clear : color)
                .overlay { if outline { RoundedRectangle(cornerRadius: 3).strokeBorder(color, lineWidth: 1.5) } }
                .frame(width: 18, height: 10)
            Text(title)
        }
    }

    static let onTime = Color(hex: 0x22C55E)
    static let early = Color(hex: 0x38BDF8)
    static let late = Color(hex: 0xF59E0B)
    static let wrong = Color(hex: 0xEF4444)

    // MARK: Drawing

    private func draw(in context: inout GraphicsContext) {
        let top = 24.0
        func y(_ pitch: Int) -> Double { top + Double(pitches.upperBound - pitch) * rowHeight }
        let ink = Color.white

        // Rows: black keys a little darker, C labelled.
        for pitch in pitches {
            let isBlack = [1, 3, 6, 8, 10].contains(pitch % 12)
            context.fill(Path(CGRect(x: 0, y: y(pitch), width: width, height: rowHeight)),
                         with: .color(isBlack ? Color.black.opacity(0.25) : Color.white.opacity(0.02)))
            if pitch % 12 == 0 {
                context.draw(Text(model.name(pitch)).font(.system(size: 10, weight: .bold)).foregroundStyle(ink.opacity(0.5)),
                             at: CGPoint(x: 8, y: y(pitch) + rowHeight / 2), anchor: .leading)
            }
        }
        // Bar lines with numbers.
        for (bar, beat) in score.barLines.enumerated() where beat >= review.from - 0.001 && beat <= review.to + 0.001 {
            context.fill(Path(CGRect(x: x(beat), y: top - 6, width: 1, height: rollHeight + laneHeight + 16)), with: .color(ink.opacity(0.18)))
            if bar < score.bars {
                context.draw(Text("\(score.barNumber(bar))").font(.system(size: 11, weight: .bold)).foregroundStyle(ink.opacity(0.5)),
                             at: CGPoint(x: x(beat) + 4, y: 10), anchor: .leading)
            }
        }
        // The score as outlines; misses in red.
        for note in review.notes {
            let rect = CGRect(x: x(note.start) + 1, y: y(note.pitch) + 1, width: max(note.length * beatWidth - 3, 6), height: rowHeight - 2)
            let shape = Path(roundedRect: rect, cornerRadius: 3)
            context.fill(shape, with: .color(ink.opacity(0.06)))
            context.stroke(shape, with: .color(note.isPlayed ? ink.opacity(0.35) : Self.wrong),
                           style: StrokeStyle(lineWidth: 1.3, dash: note.isPlayed ? [] : [4, 3]))
        }
        // What was played, coloured by timing, brighter when harder.
        for note in review.played {
            guard let start = note.playedStart, let offset = note.offset else { continue }
            let color = abs(offset) <= ScorePractice.perfectWindow ? Self.onTime : offset < 0 ? Self.early : Self.late
            let strength = Double(note.playedVelocity ?? 64) / 127
            let rect = CGRect(x: x(start) + 1, y: y(note.pitch) + 3, width: max((note.playedLength ?? note.length) * beatWidth - 3, 4), height: rowHeight - 6)
            context.fill(Path(roundedRect: rect, cornerRadius: 2.5), with: .color(color.opacity(0.35 + strength * 0.65)))
            if abs(offset) > ScorePractice.perfectWindow {
                var link = Path()
                link.move(to: CGPoint(x: x(note.start), y: y(note.pitch) + rowHeight / 2))
                link.addLine(to: CGPoint(x: x(start), y: y(note.pitch) + rowHeight / 2))
                context.stroke(link, with: .color(color), lineWidth: 1.5)
            }
        }
        for extra in review.extras {
            let rect = CGRect(x: x(extra.start), y: y(extra.pitch) + 3, width: max(extra.length * beatWidth - 3, 4), height: rowHeight - 6)
            context.fill(Path(roundedRect: rect, cornerRadius: 2.5), with: .color(Self.wrong.opacity(0.85)))
        }

        // Loudness lane: what the score asks for (white) and what was played (colour by hand).
        let laneTop = top + rollHeight + 18
        func velocityY(_ velocity: Int) -> Double { laneTop + laneHeight - Double(min(max(velocity, 0), 127)) / 127 * laneHeight }
        context.fill(Path(roundedRect: CGRect(x: 0, y: laneTop, width: width, height: laneHeight), cornerRadius: 6), with: .color(ink.opacity(0.04)))
        for (mark, velocity) in [("p", 52), ("f", 96)] {
            context.fill(Path(CGRect(x: 30, y: velocityY(velocity), width: width - 30, height: 0.6)), with: .color(ink.opacity(0.12)))
            context.draw(Text(mark).font(.system(size: 11, weight: .bold, design: .serif).italic()).foregroundStyle(ink.opacity(0.5)),
                         at: CGPoint(x: 8, y: velocityY(velocity)), anchor: .leading)
        }
        for note in review.notes {
            context.fill(Draw.circle(x(note.start), velocityY(note.expectedVelocity), 2.5), with: .color(ink.opacity(0.55)))
            if let velocity = note.playedVelocity, let start = note.playedStart {
                let color = note.staff == .upper ? Color(hex: 0x60A5FA) : Color(hex: 0xFB923C)
                context.fill(Draw.circle(x(start), velocityY(velocity), 3.5), with: .color(color))
            }
        }
    }
}
