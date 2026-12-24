/// Lessons 81 to 90 of the course: playing from chord symbols. The chords of a key (I, IV, V, the minor chords
/// and the dominant seventh), inversions and slash chords, then left-hand patterns (bass and chord, broken chords,
/// Alberti, a ballad pattern) and choosing chords for a melody yourself.
/// Most pieces are `comping`: the written left hand is a suggestion, and any key of the chord in force counts.
/// Written for Keyra; borrowed tunes are folk songs or long out of copyright, arranged here in simple form.
extension Course {
    static var sixthLessons: [CourseLesson] {
        [
            CourseLesson(
                id: "course-81", number: 81, title: L("Hợp âm Đô, Fa, Sol"), summary: L("Ba hợp âm chính và ký hiệu hợp âm"),
                paragraphs: [
                    L("Từ bài này, phía trên bản nhạc có thêm những chữ cái như C, F, G. Đó là ký hiệu hợp âm: chúng cho tay trái biết nên chơi hợp âm nào."),
                    L("C là hợp âm Đô trưởng: Đô, Mi, Sol. F là Fa trưởng: Fa, La, Đô. G là Sol trưởng: Sol, Si, Rê. Ở giọng Đô trưởng, ba hợp âm này dựng trên bậc I, IV và V, và đệm được rất nhiều bài hát."),
                    L("Một ký hiệu có hiệu lực cho đến khi gặp ký hiệu mới. Nốt viết cho tay trái chỉ là gợi ý: Keyra nhận mọi phím thuộc hợp âm đang có, miễn là bạn giữ đúng nhịp. Bật “Tay trái chỉ nhìn hợp âm” để tập đọc ký hiệu mà không nhìn nốt."),
                    L("“Ba người bạn” giữ mỗi hợp âm trọn một ô. “Good King Wenceslas” là bài hát mừng Giáng sinh, giai điệu lấy từ tập ca khúc Piae Cantiones in năm 1582; hợp âm Sol chen vào giữa ô 2 và ô 6."),
                ],
                tip: L("Trước khi chơi, đọc to các ký hiệu của cả bài, rồi đặt sẵn tay trái lên hợp âm đầu tiên."),
                visual: .score(scores["course-81-visual"]!),
                pieces: [scores["course-81a"]!, scores["course-81b"]!]),
            CourseLesson(
                id: "course-82", number: 82, title: L("Hợp âm thứ: Am, Dm, Em"), summary: L("Ba hợp âm buồn hơn, cùng nằm trong Đô trưởng"),
                paragraphs: [
                    L("Chữ “m” nhỏ sau tên hợp âm nghĩa là hợp âm thứ. Am là La thứ: La, Đô, Mi. Dm là Rê thứ: Rê, Fa, La. Em là Mi thứ: Mi, Sol, Si."),
                    L("Hợp âm thứ có quãng ba nhỏ ở dưới, nên nghe dịu và buồn hơn hợp âm trưởng. Cả ba đều chỉ dùng phím trắng, nên vẫn hợp với giọng Đô trưởng."),
                    L("“Phố cũ” đi qua đủ sáu hợp âm: C, Am, Dm, G, Em, rồi về C. Tay trái giữ cùng một hình 5–3–1, chỉ trượt sang phím khác."),
                    L("“We Wish You a Merry Christmas” là bài hát mừng của Anh, nhịp 3/4. Ở ô 3, 5 và 6, Dm, Em và Am nối nhau, để giai điệu đi xuống như một chuỗi bậc thang."),
                ],
                tip: L("Chơi C rồi Am thật chậm: hai hợp âm chung hai nốt Đô và Mi, chỉ khác một nốt."),
                visual: .score(scores["course-82-visual"]!),
                pieces: [scores["course-82a"]!, scores["course-82b"]!]),
            CourseLesson(
                id: "course-83", number: 83, title: L("Hợp âm bảy: G7"), summary: L("Bốn nốt muốn trở về nhà"),
                paragraphs: [
                    L("G7 là hợp âm Sol trưởng thêm nốt Fa: Sol, Si, Rê, Fa. Nốt Fa làm hợp âm căng lên, như một câu hỏi đang chờ trả lời."),
                    L("Câu trả lời là hợp âm C. Si đi lên Đô, Fa đi xuống Mi: G7 về C là cách kết câu quen thuộc nhất trong âm nhạc."),
                    L("Bốn nốt là nhiều với tay trái, nên ta bỏ Rê và đặt Si xuống dưới: Si, Fa, Sol. Từ hợp âm Đô (Đô–Mi–Sol), ngón 5 lùi xuống Si, ngón giữa nhích lên Fa, ngón 1 giữ nguyên Sol."),
                    L("“Đường về nhà” chỉ có C và G7. “Aura Lee” là bài hát Mỹ năm 1861 của George R. Poulton; ở ô 2 có thêm hợp âm Dm, rồi G7 đưa giai điệu về nhà."),
                ],
                tip: L("Khi đổi C sang G7, ngón 1 không nhấc lên: nó giữ Sol cho cả hai hợp âm."),
                visual: .score(scores["course-83-visual"]!),
                pieces: [scores["course-83a"]!, scores["course-83b"]!]),
            CourseLesson(
                id: "course-84", number: 84, title: L("Đảo hợp âm"), summary: L("Giữ tay gần nhau khi đổi hợp âm"),
                paragraphs: [
                    L("Một hợp âm không nhất thiết có nốt gốc ở dưới cùng. Fa–La–Đô có thể chơi thành Đô–Fa–La: vẫn là F, chỉ đổi thứ tự. Đó là thế đảo."),
                    L("Thế đảo giúp tay trái đi ít nhất. Từ C (Đô–Mi–Sol) sang F (Đô–Fa–La), ngón 5 giữ Đô, hai ngón kia nhích lên. Từ C sang G (Si–Rê–Sol), ngón 1 giữ Sol. Mỗi nốt đi đến nốt gần nhất: người ta gọi là dẫn giọng."),
                    L("Trong “Bước chân nhẹ”, hãy tìm nốt chung giữa hai hợp âm liền nhau. Giữ nguyên ngón đó, chỉ di chuyển những ngón còn lại."),
                    L("“Cánh đồng lúa” ở Sol trưởng, nhịp 3/4: G, C, D7 và Em đều nằm gọn quanh nốt Sol thấp. D7 là hợp âm bảy của Sol trưởng, giống G7 của Đô trưởng."),
                ],
                tip: L("Trước khi đổi hợp âm, tự hỏi: nốt nào giữ nguyên? Ngón đó không nhấc lên."),
                visual: .score(scores["course-84-visual"]!),
                pieces: [scores["course-84a"]!, scores["course-84b"]!]),
            CourseLesson(
                id: "course-85", number: 85, title: L("Hợp âm có bass riêng"), summary: L("C/E, G/B và đường bass đi bộ"),
                paragraphs: [
                    L("Ký hiệu C/E đọc là “Đô trưởng, bass Mi”: tay trái vẫn chơi hợp âm Đô, nhưng nốt thấp nhất là Mi. Chữ sau dấu gạch chéo là nốt bass."),
                    L("Nhờ vậy, nốt bass có thể đi từng bậc như bước chân: Đô, Si, La, Sol… trong khi hợp âm thay đổi phía trên. Đường bass liền mạch làm bài nghe trôi chảy hơn."),
                    L("“Chiều xuống” có đường bass đi xuống từ Đô đến Rê, mỗi nửa ô một bậc. Nghe kỹ nốt thấp nhất của tay trái."),
                    L("“Lên dốc” ở Fa trưởng, nhịp 3/4, làm ngược lại: bass đi lên từng bậc từ Fa đến Mi, qua C/G, F/A và C/E. Bb đọc là Si giáng trưởng."),
                ],
                tip: L("Tập riêng đường bass bằng ngón 5 trước, rồi mới thêm hai nốt phía trên."),
                visual: .score(scores["course-85-visual"]!),
                pieces: [scores["course-85a"]!, scores["course-85b"]!]),
            CourseLesson(
                id: "course-86", number: 86, title: L("Bass và hợp âm"), summary: L("Ùm-pa và ùm-pa-pa"),
                paragraphs: [
                    L("Thay vì giữ cả hợp âm, tay trái có thể tách làm hai: nốt gốc ở phách mạnh, rồi phần còn lại của hợp âm ở phách nhẹ. Nghe như “ùm-pa”."),
                    L("Nhịp 2/4 là ùm-pa. Nhịp 3/4 là ùm-pa-pa, kiểu đệm của điệu valse. Nốt bass sâu và rõ, hợp âm nhẹ và ngắn hơn."),
                    L("“Đoàn xiếc vui” ở nhịp 2/4, với C, F và G7. Với G7, tay trái chơi Sol ở dưới rồi Fa–Sol ở trên."),
                    L("“Oh My Darling, Clementine” là dân ca Mỹ thế kỷ 19, nhịp 3/4, chỉ cần C và G7. Mỗi câu bắt đầu bằng hai nốt lấy đà: một móc đơn chấm và một móc kép."),
                ],
                tip: L("Chơi “pa” nhẹ như hơi thở; chỉ “ùm” mới cần sâu."),
                visual: .score(scores["course-86-visual"]!),
                pieces: [scores["course-86a"]!, scores["course-86b"]!]),
            CourseLesson(
                id: "course-87", number: 87, title: L("Đệm hợp âm rải"), summary: L("Các nốt của hợp âm vang lần lượt"),
                paragraphs: [
                    L("Hợp âm rải là khi các nốt của hợp âm vang lần lượt, không cùng lúc. Tay trái chạy lên xuống như dòng nước, mà hòa âm vẫn giữ nguyên."),
                    L("Kiểu gọn nhất là 1–3–5–3: nốt gốc, nốt ba, nốt năm, rồi quay về nốt ba. Kiểu rộng hơn là 1–5–8–5: nốt gốc, nốt năm, quãng tám, nốt năm. Bàn tay mở rộng nhưng cổ tay phải mềm."),
                    L("“Gió đồng” dùng kiểu 1–3–5–3 với móc đơn đều. Ở ô 7, hợp âm đổi giữa ô: Dm rồi G7."),
                    L("“Mây trắng” ở Sol trưởng, dùng kiểu 1–5–8–5, nghe như tiếng đàn ghi-ta đệm hát."),
                ],
                tip: L("Ngón cái chơi nốt cao nhất thật nhẹ; nốt ấy rất dễ bị to quá."),
                visual: .score(scores["course-87-visual"]!),
                pieces: [scores["course-87a"]!, scores["course-87b"]!]),
            CourseLesson(
                id: "course-88", number: 88, title: L("Alberti khi đệm hát"), summary: L("Tự dựng bass Alberti từ ký hiệu"),
                paragraphs: [
                    L("Bạn đã gặp bass Alberti ở bài 24 và bài 65. Giờ bạn tự dựng nó từ ký hiệu hợp âm: lấy ba nốt của hợp âm ở thế gần, rồi chơi thấp, cao, giữa, cao."),
                    L("Với C: Đô, Sol, Mi, Sol. Với F ở thế đảo: Đô, La, Fa, La. Với G7: Si, Sol, Fa, Sol. Tay gần như không phải rời chỗ."),
                    L("“Bên cửa sổ” ở Đô trưởng đi qua C, F, G7, Am và Dm. Ở Am, ngón 5 vẫn giữ Đô."),
                    L("“Buổi hòa nhạc nhỏ” ở Sol trưởng, theo lối các sonatina cổ điển, với G, C và D7."),
                ],
                tip: L("Nốt thấp rõ hơn một chút; ba nốt còn lại chỉ thì thầm dưới giai điệu."),
                visual: .score(scores["course-88-visual"]!),
                pieces: [scores["course-88a"]!, scores["course-88b"]!]),
            CourseLesson(
                id: "course-89", number: 89, title: L("Kiểu đệm ballad"), summary: L("Gốc, năm, quãng tám, với pedal"),
                paragraphs: [
                    L("Bài hát chậm cần tiếng đệm rộng và êm. Kiểu ballad đơn giản: nốt gốc dài một phách rưỡi, nốt năm nửa phách, rồi nốt gốc cao hơn một quãng tám ngân hai phách."),
                    L("Đếm “một – hai – và, ba – bốn”. Nhấn pedal ở đầu mỗi ô và đổi pedal khi đổi hợp âm, để ba nốt vang chung."),
                    L("Hình này không có nốt ba của hợp âm: chính giai điệu sẽ cho biết hợp âm trưởng hay thứ. “Đêm trăng” đi qua C, Am, F, G và Em."),
                    L("“Ngọn đèn khuya” ở Fa trưởng, với Dm, Bb và C7. C7 là hợp âm bảy của Fa trưởng; tay trái chơi Đô, Sol, rồi Si giáng."),
                ],
                tip: L("Đổi pedal ngay sau khi chơi nốt bass mới, như ở bài 70."),
                visual: .score(scores["course-89-visual"]!),
                pieces: [scores["course-89a"]!, scores["course-89b"]!]),
            CourseLesson(
                id: "course-90", number: 90, title: L("Tự đặt hợp âm cho giai điệu"), summary: L("Chọn I, IV hay V cho mỗi ô"),
                paragraphs: [
                    L("Khi chỉ có giai điệu, bạn có thể tự tìm hợp âm. Nhìn các nốt ở phách mạnh của mỗi ô, rồi tìm hợp âm chứa chúng: C (Đô–Mi–Sol), F (Fa–La–Đô) hay G7 (Sol–Si–Rê–Fa)."),
                    L("Vài quy tắc nhỏ: bài thường bắt đầu và kết thúc bằng C; ô áp chót hay dùng G hoặc G7; nốt Fa và La thường gọi F, nốt Si và Rê thường gọi G."),
                    L("Trong “Thử tài đệm đàn”, ô 1 có Mi và Sol nên là C; ô 2 có Fa và La nên là F; ô 3 có Rê và Si nên là G. Hãy tự đoán từng ô trước khi nhìn ký hiệu."),
                    L("“Deck the Halls” là bài hát mừng xứ Wales. Ở ô 2, hợp âm đổi từ F sang C giữa ô; câu thứ ba thoáng sang Sol trưởng nhờ D7. Tay trái chơi bass và hợp âm như bài 86; bạn cũng có thể thử khối, rải hay Alberti."),
                ],
                tip: L("Hát giai điệu và chỉ chơi một nốt bass cho mỗi ô: tai sẽ mách bạn nốt nào hợp."),
                visual: .score(scores["course-90-visual"]!),
                pieces: [scores["course-90a"]!, scores["course-90b"]!]),
        ]
    }

    public static func makeSixthScores() throws -> [Score] {
        /// The same notes without fingers, for a bar that repeats an earlier one.
        func plain(_ text: String) -> String {
            text.split(separator: " ").map { $0.split(separator: "'").first.map(String.init) ?? String($0) }.joined(separator: " ")
        }
        // Close-position triads for the left hand, root at the bottom unless said otherwise.
        let block = (
            c: "c3+e3+g3", f: "f2+a2+c3", g: "g2+b2+d3", am: "a2+c3+e3", dm: "d3+f3+a3", em: "e3+g3+b3",
            fOverC: "c3+f3+a3", gOverB: "b2+d3+g3", g7: "b2+f3+g3", amOverC: "c3+e3+a3"
        )
        // Lesson 87a: 1-3-5-3.
        let broken = (
            c: "c3e'5 e3e'3 g3e'1 e3e'3 c3e e3e g3e e3e",
            am: "a2e'5 c3e'3 e3e'1 c3e'3 a2e c3e e3e c3e",
            f: "f2e'5 a2e'3 c3e'1 a2e'3 f2e a2e c3e a2e",
            g: "g2e'5 b2e'3 d3e'1 b2e'3 g2e b2e d3e b2e"
        )
        // Lesson 87b: 1-5-8-5.
        let open = (
            g: "g2e'5 d3e'2 g3e'1 d3e'2 g2e d3e g3e d3e",
            em: "e2e'5 b2e'2 e3e'1 b2e'2 e2e b2e e3e b2e",
            c: "c3e'5 g3e'2 c4e'1 g3e'2 c3e g3e c4e g3e",
            d: "d3e'5 a3e'2 d4e'1 a3e'2 d3e a3e d4e a3e"
        )
        // Lesson 88: low, high, middle, high.
        let alberti = (
            c: "c3e'5 g3e'1 e3e'3 g3e'1 c3e g3e e3e g3e",
            f: "c3e'5 a3e'1 f3e'2 a3e'1 c3e a3e f3e a3e",
            g7: "b2e'5 g3e'1 f3e'2 g3e'1 b2e g3e f3e g3e",
            am: "c3e'5 a3e'1 e3e'3 a3e'1 c3e a3e e3e a3e",
            dm: "d3e'5 a3e'1 f3e'3 a3e'1 d3e a3e f3e a3e"
        )
        let albertiG = (
            g: "g2e'5 d3e'1 b2e'3 d3e'1 g2e d3e b2e d3e",
            d7: "f#2e'5 d3e'1 c3e'2 d3e'1 f#2e d3e c3e d3e",
            c: "g2e'5 e3e'1 c3e'3 e3e'1 g2e e3e c3e e3e"
        )
        // Lesson 90b: bass and chord in each half bar.
        let deck = (
            c: "c3q'5 e3+g3q'31 c3q e3+g3q",
            fc: "f2q'5 a2+c3q'31 c3q'5 e3+g3q'31",
            g7c: "g2q'5 f3+g3q'21 c3q'5 e3+g3q'31",
            end: "c3q e3+g3q c3+e3+g3h'531"
        )
        return [
            // 81
            try Score(id: "course-81-visual", title: "", beats: 3, upper: "$C e4q'3 $F f4q'4 $G d4q'2",
                      lower: "\(block.c)q'531 \(block.f)q'531 \(block.g)q'531"),
            try Score(id: "course-81a", title: LKey("Ba người bạn"), bpm: 80,
                      upper: "mf $C e4q'3 f4q'4 g4h'5 | $F f4q'4 e4q'3 f4q'4 c4q'1 | $C e4q'3 d4q'2 c4h'1 | $G d4q'2 e4q'3 d4h'2 | $C e4q'3 f4q'4 g4h'5 | $F f4h'4 c4h'1 | $G g4q'5 f4q'4 d4h'2 | $C c4w'1",
                      lower: "\(block.c)w'531 | \(block.f)w'531 | \(block.c)w'531 | \(block.g)w'531 | \(block.c)w | \(block.f)w | \(block.g)w | \(block.c)w'531",
                      comping: true),
            try Score(id: "course-81b", title: "Good King Wenceslas", detail: LKey("Piae Cantiones, 1582"), bpm: 84,
                      upper: "mf $C c5q'4 c5q c5q d5q'5 | c5q'4 c5q $G g4h'1 | $F a4q'2 g4q'1 a4q'2 b4q'3 | $C c5h'4 c5h | mp c5q'4 c5q c5q d5q'5 | c5q'4 c5q $G g4h'1 | $F a4q'2 g4q'1 a4q'2 b4q'3 | $C c5h'4 c5h",
                      lower: "\(block.c)h'531 \(block.c)h | \(block.c)h \(block.g)h'531 | \(block.f)h'531 \(block.f)h | \(block.c)w'531 | \(block.c)h'531 \(block.c)h | \(block.c)h \(block.g)h'531 | \(block.f)h'531 \(block.f)h | \(block.c)w'531",
                      comping: true),
            // 82
            try Score(id: "course-82-visual", title: "", upper: "$Am e4h'3 $Dm f4h'4", lower: "\(block.am)h'531 \(block.dm)h'531"),
            try Score(id: "course-82a", title: LKey("Phố cũ"), bpm: 76,
                      upper: "mp $C g4h'5 e4h'3 | $Am e4q'3 d4q'2 c4h'1 | $Dm d4q'2 e4q'3 f4h'4 | $G g4q'5 f4q'4 d4h'2 | $Em e4h'3 g4h'5 | $Am e4h'3 c4h'1 | $Dm f4h'4 $G d4h'2 | $C c4w'1",
                      lower: "\(block.c)w'531 | \(block.am)w'531 | \(block.dm)w'531 | \(block.g)w'531 | \(block.em)w'531 | \(block.am)w'531 | \(block.dm)h'531 \(block.g)h'531 | \(block.c)w'531",
                      comping: true),
            try Score(id: "course-82b", title: "We Wish You a Merry Christmas", detail: LKey("Dân ca Anh"), beats: 3, pickup: 1, bpm: 100,
                      upper: "mf $C g4q'1 | c5q'4 c5e d5e'5 c5e'4 b4e'3 | $F a4q'2 a4q a4q | $Dm d5q'4 d5e e5e'5 d5e'4 c5e'3 | $G b4q'2 g4q'1 g4q | $Em e5q'3 e5e f5e'4 e5e'3 d5e'2 | $Am c5q'4 a4q'2 g4e'1 g4e | $Dm a4q'2 d5q'5 $G b4q'3 | $C c5h'4",
                      lower: "rq | \(block.c)h.'531 | \(block.f)h.'531 | \(block.dm)h.'531 | \(block.g)h.'531 | \(block.em)h.'531 | \(block.am)h.'531 | \(block.dm)h'531 \(block.g)q'531 | \(block.c)h'531",
                      comping: true),
            // 83
            try Score(id: "course-83-visual", title: "", upper: "$C e4h'3 $G7 f4h'4", lower: "\(block.c)h'531 \(block.g7)h'521"),
            try Score(id: "course-83a", title: LKey("Đường về nhà"), bpm: 84,
                      upper: "mf $C e4q'3 c4q'1 e4q'3 g4q'5 | $G7 f4h'4 d4h'2 | d4q'2 f4q'4 g4q'5 f4q'4 | $C e4w'3 | g4q'5 e4q'3 c4q'1 e4q'3 | $G7 d4h'2 f4h'4 | g4h'5 f4h'4 | $C e4q'3 d4q'2 c4h'1",
                      lower: "\(block.c)h'531 \(block.c)h | \(block.g7)h'521 \(block.g7)h | \(block.g7)h \(block.g7)h | \(block.c)h'531 \(block.c)h | \(block.c)h \(block.c)h | \(block.g7)h'521 \(block.g7)h | \(block.g7)h \(block.g7)h | \(block.c)w'531",
                      comping: true),
            try Score(id: "course-83b", title: "Aura Lee", detail: "George R. Poulton", bpm: 72,
                      upper: "mp $C g4q'1 c5q'4 b4q'3 c5q'4 | $Dm d5q'5 a4q'2 d5h'5 | $G7 c5q'4 b4q'3 a4q'2 b4q'3 | $C c5w'4 | p g4q'1 c5q'4 b4q'3 c5q'4 | $Dm d5q'5 a4q'2 d5h'5 | $G7 c5q'4 b4q'3 a4q'2 b4q'3 | $C c5w'4",
                      lower: "\(block.c)h'531 \(block.c)h | \(block.dm)h'531 \(block.dm)h | \(block.g7)h'521 \(block.g7)h | \(block.c)w'531 | \(block.c)w'531 | \(block.dm)w'531 | \(block.g7)w'521 | \(block.c)w'531",
                      comping: true),
            // 84
            try Score(id: "course-84-visual", title: "", upper: "$C e4h'3 $F f4h'4", lower: "\(block.c)h'531 \(block.fOverC)h'521"),
            try Score(id: "course-84a", title: LKey("Bước chân nhẹ"), bpm: 76,
                      upper: "mf $C e5h'3 $F f5h'4 | $C e5q'3 c5q'1 $G d5h'2 | $Am e5h'3 $F f5q'4 e5q'3 | $G g5h'5 d5h'2 | $C e5q'3 g5q'5 $F f5q'4 c5q'1 | $Dm f5h'4 $G d5h'2 | $F f5h'4 $G7 d5q'2 b4q'1 | $C c5w'2",
                      lower: "\(block.c)h'531 \(block.fOverC)h'521 | \(block.c)h'531 \(block.gOverB)h'531 | \(block.amOverC)h'531 \(block.fOverC)h'521 | \(block.gOverB)w'531 | \(block.c)h'531 \(block.fOverC)h'521 | \(block.dm)h'531 \(block.gOverB)h'531 | \(block.fOverC)h'521 \(block.g7)h'521 | \(block.c)w'531",
                      comping: true),
            try Score(id: "course-84b", title: LKey("Cánh đồng lúa"), beats: 3, key: 1, bpm: 84,
                      upper: "mp $G d5h'5 b4q'3 | $C c5h'4 g4q'1 | $D7 a4q'2 b4q'3 c5q'4 | $G b4h.'3 | $Em b4h'3 g4q'1 | $C c5q'4 d5q'5 c5q'4 | $D7 d5h'5 c5q'4 | $G g4h.'1",
                      lower: "g2+b2+d3h'531 g2+b2+d3q | g2+c3+e3h'521 g2+c3+e3q | f#2+c3+d3h'521 f#2+c3+d3q | g2+b2+d3h.'531 | g2+b2+e3h'531 g2+b2+e3q | g2+c3+e3h'521 g2+c3+e3q | f#2+c3+d3h'521 f#2+c3+d3q | g2+b2+d3h.'531",
                      comping: true),
            // 85
            try Score(id: "course-85-visual", title: "", upper: "$C e5h'3 $G/B d5h'2", lower: "\(block.c)h'531 \(block.gOverB)h'531"),
            try Score(id: "course-85a", title: LKey("Chiều xuống"), bpm: 72,
                      upper: "mp $C e5h'3 $G/B d5h'2 | $Am c5h'1 $C/G e5h'3 | $F c5q'1 f5q'4 $C/E e5h'3 | $Dm f5h'4 $G d5h'2 | $C e5q'3 g5q'5 $G/B d5h'2 | $Am e5q'3 c5q'1 $C/G g5h'5 | $F f5h'4 $G7 d5h'2 | $C c5w'1",
                      lower: "\(block.c)h'531 \(block.gOverB)h'531 | \(block.am)h'531 g2+c3+e3h'521 | \(block.f)h'531 e2+g2+c3h'521 | d2+f2+a2h'531 \(block.g)h'531 | \(block.c)h'531 \(block.gOverB)h'531 | \(block.am)h'531 g2+c3+e3h'521 | \(block.f)h'531 g2+b2+f3h'531 | \(block.c)w'531",
                      comping: true),
            try Score(id: "course-85b", title: LKey("Lên dốc"), beats: 3, key: -1, bpm: 80,
                      upper: "mp $F c5h'5 a4q'3 | $C/G g4h'2 c5q'5 | $F/A a4h'3 f4q'1 | $Bb bb4h'4 f4q'1 | < $C c5h'5 g4q'2 | $Dm a4q'3 f4q'1 a4q'3 | mf $C/E g4q'2 c5q'5 bb4q'4 | $F f4h.'1",
                      lower: "f2+a2+c3h.'531 | g2+c3+e3h.'521 | a2+c3+f3h.'531 | bb2+d3+f3h.'531 | c3+e3+g3h.'531 | d3+f3+a3h.'531 | e3+g3+c4h.'531 | f2+c3+f3h.'521",
                      comping: true),
            // 86
            try Score(id: "course-86-visual", title: "", beats: 3, upper: "$C e5h.'3", lower: "c3q'5 e3+g3q'31 e3+g3q"),
            try Score(id: "course-86a", title: LKey("Đoàn xiếc vui"), beats: 2, bpm: 92,
                      upper: "mf $C c5e'1 e5e'3 g5q'5 | $G7 f5q'4 d5q'2 | g5q'5 f5q'4 | $C e5h'3 | c5e'1 e5e'3 g5q'5 | $F c5e'1 f5e'3 a5q'5 | $G7 g5e'5 f5e'4 d5q'2 | $C c5q'1 rq",
                      lower: "c3q'5 e3+g3q'31 | g2q'5 f3+g3q'21 | g2q f3+g3q | c3q'5 e3+g3q'31 | c3q e3+g3q | f2q'5 a2+c3q'31 | g2q'5 f3+g3q'21 | c3+e3+g3q'531 rq",
                      comping: true),
            try Score(id: "course-86b", title: "Oh My Darling, Clementine", detail: LKey("Dân ca Mỹ"), beats: 3, pickup: 1, bpm: 88,
                      upper: "mf $C c5e.'4 c5s | c5q g4q'1 e5e.'5 e5s | e5q c5q'3 c5e.'1 e5s'3 | g5q'5 g5q f5e.'4 e5s'3 | $G7 d5h'2 d5e.'2 e5s'3 | f5q'4 f5q e5e.'3 d5s'2 | $C e5q'3 c5q'1 c5e.'1 e5s'3 | $G7 d5q'2 g4q'1 b4e.'3 d5s'5 | $C c5h'4",
                      lower: "rq | c3q'5 e3+g3q'31 e3+g3q | c3q e3+g3q e3+g3q | c3q e3+g3q e3+g3q | g2q'5 f3+g3q'21 f3+g3q | g2q f3+g3q f3+g3q | c3q'5 e3+g3q'31 e3+g3q | g2q'5 f3+g3q'21 f3+g3q | c3+e3+g3h'531",
                      comping: true),
            // 87
            try Score(id: "course-87-visual", title: "", upper: "$C e5h'3 $G7 d5h'2", lower: "c3e'5 e3e'3 g3e'1 e3e'3 g2e'5 b2e'3 d3e'2 f3e'1"),
            try Score(id: "course-87a", title: LKey("Gió đồng"), bpm: 76,
                      upper: "mp $C g5h'5 e5h'3 | $Am e5q'3 d5q'2 c5h'1 | $F f5h'4 c5h'1 | $G d5q'2 e5q'3 d5h'2 | $C e5q'3 g5q'5 e5q'3 c5q'1 | $Am c5h'1 e5h'3 | $Dm f5h'4 $G7 d5h'2 | $C c5w'1",
                      lower: "p \(broken.c) | \(broken.am) | \(broken.f) | \(broken.g) | \(plain(broken.c)) | \(plain(broken.am)) | d3e'5 f3e'3 a3e'1 f3e'3 g2e'5 b2e'3 d3e'2 f3e'1 | c3e'5 e3e'3 g3e'1 e3e'3 c3h'5",
                      comping: true),
            try Score(id: "course-87b", title: LKey("Mây trắng"), key: 1, bpm: 72,
                      upper: "mp $G d5h'5 b4h'3 | $Em g4q'1 a4q'2 b4h'3 | $C c5h'4 g4h'1 | $D a4q'2 b4q'3 a4h'2 | $G d5h'5 b4q'3 d5q'5 | $Em b4h'3 g4h'1 | $Am c5h'4 $D7 a4h'2 | $G g4w'1",
                      lower: "p \(open.g) | \(open.em) | \(open.c) | \(open.d) | \(plain(open.g)) | \(plain(open.em)) | a2e'5 e3e'2 a3e'1 e3e'2 d3e'5 a3e'2 c4e'1 a3e'2 | g2e'5 d3e'2 g3e'1 d3e'2 g2h'5",
                      comping: true),
            // 88
            try Score(id: "course-88-visual", title: "", upper: "$C e5h'3 $G7 d5h'2", lower: "c3e'5 g3e'1 e3e'3 g3e'1 b2e'5 g3e'1 f3e'2 g3e'1"),
            try Score(id: "course-88a", title: LKey("Bên cửa sổ"), bpm: 80,
                      upper: "mf $C g5h'5 e5q'3 c5q'1 | $F c5q'1 f5q'3 a5h'5 | $G7 g5q'5 f5q'4 d5q'2 b4q'1 | $C c5w'2 | $Am c5q'1 e5q'3 a5h'5 | $Dm f5q'4 e5q'3 d5h'2 | $G7 d5q'2 f5q'4 d5q'2 b4q'1 | $C c5w'2",
                      lower: "p \(alberti.c) | \(alberti.f) | \(alberti.g7) | \(plain(alberti.c)) | \(alberti.am) | \(alberti.dm) | \(plain(alberti.g7)) | c3e'5 g3e'1 e3e'3 g3e'1 c3h'5",
                      comping: true),
            try Score(id: "course-88b", title: LKey("Buổi hòa nhạc nhỏ"), key: 1, bpm: 84,
                      upper: "mf $G d5h'5 b4q'3 g4q'1 | $D7 c5h'4 a4h'2 | $G b4q'3 a4q'2 g4h'1 | $C c5h'4 $D7 a4h'2 | $G g4q'1 b4q'3 d5h'5 | $C e5h'5 c5h'3 | $D7 d5q'4 c5q'3 a4h'1 | $G g4w'1",
                      lower: "p \(albertiG.g) | \(albertiG.d7) | \(plain(albertiG.g)) | g2e'5 e3e'1 c3e'3 e3e'1 f#2e'5 d3e'1 c3e'2 d3e'1 | \(plain(albertiG.g)) | \(albertiG.c) | \(plain(albertiG.d7)) | g2e'5 d3e'1 b2e'3 d3e'1 g2h'5",
                      comping: true),
            // 89
            try Score(id: "course-89-visual", title: "", upper: "$C e5w'3", lower: "ped c3q.'5 g3e'2 c4h'1"),
            try Score(id: "course-89a", title: LKey("Đêm trăng"), bpm: 66,
                      upper: "p $C g5h'5 e5q'3 d5q'2 | $Am c5h.'1 e5q'3 | $F f5q.'4 e5e'3 c5h'1 | $G d5w'2 | mp $C e5h'3 g5h'5 | $Em g5q.'5 f5e'4 e5h'3 | p $F f5q'4 e5q'3 $G d5h'2 | $C c5w'1",
                      lower: "ped c3q.'5 g3e'2 c4h'1 | * ped a2q.'5 e3e'2 a3h'1 | * ped f2q.'5 c3e'2 f3h'1 | * ped g2q.'5 d3e'2 g3h'1 | * ped c3q.'5 g3e'2 c4h'1 | * ped e2q.'5 b2e'2 e3h'1 | * ped f2e'5 c3e'2 f3q'1 * ped g2e'5 d3e'2 g3q'1 | * ped c3q.'5 g3e'2 c4h'1",
                      comping: true),
            try Score(id: "course-89b", title: LKey("Ngọn đèn khuya"), key: -1, bpm: 63,
                      upper: "p $F c5h'3 a4q'1 c5q'3 | $Dm d5h.'4 a4q'1 | $Bb d5q'4 c5q'3 bb4h'2 | $C c5w'3 | mp $F a4q'1 c5q'3 f5h'5 | $Bb f5q'5 d5q'4 bb4h'2 | p $C7 c5q'3 d5q'4 c5q'3 bb4q'2 | $F a4w'1",
                      lower: "ped f2q.'5 c3e'2 f3h'1 | * ped d3q.'5 a3e'2 d4h'1 | * ped bb2q.'5 f3e'2 bb3h'1 | * ped c3q.'5 g3e'2 c4h'1 | * ped f2q.'5 c3e'2 f3h'1 | * ped bb2q.'5 f3e'2 bb3h'1 | * ped c3q.'5 g3e'2 bb3h'1 | * ped f2q.'5 c3e'2 f3h'1",
                      comping: true),
            // 90
            try Score(id: "course-90-visual", title: "", upper: "$C e5q'3 g5q'5 $F a5q'5 f5q'3", lower: "\(block.c)h'531 \(block.fOverC)h'521"),
            try Score(id: "course-90a", title: LKey("Thử tài đệm đàn"), bpm: 80,
                      upper: "mf $C e5q'3 g5q'5 e5q'3 c5q'1 | $F c5q'1 f5q'3 a5q'5 f5q'3 | $G d5q'2 g5q'5 d5q'2 b4q'1 | $C c5w'2 | e5q'3 c5q'1 e5q'3 g5q'5 | $F a5q'5 f5q'3 c5q'1 f5q'3 | $G7 g5q'5 f5q'4 d5q'2 b4q'1 | $C c5w'2",
                      lower: "\(block.c)h'531 \(block.c)h | \(block.fOverC)h'521 \(block.fOverC)h | \(block.gOverB)h'531 \(block.gOverB)h | \(block.c)w'531 | \(block.c)h'531 \(block.c)h | \(block.fOverC)h'521 \(block.fOverC)h | \(block.g7)h'521 \(block.g7)h | \(block.c)w'531",
                      comping: true),
            try Score(id: "course-90b", title: "Deck the Halls", detail: LKey("Dân ca xứ Wales"), bpm: 92,
                      upper: "mf $C g4q.'5 f4e'4 e4q'3 d4q'2 | $F c4q'1 d4q'2 $C e4q'3 c4q'1 | $G7 d4e'2 e4e'3 f4e'4 d4e'2 $C e4q.'3 d4e'2 | c4q'2 b3q'1 c4h'2 | g4q.'5 f4e'4 e4q'3 d4q'2 | $F c4q'1 d4q'2 $C e4q'3 c4q'1 | $G7 d4e'2 e4e'3 f4e'4 d4e'2 $C e4q.'3 d4e'2 | c4q'2 b3q'1 c4h'2 | $G7 d4q.'2 e4e'3 f4q'4 d4q'2 | $C e4q.'3 f4e'4 $G g4q'5 d4q'2 | $C e4e'1 f#4e'2 g4q'1 $D7 a4e'2 b4e'3 c5q'4 | $G b4q'3 a4q'2 g4h'1 | f $C g4q.'5 f4e'4 e4q'3 d4q'2 | $F c4q'1 d4q'2 $C e4q'3 c4q'1 | $F a4e'5 a4e a4e a4e $G7 g4q.'5 f4e'4 | $C e4q'3 d4q'2 c4h'1",
                      lower: "\(deck.c) | \(deck.fc) | \(deck.g7c) | \(deck.end) | \(plain(deck.c)) | \(plain(deck.fc)) | \(plain(deck.g7c)) | \(deck.end) | g2q'5 f3+g3q'21 g2q f3+g3q | c3q'5 e3+g3q'31 g2q'5 b2+d3q'31 | c3q'5 e3+g3q'31 d3q'5 f#3+c4q'31 | g2q'5 b2+d3q'31 g2q b2+d3q | \(deck.c) | \(deck.fc) | f2q'5 a2+c3q'31 g2q'5 f3+g3q'21 | c3q'5 e3+g3q'31 c3+e3+g3h'531",
                      comping: true),
        ]
    }
}
