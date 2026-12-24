/// A beginner's piano course in small steps, in the spirit of the classic French methods:
/// one new idea per lesson, five-finger positions first, then reading, counting and both hands.
/// Every exercise is written for Keyra; the folk songs and Beethoven's tune are long out of copyright.
public struct CourseLesson: Identifiable, Sendable {
    public enum Visual: Sendable {
        /// A hand on the keys, with finger numbers.
        case hand(notes: [Int], fingers: [Int], hand: Chord.Hand)
        /// A few bars on the staff.
        case score(Score)
    }

    public let id: String
    public let number: Int
    public let title: String
    public let summary: String
    public let paragraphs: [String]
    public let tip: String
    public let visual: Visual
    public let pieces: [Score]
}

public enum Course {
    /// Built each time, so the text follows the chosen language.
    public static var lessons: [CourseLesson] { firstLessons + secondLessons + thirdLessons + fourthLessons + fifthLessons + sixthLessons }

    /// Lessons 1 to 10.
    static var firstLessons: [CourseLesson] {
        [
            CourseLesson(
                id: "course-1", number: 1, title: L("Ngồi đẹp, tay tròn"), summary: L("Tư thế, số ngón và Đô giữa"),
                paragraphs: [
                    L("Ngồi giữa đàn, ngang với Đô giữa. Ghế cao vừa đủ để cẳng tay nằm ngang với phím đàn. Lưng thẳng, vai thả lỏng."),
                    L("Bàn tay cong tròn như đang cầm một quả cam nhỏ. Chạm phím bằng đầu ngón, cổ tay không gập xuống."),
                    L("Mỗi ngón có một số: ngón cái là 1, ngón trỏ 2, ngón giữa 3, ngón áp út 4, ngón út 5. Hai tay đánh số giống nhau."),
                    L("Đô giữa là phím trắng ngay bên trái nhóm hai phím đen ở giữa đàn. Trên khuông khóa Sol, nó nằm trên một dòng kẻ phụ ngay dưới khuông."),
                ],
                tip: L("Đặt ngón 1 tay phải lên Đô giữa, các ngón còn lại nằm nhẹ trên Rê, Mi, Fa, Sol."),
                visual: .hand(notes: [60, 62, 64, 65, 67], fingers: [1, 2, 3, 4, 5], hand: .right),
                pieces: [scores["course-1a"]!, scores["course-1b"]!]),
            CourseLesson(
                id: "course-2", number: 2, title: L("Đô, Rê, Mi"), summary: L("Ba ngón đầu và nốt đi lên, đi xuống"),
                paragraphs: [
                    L("Ba ngón 1, 2, 3 của tay phải nằm trên Đô, Rê, Mi."),
                    L("Trên khuông nhạc, Rê nằm ngay dưới dòng kẻ thứ nhất, Mi nằm trên dòng kẻ thứ nhất. Nốt càng cao thì càng lên trên khuông."),
                    L("Nốt đi lên từng bậc thì các ngón cũng lần lượt đi theo: 1, 2, 3. Nốt đi xuống thì ngược lại: 3, 2, 1."),
                ],
                tip: L("Nhìn bản nhạc, không nhìn tay. Các ngón đã nằm sẵn đúng chỗ rồi."),
                visual: .score(scores["course-2-visual"]!),
                pieces: [scores["course-2a"]!, scores["course-2b"]!]),
            CourseLesson(
                id: "course-3", number: 3, title: L("Năm ngón ở thế Đô"), summary: L("Đô, Rê, Mi, Fa, Sol với cả năm ngón"),
                paragraphs: [
                    L("Thêm Fa cho ngón 4 và Sol cho ngón 5: năm ngón nằm trên năm phím trắng liền nhau. Cách đặt tay này gọi là thế Đô."),
                    L("Trên khuông khóa Sol, Fa nằm ở khe thứ nhất, Sol nằm trên dòng kẻ thứ hai."),
                    L("Giữ ngón út cong, chạm phím bằng đầu ngón chứ không nằm bẹp xuống."),
                ],
                tip: L("Bài “Au clair de la lune” là một bài dân ca Pháp mà trẻ em nào ở Pháp cũng biết."),
                visual: .hand(notes: [60, 62, 64, 65, 67], fingers: [1, 2, 3, 4, 5], hand: .right),
                pieces: [scores["course-3a"]!, scores["course-3b"]!]),
            CourseLesson(
                id: "course-4", number: 4, title: L("Đếm phách"), summary: L("Nốt tròn, nốt trắng, nốt đen và dấu lặng"),
                paragraphs: [
                    L("Nhạc có nhịp đều như tiếng tim đập. Mỗi nhịp đập gọi là một phách."),
                    L("Nốt đen dài 1 phách, nốt trắng 2 phách, nốt tròn 4 phách. Dấu lặng đen là 1 phách im lặng."),
                    L("Số 4 trên 4 ở đầu bài nghĩa là mỗi ô nhịp có 4 phách. Hãy đếm thành tiếng: một, hai, ba, bốn."),
                    L("Thử chế độ Theo nhịp: app gõ phách, bạn nhấn phím đúng lúc vạch chạy tới nốt."),
                ],
                tip: L("Giữ nốt trắng và nốt tròn đủ lâu, đếm thầm trong lúc giữ phím."),
                visual: .score(scores["course-4-visual"]!),
                pieces: [scores["course-4a"]!, scores["course-4b"]!]),
            CourseLesson(
                id: "course-5", number: 5, title: L("Tay trái và khóa Fa"), summary: L("Thế Đô của tay trái"),
                paragraphs: [
                    L("Tay trái đặt ngón 5 lên Đô thấp, thấp hơn Đô giữa một quãng tám, và ngón 1 lên Sol."),
                    L("Tay trái đọc khuông khóa Fa. Hai chấm của khóa Fa ôm lấy dòng kẻ thứ tư, đó là nốt Fa."),
                    L("Ở tay trái, nốt đi lên thì số ngón đi xuống: 5, 4, 3, 2, 1."),
                ],
                tip: L("Tay trái thường yếu hơn. Chơi chậm và đều, để từng ngón tự đứng vững."),
                visual: .hand(notes: [48, 50, 52, 53, 55], fingers: [5, 4, 3, 2, 1], hand: .left),
                pieces: [scores["course-5a"]!, scores["course-5b"]!]),
            CourseLesson(
                id: "course-6", number: 6, title: L("Hỏi và đáp"), summary: L("Hai tay thay phiên nhau"),
                paragraphs: [
                    L("Bây giờ hai tay thay phiên nhau: tay phải hỏi, tay trái đáp."),
                    L("Cả hai tay đều ở thế Đô: tay phải bắt đầu từ Đô giữa, tay trái từ Đô thấp."),
                    L("Khi một tay chơi, tay kia vẫn đặt sẵn trên phím để vào đúng lúc."),
                ],
                tip: L("Đọc cả hai khuông cùng lúc: khuông trên cho tay phải, khuông dưới cho tay trái."),
                visual: .score(scores["course-6-visual"]!),
                pieces: [scores["course-6a"]!, scores["course-6b"]!]),
            CourseLesson(
                id: "course-7", number: 7, title: L("Nhịp ba"), summary: L("Nhịp 3/4 và nốt trắng chấm"),
                paragraphs: [
                    L("Trong nhịp 3/4, mỗi ô nhịp có 3 phách: một, hai, ba. Phách một hơi nhấn hơn, nghe như điệu valse."),
                    L("Dấu chấm sau nốt làm nốt dài thêm một nửa. Nốt trắng chấm dài 3 phách, đủ cả một ô nhịp 3/4."),
                    L("Trong hai bài này, app đệm cho bạn như một người thầy ngồi bên cạnh."),
                ],
                tip: L("Đếm “MỘT hai ba, MỘT hai ba” và hơi nhấn ở phách một."),
                visual: .score(scores["course-7-visual"]!),
                pieces: [scores["course-7a"]!, scores["course-7b"]!]),
            CourseLesson(
                id: "course-8", number: 8, title: L("Hai tay cùng lúc"), summary: L("Tay trái giữ nốt dài, tay phải hát giai điệu"),
                paragraphs: [
                    L("Lần đầu tiên hai tay chơi cùng nhau: tay trái giữ nốt dài, tay phải chơi giai điệu."),
                    L("Tập từng tay trước (chọn Tay phải hoặc Tay trái), rồi mới ghép hai tay ở tốc độ chậm."),
                    L("Nhìn trước một chút: trong lúc tay trái giữ nốt, hãy đọc nốt tiếp theo của tay phải."),
                ],
                tip: L("Khúc hoan ca là giai điệu trong Bản giao hưởng số 9 của Beethoven."),
                visual: .score(scores["course-8-visual"]!),
                pieces: [scores["course-8a"]!, scores["course-8b"]!]),
            CourseLesson(
                id: "course-9", number: 9, title: L("Liền tiếng, nảy tiếng, to và nhỏ"), summary: L("Dấu luyến, staccato, f và p"),
                paragraphs: [
                    L("Dấu luyến là đường cong nối nhiều nốt: chơi liền tiếng, nhấc ngón trước đúng lúc ngón sau nhấn xuống."),
                    L("Dấu chấm nhỏ trên hoặc dưới nốt là staccato: chạm nhẹ rồi nhấc ngay, tiếng ngắn và nảy."),
                    L("Chữ f (forte) nghĩa là chơi to, p (piano) là chơi nhỏ. Bạn nhấn phím mạnh hay nhẹ sẽ quyết định tiếng to hay nhỏ."),
                ],
                tip: L("Staccato đến từ cổ tay nảy nhẹ, không phải từ cả cánh tay."),
                visual: .score(scores["course-9-visual"]!),
                pieces: [scores["course-9a"]!, scores["course-9b"]!]),
            CourseLesson(
                id: "course-10", number: 10, title: L("Móc đơn"), summary: L("Nửa phách và nốt đen chấm"),
                paragraphs: [
                    L("Nốt móc đơn dài nửa phách: hai móc đơn bằng một nốt đen. Hai móc đơn liền nhau thường được nối bằng một gạch ngang."),
                    L("Đếm: một và hai và ba và bốn và. Móc đơn rơi vào cả chữ số lẫn chữ “và”."),
                    L("Nốt đen chấm dài một phách rưỡi, thường đi cùng một móc đơn ngay sau nó."),
                ],
                tip: L("Bắt đầu thật chậm ở chế độ Theo nhịp, rồi tăng tốc độ dần khi đã đều tay."),
                visual: .score(scores["course-10-visual"]!),
                pieces: [scores["course-10a"]!, scores["course-10b"]!]),
        ]
    }

    /// Every piece, read once. Titles stay in Vietnamese here and are translated with `tr` when shown.
    public static let scores: [String: Score] = {
        var all: [String: Score] = [:]
        for score in try! makeScores() + makeSecondScores() + makeThirdScores() + makeFourthScores() + makeFifthScores() + makeSixthScores() { all[score.id] = score }
        return all
    }()

    public static func makeScores() throws -> [Score] {
        [
            // 1
            try Score(id: "course-1a", title: LKey("Chào Đô giữa"), bpm: 72,
                      upper: "c4q'1 c4q c4q c4q | c4h c4h | c4q c4q c4h | c4w"),
            try Score(id: "course-1b", title: LKey("Đô và Rê"), bpm: 72,
                      upper: "c4q'1 d4q'2 c4q d4q | c4h d4h | d4q'2 c4q'1 d4q c4q | c4w'1"),
            // 2
            try Score(id: "course-2-visual", title: "", upper: "c4q'1 d4q'2 e4q'3 rq"),
            try Score(id: "course-2a", title: LKey("Lên cầu thang"), bpm: 76,
                      upper: "c4q'1 d4q'2 e4h'3 | e4q'3 d4q'2 c4h'1 | c4q'1 d4q e4q d4q | c4w'1"),
            try Score(id: "course-2b", title: LKey("Ba chú chim"), bpm: 80,
                      upper: "e4q'3 d4q'2 c4h'1 | e4q'3 d4q'2 c4h'1 | c4q'1 c4q d4q'2 d4q | e4h'3 c4h'1"),
            // 3
            try Score(id: "course-3a", title: LKey("Năm bậc thang"), bpm: 80,
                      upper: "c4q'1 d4q'2 e4q'3 f4q'4 | g4h'5 g4h | g4q'5 f4q'4 e4q'3 d4q'2 | c4w'1"),
            try Score(id: "course-3b", title: "Au clair de la lune", detail: LKey("Dân ca Pháp"), bpm: 84,
                      upper: "c4q'1 c4q c4q d4q'2 | e4h'3 d4h'2 | c4q'1 e4q'3 d4q'2 d4q | c4w'1",
                      lyrics: "Au clair de la lu- ne mon a- mi Pier- rot"),
            // 4
            try Score(id: "course-4-visual", title: "", upper: "c4w | c4h c4h | c4q c4q c4q rq"),
            try Score(id: "course-4a", title: LKey("Đồng hồ tích tắc"), bpm: 80,
                      upper: "e4q'3 rq e4q rq | d4h'2 d4h | c4q'1 rq e4q'3 rq | c4w'1"),
            try Score(id: "course-4b", title: LKey("Đi bộ và chạy"), bpm: 84,
                      upper: "c4w'1 | d4h'2 e4h'3 | f4q'4 e4q'3 d4q'2 c4q'1 | g4h'5 rh | e4q'3 e4q d4q'2 d4q | c4w'1"),
            // 5
            try Score(id: "course-5a", title: LKey("Tay trái đi bộ"), bpm: 72,
                      lower: "c3q'5 d3q'4 e3q'3 f3q'2 | g3w'1 | g3q'1 f3q'2 e3q'3 d3q'4 | c3w'5"),
            try Score(id: "course-5b", title: LKey("Tiếng trống"), bpm: 80,
                      lower: "c3q'5 g3q'1 c3q'5 g3q'1 | c3h'5 g3h'1 | e3q'3 e3q d3q'4 d3q | c3w'5"),
            // 6
            try Score(id: "course-6-visual", title: "", upper: "c4h'1 rh", lower: "rh c3h'5"),
            try Score(id: "course-6a", title: LKey("Hỏi và đáp"), bpm: 80,
                      upper: "c4q'1 d4q'2 e4h'3 | rw | e4q'3 f4q'4 g4h'5 | rw",
                      lower: "rw | g3q'1 f3q'2 e3h'3 | rw | e3q'3 d3q'4 c3h'5"),
            try Score(id: "course-6b", title: "Frère Jacques", detail: LKey("Dân ca Pháp"), bpm: 88,
                      upper: "c4q'1 d4q'2 e4q'3 c4q'1 | rw | e4q'3 f4q'4 g4h'5 | rw",
                      lower: "rw | c3q'5 d3q'4 e3q'3 c3q'5 | rw | e3q'3 f3q'2 g3h'1",
                      lyrics: "Frè- re Jac- ques dor- mez vous"),
            // 7
            try Score(id: "course-7-visual", title: "", beats: 3, upper: "c4h.'1 | c4q c4q c4q"),
            try Score(id: "course-7a", title: LKey("Valse nhỏ"), beats: 3, bpm: 96,
                      upper: "c4q'1 e4q'3 g4q'5 | g4h.'5 | f4q'4 e4q'3 d4q'2 | e4h.'3 | c4q'1 e4q'3 g4q'5 | g4h.'5 | f4q'4 d4q'2 e4q'3 | c4h.'1",
                      teacher: "c3+g3h. | c3+g3h. | g2+g3h. | c3+g3h. | c3+g3h. | c3+e3h. | g2+f3h. | c3+g3h."),
            try Score(id: "course-7b", title: LKey("Đu quay"), beats: 3, bpm: 92,
                      lower: "c3h.'5 | g3h.'1 | c3q'5 e3q'3 g3q'1 | c3h.'5",
                      teacher: "e5h d5q | c5h. | e5q f5q g5q | c5h."),
            // 8
            try Score(id: "course-8-visual", title: "", upper: "e4q'3 d4q'2 c4h'1", lower: "c3w'5"),
            try Score(id: "course-8a", title: LKey("Cùng nhau"), bpm: 72,
                      upper: "e4q'3 d4q'2 c4h'1 | e4q'3 f4q'4 g4h'5 | g4q'5 f4q'4 e4q'3 d4q'2 | c4w'1",
                      lower: "c3w'5 | c3w | g3w'1 | c3w'5"),
            try Score(id: "course-8b", title: LKey("Khúc hoan ca"), detail: "Beethoven", bpm: 84,
                      upper: "e4q'3 e4q f4q'4 g4q'5 | g4q'5 f4q'4 e4q'3 d4q'2 | c4q'1 c4q d4q'2 e4q'3 | e4h'3 d4h'2 | e4q'3 e4q f4q'4 g4q'5 | g4q'5 f4q'4 e4q'3 d4q'2 | c4q'1 c4q d4q'2 e4q'3 | d4h'2 c4h'1",
                      lower: "c3w'5 | g3w'1 | c3w'5 | g3w'1 | c3w'5 | g3w'1 | c3w'5 | g3h'1 c3h'5"),
            // 9
            try Score(id: "course-9-visual", title: "", upper: "(c4q d4q e4q) g4q! | f c4h p c4h"),
            try Score(id: "course-9a", title: LKey("Tiếng vọng"), bpm: 84,
                      upper: "f (c4q'1 d4q'2 e4q'3 f4q'4 | g4w'5) | p (c4q'1 d4q'2 e4q'3 f4q'4 | g4w'5) | f (g4q'5 f4q'4 e4q'3 d4q'2 | c4w'1) | p (g4q'5 f4q'4 e4q'3 d4q'2 | c4w'1)"),
            try Score(id: "course-9b", title: LKey("Giọt mưa"), bpm: 88,
                      upper: "p c4q!'1 e4q!'3 g4q!'5 e4q!'3 | c4h'1 rh | d4q!'2 f4q!'4 g4q!'5 f4q!'4 | d4h'2 rh | mf e4q!'3 g4q!'5 e4q!'3 g4q!'5 | f4q!'4 d4q!'2 e4h'3 | p d4q!'2 f4q!'4 e4q!'3 d4q!'2 | c4w'1"),
            // 10
            try Score(id: "course-10-visual", title: "", upper: "c4e d4e e4e d4e c4h | c4q. d4e e4h"),
            try Score(id: "course-10a", title: LKey("Chạy nhảy"), bpm: 76,
                      upper: "c4e'1 d4e'2 e4e'3 f4e'4 g4h'5 | g4e'5 f4e'4 e4e'3 d4e'2 c4h'1 | e4e'3 e4e d4e'2 d4e c4q'1 e4q'3 | d4e'2 e4e'3 d4e'2 c4e'1 d4h'2 | c4e'1 d4e'2 e4e'3 f4e'4 g4h'5 | g4e'5 f4e'4 e4e'3 d4e'2 c4h'1"),
            try Score(id: "course-10b", title: "Jingle Bells", detail: "James Lord Pierpont", bpm: 100,
                      upper: "e4q'3 e4q e4h | e4q e4q e4h | e4q'3 g4q'5 c4q.'1 d4e'2 | e4w'3 | f4q'4 f4q f4q. f4e | f4q'4 e4q'3 e4q e4e e4e | e4q'3 d4q'2 d4q e4q'3 | d4h'2 g4h'5 | e4q'3 e4q e4h | e4q e4q e4h | e4q'3 g4q'5 c4q.'1 d4e'2 | e4w'3 | f4q'4 f4q f4q. f4e | f4q'4 e4q'3 e4q e4e e4e | g4q'5 g4q f4q'4 d4q'2 | c4w'1",
                      lower: "c3w'5 | c3w | c3w | c3w | f3w'2 | c3w'5 | g3w'1 | g3w'1 | c3w'5 | c3w | c3w | c3w | f3w'2 | c3w'5 | g3w'1 | c3w'5",
                      lyrics: "Jin- gle bells jin- gle bells jin- gle all the way Oh what fun it is to ride in a one horse o- pen sleigh Hey! Jin- gle bells jin- gle bells jin- gle all the way Oh what fun it is to ride in a one horse o- pen sleigh"),
        ]
    }

    /// Lesson `index` opens once every piece of the lesson before has at least one star.
    public static func isOpen(_ index: Int, lessons: [CourseLesson], stars: [String: Int]) -> Bool {
        index == 0 || lessons[index - 1].pieces.allSatisfy { (stars[$0.id] ?? 0) > 0 }
    }
}
