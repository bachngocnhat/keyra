import Charts
import KeyraCore
import SwiftUI

/// One piece's page of the notebook: a chart of the latest tries, and what to work on.
struct JournalPage: View {
    let score: Score
    let log: PieceLog?
    /// Opens a bar for practice, by index from 0.
    var practise: ((Int) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(L("Sổ liên lạc"), systemImage: "book.closed.fill").font(.title2.bold())
            if let log, !log.attempts.isEmpty {
                AccuracyChart(attempts: log.attempts).frame(height: 150)
                let advice = log.advice
                if advice.isEmpty {
                    Text(L("Chơi thêm vài lượt Theo nhịp để sổ có nhận xét.")).foregroundStyle(.secondary)
                }
                ForEach(Array(advice.enumerated()), id: \.offset) { _, item in
                    Label(adviceText(item, score: score), systemImage: adviceIcon(item))
                        .fixedSize(horizontal: false, vertical: true)
                }
                let trouble = log.troubleBars
                if let practise, !trouble.isEmpty {
                    HStack {
                        Text(L("Tập riêng:")).foregroundStyle(.secondary)
                        ForEach(trouble.prefix(4), id: \.self) { bar in
                            Button(L("Ô nhịp \(score.barNumber(bar))")) { practise(bar) }
                        }
                    }
                }
                Text(L("\(log.attempts.count) lượt chơi, lần gần nhất \(log.attempts.last!.date.formatted(date: .abbreviated, time: .shortened))."))
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text(L("Chưa có lượt chơi nào. Mỗi lần chơi xong một bài, app ghi lại kết quả và những ô nhịp hay sai vào đây."))
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Share of right notes in each try; tries in time are filled, waiting tries hollow.
struct AccuracyChart: View {
    let attempts: [PieceLog.Attempt]
    var isCompact = false

    var body: some View {
        if isCompact || !attempts.contains(where: { $0.steadiness != nil || $0.dynamics != nil }) {
            accuracyOnly
        } else {
            ProgressLines(attempts: attempts)
        }
    }

    private var accuracyOnly: some View {
        let points = Array(attempts.suffix(isCompact ? 12 : 20).enumerated())
        return Chart(points, id: \.offset) { offset, attempt in
            LineMark(x: .value(L("Lượt"), offset + 1), y: .value(L("Đúng"), attempt.accuracy * 100))
                .foregroundStyle(Screen.course.palette.start)
                .interpolationMethod(.monotone)
            PointMark(x: .value(L("Lượt"), offset + 1), y: .value(L("Đúng"), attempt.accuracy * 100))
                .foregroundStyle(attempt.mode == ScorePractice.Mode.wait.rawValue ? Color.secondary : Screen.course.palette.end)
                .symbolSize(isCompact ? 16 : 40)
        }
        .chartYScale(domain: 0...100)
        .chartYAxis(isCompact ? .hidden : .automatic)
        .chartXAxis(isCompact ? .hidden : .automatic)
        .chartYAxisLabel(isCompact ? "" : L("% nốt đúng"))
    }
}

/// Right notes, steadiness on the beat and loud-and-soft over the latest tries, one line each.
private struct ProgressLines: View {
    let attempts: [PieceLog.Attempt]

    private struct Point: Identifiable {
        let id: String
        let attempt: Int
        let series: String
        let value: Double
    }

    private var points: [Point] {
        let recent = Array(attempts.suffix(20).enumerated())
        let notes = L("Nốt đúng"), beat = L("Đúng nhịp"), dynamics = L("Sắc thái")
        var points: [Point] = []
        for (offset, attempt) in recent {
            points.append(Point(id: "n\(offset)", attempt: offset + 1, series: notes, value: attempt.accuracy * 100))
            if let steadiness = attempt.steadiness {
                points.append(Point(id: "b\(offset)", attempt: offset + 1, series: beat, value: steadiness * 100))
            }
            if let value = attempt.dynamics {
                points.append(Point(id: "d\(offset)", attempt: offset + 1, series: dynamics, value: value * 100))
            }
        }
        return points
    }

    var body: some View {
        let palette = Screen.course.palette
        // Only the lines that have points get a colour and a place in the legend.
        let all = [(L("Nốt đúng"), palette.start), (L("Đúng nhịp"), Palette.orange.start), (L("Sắc thái"), Palette.blue.start)]
        let shown = all.filter { name, _ in points.contains { $0.series == name } }
        let count = points.map(\.attempt).max() ?? 1
        return Chart(points) { point in
            LineMark(x: .value(L("Lượt"), point.attempt), y: .value("%", point.value), series: .value(L("Chỉ số"), point.series))
                .foregroundStyle(by: .value(L("Chỉ số"), point.series))
                .interpolationMethod(.monotone)
            PointMark(x: .value(L("Lượt"), point.attempt), y: .value("%", point.value))
                .foregroundStyle(by: .value(L("Chỉ số"), point.series))
                .symbolSize(28)
        }
        .chartForegroundStyleScale(domain: shown.map(\.0), range: shown.map(\.1))
        .chartXScale(domain: 1...max(count, 2))
        .chartYScale(domain: 0...100)
        .chartYAxisLabel("%")
        .chartLegend(position: .top, alignment: .leading)
    }
}

/// Every piece of the course that has been played, with its chart and notes, like a school report book.
struct NotebookView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let open: (Score) -> Void

    var body: some View {
        let pieces = Course.lessons.flatMap(\.pieces).filter { model.data.journal[$0.id]?.attempts.isEmpty == false }
            + model.courseImports.filter { model.data.journal[$0.id]?.attempts.isEmpty == false }
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(L("Sổ liên lạc"), systemImage: "book.closed.fill").font(.title.bold())
                Spacer()
                Button(L("Xuất PDF…"), systemImage: "square.and.arrow.up") {
                    savePDF(named: L("Sổ liên lạc Keyra"),
                            pages: notebookPages(pieces: pieces, journal: model.data.journal, stars: model.data.stars))
                }
                .disabled(pieces.isEmpty)
                .help(L("Lưu sổ liên lạc thành file PDF để in hoặc gửi cho giáo viên."))
                Button(L("Xong")) { dismiss() }.keyboardShortcut(.defaultAction)
            }
            Text(L("Mỗi lần bạn chơi xong một bài, app ghi lại độ chính xác, ô nhịp hay sai, và bạn hay vội hay chậm."))
                .foregroundStyle(.secondary)
            if pieces.isEmpty {
                Spacer()
                Text(L("Chưa có lượt chơi nào.")).font(.title3).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(pieces) { piece in row(piece) }
                    }
                }
            }
        }
        .padding(24)
        .frame(width: 720, height: 560)
    }

    private func row(_ piece: Score) -> some View {
        let log = model.data.journal[piece.id] ?? PieceLog()
        let advice = log.advice.first
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(tr(piece.title)).font(.headline)
                if let last = log.attempts.last {
                    Text(L("\(log.attempts.count) lượt · lần cuối \(percent(last.accuracy)) nốt đúng")).font(.callout).foregroundStyle(.secondary)
                }
                if let advice {
                    Label(adviceText(advice, score: piece), systemImage: adviceIcon(advice)).font(.callout).lineLimit(2)
                }
            }
            Spacer()
            AccuracyChart(attempts: log.attempts, isCompact: true).frame(width: 150, height: 46)
            StarRow(count: model.data.stars[piece.id] ?? 0, size: 13)
            Button(L("Tập")) { dismiss(); open(piece) }
        }
        .card(padding: 12, radius: 16)
    }
}
