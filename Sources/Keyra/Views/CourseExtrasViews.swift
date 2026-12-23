import AppKit
import KeyraCore
import SwiftUI

// MARK: PDF

/// Asks where to save, then writes each page as one A4 page of a PDF. Drawn in light colours, like paper.
@MainActor
func savePDF(named name: String, pages: [AnyView]) {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.pdf]
    panel.nameFieldStringValue = name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: ".") + ".pdf"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    writePDF(pages, to: url)
}

/// A4 in points.
let pdfPage = CGSize(width: 595, height: 842)

@MainActor
func writePDF(_ pages: [AnyView], to url: URL) {
    var box = CGRect(origin: .zero, size: pdfPage)
    guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
    for page in pages {
        let renderer = ImageRenderer(content: page
            .frame(width: pdfPage.width, height: pdfPage.height)
            .background(Color.white)
            .environment(\.colorScheme, .light))
        renderer.render { _, draw in
            context.beginPDFPage(nil)
            draw(context)
            context.endPDFPage()
        }
    }
    context.closePDF()
}

/// A date written out in the app's language, such as “23 tháng 12, 2026”.
func longDate(_ date: Date) -> String {
    date.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: Localization.language.rawValue)))
}

// MARK: Certificate

/// The page earned at the end of the course, with the learner's name, to keep or print.
struct CertificateView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    /// Only in this window until saved; kept so the next certificate is already signed.
    @AppStorage("certificateName") private var name = ""

    var body: some View {
        let lessons = Course.lessons
        let finished = CourseReview.isFinished(lessons: lessons, stars: model.data.stars)
        VStack(spacing: 16) {
            HStack {
                Label(L("Chứng nhận"), systemImage: "rosette").font(.title.bold())
                Spacer()
                Button(L("Xong")) { dismiss() }.keyboardShortcut(.defaultAction)
            }
            if finished || Snapshots.folder != nil {
                TextField(L("Tên của bạn"), text: $name).textFieldStyle(.roundedBorder).frame(maxWidth: 320)
                CertificatePage(name: name, stars: earned(lessons), total: lessons.flatMap(\.pieces).count * 3,
                                lessons: lessons.count, date: .now)
                    .frame(width: pdfPage.width * 0.78, height: pdfPage.height * 0.78)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
                Button(L("Lưu PDF…"), systemImage: "square.and.arrow.down") {
                    let page = CertificatePage(name: name, stars: earned(lessons), total: lessons.flatMap(\.pieces).count * 3,
                                               lessons: lessons.count, date: .now, scale: 1)
                    savePDF(named: L("Chứng nhận Keyra"), pages: [AnyView(page)])
                }
                .buttonStyle(PillButtonStyle(palette: Screen.course.palette))
            } else {
                let done = lessons.filter { $0.pieces.allSatisfy { (model.data.stars[$0.id] ?? 0) > 0 } }.count
                Spacer()
                Image(systemName: "rosette").font(.system(size: 64)).foregroundStyle(Draw.sun)
                Text(L("Hoàn thành \(done)/\(lessons.count) bài")).font(.title2.bold())
                Text(L("Khi mọi bài tập của cả \(lessons.count) bài đều có ít nhất một sao, chứng nhận của bạn sẽ ở đây."))
                    .foregroundStyle(.secondary).multilineTextAlignment(.center)
                ProgressView(value: Double(done), total: Double(max(lessons.count, 1))).frame(maxWidth: 360)
                Spacer()
            }
        }
        .padding(24)
        .frame(width: 560, height: 820)
    }

    private func earned(_ lessons: [CourseLesson]) -> Int {
        lessons.flatMap(\.pieces).reduce(0) { $0 + (model.data.stars[$1.id] ?? 0) }
    }
}

/// The certificate itself, drawn at A4 size times `scale`.
struct CertificatePage: View {
    let name: String
    let stars: Int
    let total: Int
    let lessons: Int
    let date: Date
    var scale = 0.78

    var body: some View {
        let palette = Screen.course.palette
        ZStack {
            Color.white
            RoundedRectangle(cornerRadius: 18 * scale).strokeBorder(palette.gradient, lineWidth: 10 * scale).padding(22 * scale)
            RoundedRectangle(cornerRadius: 12 * scale).strokeBorder(Color(hex: 0xF7B500), lineWidth: 2 * scale).padding(40 * scale)
            VStack(spacing: 22 * scale) {
                MascotView(mood: .proud, isAnimated: false).frame(width: 120 * scale, height: 120 * scale)
                Text(L("Chứng nhận hoàn thành")).font(.system(size: 40 * scale, weight: .heavy, design: .serif))
                    .foregroundStyle(palette.gradient)
                    .lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, 50 * scale)
                Text(L("Khóa học piano Keyra")).font(.system(size: 22 * scale, weight: .semibold, design: .rounded))
                    .foregroundStyle(.black.opacity(0.7))
                Text(L("trao cho")).font(.system(size: 17 * scale, design: .serif).italic()).foregroundStyle(.black.opacity(0.6))
                Text(name.isEmpty ? "—" : name).font(.system(size: 38 * scale, weight: .bold, design: .serif)).foregroundStyle(.black)
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .padding(.horizontal, 60 * scale)
                Rectangle().fill(Color.black.opacity(0.25)).frame(width: 300 * scale, height: 1)
                Text(L("đã học xong cả \(lessons) bài: đọc nốt, đếm phách, hai tay, hóa biểu, thang âm, hợp âm, pedal và những bản nhạc đầu tiên của Bach, Clementi, Burgmüller, Schumann, Mozart."))
                    .font(.system(size: 16 * scale, design: .serif)).foregroundStyle(.black.opacity(0.75))
                    .multilineTextAlignment(.center).padding(.horizontal, 80 * scale).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8 * scale) {
                    Image(systemName: "star.fill").foregroundStyle(Color(hex: 0xF7B500))
                    Text(L("\(stars)/\(total) sao")).foregroundStyle(.black.opacity(0.8))
                }
                .font(.system(size: 20 * scale, weight: .bold, design: .rounded))
                Text(longDate(date)).font(.system(size: 15 * scale, design: .serif))
                    .foregroundStyle(.black.opacity(0.6))
            }
            .padding(60 * scale)
        }
        .frame(width: pdfPage.width * scale, height: pdfPage.height * scale)
        .environment(\.colorScheme, .light)
    }
}

// MARK: Notebook on paper

/// The practice notebook as pages to print or send to a teacher.
@MainActor
func notebookPages(pieces: [Score], journal: [String: PieceLog], stars: [String: Int]) -> [AnyView] {
    let perPage = 6
    let chunks = stride(from: 0, to: max(pieces.count, 1), by: perPage).map { Array(pieces[$0..<min($0 + perPage, pieces.count)]) }
    return chunks.enumerated().map { index, chunk in
        AnyView(NotebookPrintPage(pieces: chunk, journal: journal, stars: stars, page: index + 1, pages: chunks.count))
    }
}

private struct NotebookPrintPage: View {
    let pieces: [Score]
    let journal: [String: PieceLog]
    let stars: [String: Int]
    let page: Int
    let pages: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(L("Sổ liên lạc")).font(.system(size: 26, weight: .bold, design: .rounded))
                Spacer()
                Text(longDate(.now)).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Text(L("Keyra · Khóa học piano")).font(.system(size: 12)).foregroundStyle(.secondary)
            Divider()
            ForEach(pieces) { piece in block(piece) }
            Spacer(minLength: 0)
            Text(L("Trang \(page)/\(pages)")).font(.system(size: 10)).foregroundStyle(.secondary).frame(maxWidth: .infinity)
        }
        .padding(40)
        .foregroundStyle(.black)
    }

    private func block(_ piece: Score) -> some View {
        let log = journal[piece.id] ?? PieceLog()
        let best = log.attempts.map(\.accuracy).max() ?? 0
        let trouble = log.troubleBars.prefix(4).map { "\(piece.barNumber($0))" }.joined(separator: ", ")
        return HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(tr(piece.title)).font(.system(size: 14, weight: .bold))
                    StarRow(count: stars[piece.id] ?? 0, size: 9)
                }
                Text(L("\(log.attempts.count) lượt · tốt nhất \(percent(best)) · lần cuối \(log.attempts.last?.date.formatted(date: .abbreviated, time: .omitted) ?? "—")"))
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                if !trouble.isEmpty {
                    Text(L("Ô nhịp hay sai: \(trouble)")).font(.system(size: 11, weight: .medium))
                }
                ForEach(Array(log.advice.prefix(2).enumerated()), id: \.offset) { _, advice in
                    Label(adviceText(advice, score: piece), systemImage: adviceIcon(advice)).font(.system(size: 11))
                }
            }
            Spacer(minLength: 0)
            AccuracyChart(attempts: log.attempts, isCompact: true).frame(width: 150, height: 54)
        }
        .padding(10)
        .background(Color.black.opacity(0.035), in: RoundedRectangle(cornerRadius: 10))
    }
}
