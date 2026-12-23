/// Lessons 31 to 40 of the course: compound time, more keys, the pedal, accents and short pieces by
/// Baroque, Classical and Romantic composers. Written for Keyra; borrowed tunes are long out of copyright.
extension Course {
    static var thirdLessons: [CourseLesson] {
        [
            CourseLesson(
                id: "course-31", number: 31, title: L("Nhịp 6/8"), summary: L("Hai phách lớn, mỗi phách ba móc đơn"),
                paragraphs: [
                    L("Số 6 trên 8 nghĩa là mỗi ô nhịp có sáu móc đơn. Nhưng ta không đếm sáu phách đều nhau: sáu móc đơn chia thành hai nhóm ba."),
                    L("Đếm: một-hai-ba, bốn-năm-sáu, hơi nhấn ở “một” và “bốn”. Mỗi nhóm ba là một phách lớn, dài bằng một nốt đen chấm. Vì thế ô 6/8 nghe như hai nhịp đung đưa."),
                    L("Trên khuông, móc đơn được nối thành từng nhóm ba. Nốt đen rồi móc đơn, dài rồi ngắn, là hình tiết tấu rất quen của nhịp 6/8, như nhịp mái chèo."),
                    L("“Row, Row, Row Your Boat” là bài hát về chiếc thuyền nhỏ trôi trên dòng sông. Ở ô thứ năm, tay phải dời lên một chút để với tới Đô cao."),
                ],
                tip: L("Đung đưa người nhẹ theo hai phách lớn, như đang ngồi trên thuyền, thay vì gõ cả sáu móc đơn."),
                visual: .score(scores["course-31-visual"]!),
                pieces: [scores["course-31a"]!, scores["course-31b"]!]),
            CourseLesson(
                id: "course-32", number: 32, title: L("Rê trưởng"), summary: L("Hai dấu thăng: Fa thăng và Đô thăng"),
                paragraphs: [
                    L("Hóa biểu Rê trưởng có hai dấu thăng: Fa thăng và Đô thăng. Mọi nốt Fa và mọi nốt Đô trong bài đều là phím đen."),
                    L("Thế Rê: tay phải đặt ngón 1 lên Rê, các ngón còn lại trên Mi, Fa thăng, Sol, La. Ngón 3 nằm trên phím đen. Tay trái đặt ngón 5 lên Rê thấp."),
                    L("Đô thăng nằm ngay dưới Rê, như bậc thang cuối cùng dẫn về nhà. Trong bài “Bình minh”, tay trái chơi Đô thăng ở ô thứ tư."),
                    L("“Go Tell Aunt Rhody” là bài dân ca Mỹ nằm gọn trong thế Rê của tay phải, không cần đổi thế lần nào. Tay trái chỉ giữ Rê và La."),
                ],
                tip: L("Trước khi chơi, chạm nhẹ phím Fa thăng và Đô thăng để tay nhớ chỗ của chúng."),
                visual: .score(scores["course-32-visual"]!),
                pieces: [scores["course-32a"]!, scores["course-32b"]!]),
            CourseLesson(
                id: "course-33", number: 33, title: L("Mi thứ"), summary: L("Giọng thứ của Sol trưởng, với Rê thăng"),
                paragraphs: [
                    L("Mi thứ có cùng hóa biểu với Sol trưởng: một dấu thăng, Fa thăng. Nhưng giai điệu xoay quanh nốt Mi, nên nghe trầm và buồn như La thứ."),
                    L("Thế Mi: tay phải đặt ngón 1 lên Mi, các ngón còn lại trên Fa thăng, Sol, La, Si. Tay trái đặt ngón 5 lên Mi thấp."),
                    L("Giống Sol thăng trong La thứ, ở Mi thứ nốt Rê thường được nâng thành Rê thăng ngay trước khi về Mi. Dấu thăng này ghi ngay trước nốt. Rê thăng là phím đen giữa Rê và Mi."),
                    L("“God Rest Ye Merry, Gentlemen” là bài hát mừng Giáng sinh rất cổ của Anh. Ở đây câu nhạc được chơi hai lần, lần sau kết về Mi."),
                ],
                tip: L("Hợp âm Si, Rê thăng, Fa thăng ở tay trái gọi nốt Mi về, như tiếng chuông báo hết câu."),
                visual: .score(scores["course-33-visual"]!),
                pieces: [scores["course-33a"]!, scores["course-33b"]!]),
            CourseLesson(
                id: "course-34", number: 34, title: L("Pedal ngân"), summary: L("Giữ tiếng đàn ngân và đổi pedal"),
                paragraphs: [
                    L("Pedal bên phải dưới chân đàn là pedal ngân. Khi đạp xuống, các nốt vẫn ngân dù tay đã nhấc khỏi phím. Đặt gót chân phải trên sàn, dùng mũi bàn chân để đạp."),
                    L("Dưới khuông, chữ Ped. cho biết lúc đạp xuống, đường kẻ phía sau cho biết giữ pedal bao lâu, và vạch dựng ở cuối đường kẻ là lúc nhả. Khi chữ Ped. mới đứng ngay sau vạch dựng, đó là đổi pedal: nhả lên rồi đạp xuống lại ngay."),
                    L("Đổi pedal theo kiểu “pedal sau”: tay nhấn hợp âm mới trước, rồi ngay sau đó chân nhả lên và đạp xuống lại. Hợp âm cũ tắt đi, còn hợp âm mới được giữ lại mà không bị đứt tiếng."),
                    L("Nếu quên đổi pedal, hai hợp âm trộn vào nhau nghe đục. Trong “Chiều yên tĩnh”, hai ô đầu cùng một hợp âm nên pedal giữ nguyên."),
                ],
                tip: L("Tập riêng chân: tay chơi hợp âm, đếm “một”, rồi mới “nhả, đạp”, thật chậm đến khi thành thói quen."),
                visual: .score(scores["course-34-visual"]!),
                pieces: [scores["course-34a"]!, scores["course-34b"]!]),
            CourseLesson(
                id: "course-35", number: 35, title: L("Nốt nhấn"), summary: L("Dấu nhấn, nốt nảy và sắc thái"),
                paragraphs: [
                    L("Dấu > nhỏ ngay trên hoặc dưới nốt là dấu nhấn: chơi nốt đó mạnh hơn các nốt xung quanh một chút. Đừng nhầm với dấu nhỏ dần, là hai đường kéo dài qua nhiều nốt."),
                    L("Nhấn bằng sức nặng của cánh tay rơi xuống phím, không phải bằng cú đập của ngón tay. Nốt ngay sau đó trở lại nhẹ nhàng."),
                    L("Dấu nhấn thường đi cùng nốt nảy và các ký hiệu p, f. Trong “Gõ cửa”, nốt nhấn mở đầu mỗi câu, còn các nốt nảy thì nhẹ và ngắn."),
                    L("Trong Giao hưởng số 94 của Haydn, giai điệu nhỏ nhẹ được nhắc lại còn nhỏ hơn, rồi bất ngờ cả dàn nhạc đánh một hợp âm thật to. Vì thế bản giao hưởng có tên “Bất ngờ”."),
                ],
                tip: L("Chơi câu thứ hai thật nhỏ, để hợp âm cuối càng bất ngờ."),
                visual: .score(scores["course-35-visual"]!),
                pieces: [scores["course-35a"]!, scores["course-35b"]!]),
            CourseLesson(
                id: "course-36", number: 36, title: L("Bach và cuốn sổ của Anna Magdalena"), summary: L("Nhạc Baroque, hai bè trò chuyện"),
                paragraphs: [
                    L("Năm 1725, Johann Sebastian Bach tặng vợ là Anna Magdalena một cuốn sổ chép nhạc. Cả nhà chép vào đó những bài nhỏ để học đàn. Minuet in G ở bài 30 cũng nằm trong cuốn sổ này."),
                    L("Nhạc Baroque thường có hai bè đi riêng, như hai người trò chuyện. Chơi các móc đơn đều và rõ, hơi tách nhẹ, như trên đàn harpsichord ngày xưa."),
                    L("Musette bắt chước tiếng kèn túi của người chăn cừu: tay trái lặp đi lặp lại Rê và La như tiếng kèn ngân mãi. Bản gốc dùng quãng tám Rê; ở đây tay trái chơi Rê và La cho dễ với, và giai điệu được hạ xuống một quãng tám."),
                    L("Bài Musette này từ lâu được in dưới tên Bach, nhưng ngày nay người ta không chắc ai đã viết nó. Câu thứ hai là tiếng vọng, chơi nhỏ hơn."),
                ],
                tip: L("Tập riêng tay trái cho tiếng Rê, La đều như nhịp tim, rồi mới thêm giai điệu."),
                visual: .score(scores["course-36-visual"]!),
                pieces: [scores["course-36a"]!, scores["course-36b"]!]),
            CourseLesson(
                id: "course-37", number: 37, title: L("Clementi và sonatina"), summary: L("Bass Alberti và Sonatina op. 36 số 1"),
                paragraphs: [
                    L("Sonatina là bản sonata nhỏ. Muzio Clementi, nghệ sĩ dương cầm cùng thời với Mozart, viết sáu sonatina op. 36 cho học trò. Đến nay người học đàn khắp nơi vẫn chơi chúng."),
                    L("“Sonatina nhỏ” ôn lại bass Alberti: tay trái rải hợp âm thấp, cao, giữa, cao, đều và nhẹ, tay phải hát giai điệu."),
                    L("Sonatina số 1 mở đầu bằng các nốt của hợp âm Đô: Đô, Mi, Đô, Sol, như tiếng kèn hiệu. Rồi một chuỗi móc đơn chạy xuống, và ngón 3 vắt qua ngón cái như ở bài 22."),
                    L("Bản Clementi ở đây được rút gọn còn tám ô nhịp, viết ở nhịp 4/4 thay vì 2/2, và ô cuối được viết lại để kết về Đô."),
                ],
                tip: L("Nhạc cổ điển cần đều và sáng: đếm thật chắc, đừng vội ở các móc đơn."),
                visual: .score(scores["course-37-visual"]!),
                pieces: [scores["course-37a"]!, scores["course-37b"]!]),
            CourseLesson(
                id: "course-38", number: 38, title: L("Burgmüller: Sự trong sáng"), summary: L("Móc đơn liền tiếng trên hợp âm êm"),
                paragraphs: [
                    L("Friedrich Burgmüller viết 25 bài luyện tập op. 100 cho các bạn nhỏ học đàn. Mỗi bài có một cái tên kể chuyện, nên nghe như một bản nhạc thật chứ không chỉ là bài tập."),
                    L("Bài số 1, “La candeur”, nghĩa là sự trong sáng. Tay phải chơi các móc đơn liền tiếng, bốn nốt dưới một dấu luyến; tay trái giữ hợp âm dài và êm."),
                    L("Ở ô thứ ba, ngón 2 vắt qua ngón cái xuống Si rồi trở về Đô. Ở ô thứ bảy, bàn tay dời xuống thế Sol thấp, hãy nhìn số ngón để chuẩn bị. Bản gốc viết cao hơn một quãng tám; ở đây được hạ xuống cho dễ đọc và rút gọn còn mười ô."),
                    L("“Đồng cỏ” ôn lại nhịp 6/8, với tay trái giữ những quãng năm như tiếng sáo của người chăn cừu."),
                ],
                tip: L("Tay trái thật nhẹ, để các móc đơn tay phải trôi như dòng nước."),
                visual: .score(scores["course-38-visual"]!),
                pieces: [scores["course-38a"]!, scores["course-38b"]!]),
            CourseLesson(
                id: "course-39", number: 39, title: L("Schumann và nhạc lãng mạn"), summary: L("Giai điệu biết hát"),
                paragraphs: [
                    L("Nhạc lãng mạn kể cảm xúc: giai điệu cần hát, có lúc dâng lên, có lúc lắng xuống. Hãy để tay phải rõ hơn tay trái, như người hát và người đệm đàn."),
                    L("“Bài ca không lời” được viết theo phong cách lãng mạn: tay trái rải hợp âm, pedal đổi ở mỗi ô nhịp."),
                    L("Robert Schumann viết “Album cho tuổi trẻ” op. 68 tặng các con gái của ông. Bài số 1, “Melodie”, là một giai điệu hát nhẹ nhàng trên tay trái chảy đều từng móc đơn."),
                    L("Trong “Melodie”, tay phải nhảy lên một quãng tám ở đầu câu mới, và ngón 3 vắt qua ngón cái ở cuối câu. Bản này ghép câu đầu với câu kết của bài, và tay trái được viết thấp hơn một quãng tám, ở khóa Fa."),
                ],
                tip: L("Nghĩ đến một người đang hát: thở ở cuối câu, và đừng chơi mọi nốt to như nhau."),
                visual: .score(scores["course-39-visual"]!),
                pieces: [scores["course-39a"]!, scores["course-39b"]!]),
            CourseLesson(
                id: "course-40", number: 40, title: L("Buổi hòa nhạc tốt nghiệp"), summary: L("Mozart và Satie"),
                paragraphs: [
                    L("Chúc mừng bạn đã đến bài cuối cùng của khóa học! Từ nốt Đô giữa đầu tiên, giờ bạn đọc được hai khuông nhạc, chơi ở nhiều giọng, dùng pedal và chơi nhạc của Bach, Clementi, Schumann."),
                    L("Bài đầu là chủ đề của Sonata K. 331 của Mozart, nhịp 6/8 dịu dàng. Bản gốc viết ở La trưởng với ba dấu thăng; ở đây được dịch sang Sol trưởng cho quen tay. Nhớ đếm hai phách lớn như ở bài 31."),
                    L("Bài thứ hai là Gymnopédie số 1 của Erik Satie, rất chậm và mơ màng. Tay trái chơi một nốt trầm rồi một hợp âm, pedal đổi ở mỗi ô nhịp. Hai ô đầu chỉ có tay trái, để tiếng đàn lắng lại."),
                    L("Hãy mời người thân đến nghe một buổi hòa nhạc nhỏ. Khóa học kết thúc ở đây, nhưng âm nhạc thì còn tiếp tục mỗi ngày bạn ngồi vào đàn."),
                ],
                tip: L("Trước khi chơi, ngồi yên vài giây, thở chậm, rồi mới đặt tay lên phím."),
                visual: .score(scores["course-40-visual"]!),
                pieces: [scores["course-40a"]!, scores["course-40b"]!]),
        ]
    }

    public static func makeThirdScores() throws -> [Score] {
        // Left-hand patterns used more than once.
        let alberti = (
            c: "c3e'5 g3e'1 e3e'3 g3e'1 c3e g3e e3e g3e",
            f: "c3e'5 a3e'1 f3e'2 a3e'1 c3e a3e f3e a3e",
            g7: "b2e'5 g3e'1 f3e'2 g3e'1 b2e g3e f3e g3e"
        )
        let gymnopedie = (g: "g2q'5 d3+f#3h'21", d: "d3q'5 a3+c#4h'21")
        return [
            // 31
            try Score(id: "course-31-visual", title: "", meter: (6, 8), upper: "c4e'1 d4e'2 e4e'3 f4q.'4"),
            try Score(id: "course-31a", title: LKey("Đu đưa"), meter: (6, 8), bpm: 84,
                      upper: "e4q'3 c4e'1 e4q'3 g4e'5 | g4q.'5 e4q.'3 | d4q'2 e4e'3 f4q'4 e4e'3 | d4h.'2 | e4q'3 c4e'1 e4q'3 g4e'5 | g4q'5 f4e'4 e4q'3 d4e'2 | e4q'3 d4e'2 c4q'1 d4e'2 | c4h.'1",
                      lower: "c3q.'5 e3q.'3 | g3q.'1 e3q.'3 | g3q.'1 f3q.'2 | g3h.'1 | c3q.'5 e3q.'3 | e3q.'3 g3q.'1 | c3q.'5 g3q.'1 | c3h.'5"),
            try Score(id: "course-31b", title: "Row, Row, Row Your Boat", detail: LKey("Dân ca Mỹ"), meter: (6, 8), bpm: 90,
                      upper: "c4q.'1 c4q. | c4q'1 d4e'2 e4q.'3 | e4q'3 d4e'2 e4q'3 f4e'4 | g4h.'5 | c5e'4 c5e c5e g4e'1 g4e g4e | e4e'3 e4e e4e c4e'1 c4e c4e | g4q'5 f4e'4 e4q'3 d4e'2 | c4h.'1",
                      lower: "c3h.'5 | c3h. | c3h. | e3h.'3 | c3q.'5 e3q.'3 | g3q.'1 c3q.'5 | g3h.'1 | c3h.'5",
                      lyrics: "Row row row your boat gent- ly down the stream mer- ri- ly mer- ri- ly mer- ri- ly mer- ri- ly life is but a dream"),
            // 32
            try Score(id: "course-32-visual", title: "", key: 2, upper: "d4q'1 e4q'2 f#4q'3 a4q'5"),
            try Score(id: "course-32a", title: LKey("Bình minh"), key: 2, bpm: 84,
                      upper: "d4q'1 f#4q'3 a4h'5 | g4q'4 f#4q'3 e4h'2 | f#4q'3 g4q'4 a4q'5 f#4q'3 | e4w'2 | d4q'1 f#4q'3 a4h'5 | g4q'4 e4q'2 f#4h'3 | g4q'4 f#4q'3 e4h'2 | d4w'1",
                      lower: "d3w'5 | g3h'2 a3h'1 | d3h'5 f#3h'3 | a2h'5 c#3h'3 | d3w'5 | g3h'2 f#3h'3 | g3h'2 a3h'1 | d3w'5"),
            try Score(id: "course-32b", title: "Go Tell Aunt Rhody", detail: LKey("Dân ca Mỹ"), key: 2, bpm: 88,
                      upper: "mp f#4q'3 f#4q e4q'2 d4q'1 | d4h rh | e4q'2 e4q g4q'4 f#4q'3 | e4h'2 rh | mf a4q'5 a4q g4q'4 f#4q'3 | f#4h rh | e4q'2 d4q'1 e4q'2 f#4q'3 | d4w'1",
                      lower: "d3w'5 | d3w | a3w'1 | a3w | d3w'5 | d3w | a3w'1 | d3w'5"),
            // 33
            try Score(id: "course-33-visual", title: "", key: 1, upper: "e4q'2 f#4q'3 d#4q'1 e4q'2"),
            try Score(id: "course-33a", title: LKey("Rừng thu"), key: 1, bpm: 76,
                      upper: "e4q'1 g4q'3 b4h'5 | a4q'4 g4q'3 f#4h'2 | g4q'3 a4q'4 b4q'5 g4q'3 | f#4w'2 | e4q'1 g4q'3 b4h'5 | a4q'4 g4q'3 f#4q'2 e4q'1 | f#4q'2 g4q'3 f#4q'2 d#4q'1 | e4w'2",
                      lower: "e3w'5 | a3h'2 b3h'1 | e3h'5 g3h'3 | b3w'1 | e3w'5 | a3h'2 b3h'1 | a3h'2 b3h'1 | e3w'5"),
            try Score(id: "course-33b", title: "God Rest Ye Merry, Gentlemen", detail: LKey("Dân ca Anh"), key: 1, pickup: 1, bpm: 92,
                      upper: "e4q'1 | e4q'1 b4q'5 b4q a4q'4 | g4q'4 f#4q'3 e4q'2 d4q'1 | e4q'1 f#4q'2 g4q'3 a4q'4 | b4h.'5 e4q'1 | e4q'1 b4q'5 b4q a4q'4 | g4q'4 f#4q'3 e4q'2 d4q'1 | e4q'2 g4q'4 f#4q'3 d#4q'1 | e4h.'2",
                      lower: "rq | e3w'5 | g3h'3 e3h'5 | c3w'5 | b2+d#3+f#3h.'531 rq | e3w'5 | g3h'3 e3h'5 | c3h'4 b2+d#3+f#3h'531 | e3h.'2"),
            // 34
            try Score(id: "course-34-visual", title: "", upper: "e4h'3 f4h'4", lower: "ped c3h'5 * ped f3h'2"),
            try Score(id: "course-34a", title: LKey("Tiếng chuông xa"), bpm: 66,
                      upper: "p g4h'5 e4h'3 | d4h'2 f4h'4 | e4q'3 g4q'5 e4q'3 c4q'1 | d4w'2 | e4h'3 c4h'1 | f4q'4 e4q'3 d4h'2 | e4h'3 d4h'2 | c4w'1",
                      lower: "ped c3+g3w'51 | * ped f2+c3w'51 | * ped c3+g3w'51 | * ped g2+d3w'51 | * ped a2+e3w'51 | * ped f2+c3w'51 | * ped g2+d3w'51 | * ped c3+g3w'51"),
            try Score(id: "course-34b", title: LKey("Chiều yên tĩnh"), beats: 3, key: 1, bpm: 72,
                      upper: "p b4h'3 a4q'2 | g4h.'1 | c5h'4 b4q'3 | a4h.'2 | b4h'3 d5q'5 | c5h'4 a4q'2 | b4q'3 a4h'2 | g4h.'1",
                      lower: "ped g2q'5 b2q'3 d3q'1 | g2q b2q d3q | * ped c3q'5 e3q'3 g3q'1 | * ped d3q'5 f#3q'3 a3q'1 | * ped g2q'5 b2q'3 d3q'1 | * ped c3q'5 e3q'3 g3q'1 | * ped d3q'5 f#3q'3 a3q'1 | * ped g2h.'5"),
            // 35
            try Score(id: "course-35-visual", title: "", upper: "f c4q^'1 e4q!'3 g4q!'5 e4q^'3"),
            try Score(id: "course-35a", title: LKey("Gõ cửa"), bpm: 96,
                      upper: "f c4q^'1 e4q!'3 g4q!'5 e4q!'3 | d4q^'2 f4q!'4 e4q!'3 c4q!'1 | p c4q'1 e4q'3 g4q^'5 e4q'3 | d4q!'2 g4q!'5 d4h^'2 | f c4q^'1 e4q!'3 g4q!'5 e4q!'3 | d4q^'2 f4q!'4 e4q!'3 c4q!'1 | < g4q^'5 f4q!'4 e4q!'3 d4q!'2 | ff c4h.^'1 rq",
                      lower: "c3h'5 g3h'1 | g3h'1 c3h'5 | c3h'5 e3h'3 | g3w'1 | c3h'5 g3h'1 | g3h'1 c3h'5 | c3h'5 g3h'1 | c3h.^'5 rq"),
            try Score(id: "course-35b", title: LKey("Giao hưởng “Bất ngờ”"), detail: "Joseph Haydn", bpm: 100,
                      upper: "p c4q!'1 c4q! e4q!'3 e4q! | g4q!'5 g4q! e4h'3 | f4q!'4 f4q! d4q!'2 d4q! | b3q!'3 b3q! g3h'1 | pp c4q!'1 c4q! e4q!'3 e4q! | g4q!'5 g4q! e4h'3 | f4q!'4 f4q! d4q!'2 d4q! | b3q!'3 b3q! g3q'1 ff g3+b3+d4q^'135",
                      lower: "p c3h'5 g3h'1 | c3h'5 g3h'1 | d3h'4 f3h'2 | g2w'5 | pp c3h'5 g3h'1 | c3h'5 g3h'1 | d3h'4 f3h'2 | g2h.'5 ff g2+d3q^'51"),
            // 36
            try Score(id: "course-36-visual", title: "", beats: 2, key: 2,
                      upper: "a4q'5 f#4q'3", lower: "d3e'5 a3e'1 d3e a3e"),
            try Score(id: "course-36a", title: LKey("Điệu minuet nhỏ"), beats: 3, key: 1, bpm: 92,
                      upper: "mf g4e'1 a4e'2 b4e'3 c5e'4 d5q'5 | c5e'4 b4e'3 a4e'2 b4e'3 c5q'4 | b4e'3 a4e'2 g4e'1 a4e'2 b4q'3 | a4h.'2 | d5e'5 c5e'4 b4e'3 a4e'2 g4q'1 | c5e'4 b4e'3 a4e'2 g4e'1 a4q'2 | b4q'3 a4e'2 g4e'1 a4q'2 | g4h.'1",
                      lower: "g2h'5 b2q'3 | c3h'2 a2q'4 | b2h'3 g2q'5 | d3q'1 c3q'2 d3q'1 | b2h'3 g2q'5 | a2h'4 c3q'2 | b2q'3 c3q'2 d3q'1 | g2h.'5"),
            try Score(id: "course-36b", title: "Musette in D", detail: LKey("Sổ tay Anna Magdalena Bach"), beats: 2, key: 2, bpm: 76,
                      upper: "f a4q'5 g4s'4 f#4s'3 e4s'2 d4s'1 | a4q'5 g4s f#4s e4s d4s | f#4s'3 g4s'4 a4e'5 g4e'4 f#4e'3 | e4e'2 a4e'5 f#4e'3 d4e'1 | p a4q'5 g4s'4 f#4s'3 e4s'2 d4s'1 | a4q'5 g4s f#4s e4s d4s | f#4s'3 g4s'4 a4e'5 g4e'4 f#4e'3 | e4e'2 a4e'5 d4q'1",
                      lower: "f d3e'5 a3e'1 d3e a3e | d3e a3e d3e a3e | f#3s'3 g3s'2 a3e'1 g3e'2 f#3e'3 | e3e'4 a3e'1 f#3e'3 d3e'5 | p d3e'5 a3e'1 d3e a3e | d3e a3e d3e a3e | f#3s'3 g3s'2 a3e'1 g3e'2 f#3e'3 | e3e'4 a3e'1 d3q'5"),
            // 37
            try Score(id: "course-37-visual", title: "", upper: "c5q'3 e5e'5 c5e'3 g4q'1 g4q"),
            try Score(id: "course-37a", title: LKey("Sonatina nhỏ"), bpm: 88,
                      upper: "mf e4h'3 g4h'5 | f4q'4 e4q'3 d4h'2 | e4q'3 c4q'1 g4q'5 e4q'3 | d4w'2 | g4q'5 f4q'4 e4q'3 g4q'5 | f4h'4 c4h'1 | d4q'2 e4q'3 f4q'4 d4q'2 | c4w'1",
                      lower: "p \(alberti.c) | \(alberti.g7) | \(alberti.c) | \(alberti.g7) | \(alberti.c) | \(alberti.f) | \(alberti.g7) | c3e'5 g3e'1 e3e'3 g3e'1 c3h'5"),
            try Score(id: "course-37b", title: "Sonatina op. 36 no. 1", detail: "Muzio Clementi", bpm: 84,
                      upper: "f c5q'3 e5e'5 c5e'3 g4q'1 g4q | c5q'3 e5e'5 c5e'3 g4q'1 g5q'5 | f5e'5 e5e'4 d5e'3 c5e'2 b4e'1 c5e'2 b4e'1 c5e'2 | d5e'3 c5e'2 b4e'1 a4e'3 g4q'2 rq | p c5q'3 e5e'5 c5e'3 g4q'1 g4q | c5q'3 e5e'5 c5e'3 g4q'1 g5q'5 | < f5e'5 e5e'4 d5e'3 c5e'2 b4e'1 c5e'2 b4e'1 c5e'2 | f d5q'3 b4q'1 c5h'2",
                      lower: "c3+g3q'51 rq rh | c3+g3q rq rh | g2+d3q'51 rq g2+d3q rq | g2q'5 rq g3e'1 f3e'2 e3e'3 d3e'4 | c3+g3q'51 rq rh | c3+g3q rq rh | g2+d3q'51 rq g2+d3q rq | g2+d3h'51 c3+g3h'51"),
            // 38
            try Score(id: "course-38-visual", title: "", upper: "(g4e'5 e4e'3 d4e'2 c4e'1) (g4e e4e d4e c4e)"),
            try Score(id: "course-38a", title: LKey("Đồng cỏ"), meter: (6, 8), key: 1, bpm: 84,
                      upper: "mp b4q'3 c5e'4 d5q'5 b4e'3 | c5q'4 a4e'2 c5q'4 a4e'2 | b4q'3 g4e'1 b4q'3 d5e'5 | a4q.'2 rq. | b4q'3 c5e'4 d5q'5 b4e'3 | c5q'4 b4e'3 a4q'2 c5e'4 | b4q'3 c5e'4 a4q.'2 | g4h.'1",
                      lower: "g2+d3h.'51 | c3+g3h.'51 | g2+d3h.'51 | d3+f#3+a3h.'531 | g2+d3h.'51 | c3+g3h.'51 | g2+d3q.'51 d3+f#3+a3q.'531 | g2+d3h.'51"),
            try Score(id: "course-38b", title: "La candeur", detail: "Friedrich Burgmüller", bpm: 92,
                      upper: "p (g4e'5 e4e'3 d4e'2 c4e'1) (g4e e4e d4e c4e) | (c5e'5 a4e'3 g4e'2 f4e'1) (c5e a4e g4e f4e) | (g4e'5 e4e'3 d4e'2 c4e'1 b3e'2 c4e'1 e4e'3 f4e'4) | (g4e'5 e4e'3 d4e'2 c4e'1 b3e'2 c4e'1 d4e'2 e4e'3) | < (g4e'5 f4e'4 e4e'3 d4e'2) (g4e f4e e4e d4e) | (f4e'4 e4e'3 d4e'2 c4e'1) (f4e e4e d4e c4e) | mf (b3e'3 a3e'2 c4e'4 b3e'3 d4e'5 c4e'4 b3e'3 a3e'2 | g3e'1 b3e'2 c4e'3 d4e'1 g4q'4) rq | p (f4e'5 d4e'3 c4e'2 b3e'1) (f4e d4e c4e b3e) | c4h'2 rh",
                      lower: "c3+e3+g3w'531 | c3+f3+a3w'521 | c3+e3+g3w'531~ | c3+e3+g3w | b2+f3+g3w'521 | c3+f3+a3w'521 | d3+f#3w'53 | g2+b2h.'53 rq | b2+f3+g3w'521 | c3+e3+g3h'531 rh"),
            // 39
            try Score(id: "course-39-visual", title: "", upper: "e5q'5 d5q'4 c5q'3 b4q'2",
                      lower: "c3e'5 g3e'1 f3e'2 g3e'1 e3e'3 g3e'1 c3e'5 e3e'3"),
            try Score(id: "course-39a", title: LKey("Bài ca không lời"), bpm: 72,
                      upper: "p e5h'5 c5q'3 b4q'2 | d5h'4 a4h'1 | b4q'2 c5q'3 b4h'2 | a4w'1 | < c5q.'3 d5e'4 c5q'3 a4q'1 | mf d5q.'4 e5e'5 > d5q'4 c5q'3 | b4q'2 c5q'3 b4q'2 g#4q'1 | p a4w'2",
                      lower: "ped a2e'5 c3e'3 e3e'1 c3e'3 a2e c3e e3e c3e | * ped d3e'5 f3e'3 a3e'1 f3e'3 d3e f3e a3e f3e | * ped e2e'5 g#2e'3 b2e'1 g#2e'3 e2e g#2e b2e g#2e | * ped a2e'5 c3e'3 e3e'1 c3e'3 a2h'5 | * ped f2e'5 a2e'3 c3e'1 a2e'3 f2e a2e c3e a2e | * ped d3e'5 f3e'3 a3e'1 f3e'3 d3e f3e a3e f3e | * ped e2e'5 g#2e'3 b2e'1 g#2e'3 e2e g#2e b2e g#2e | * ped a2+e3w'51"),
            try Score(id: "course-39b", title: "Melodie", detail: "Robert Schumann", bpm: 72,
                      upper: "p (e5q'5 d5q'4 c5q'3 b4q'2 | a4e'1 c5e'3 b4e'2 d5e'4 c5q'3 g4q'1) | (g5q'5 f5q'4 e5q'3 c5q'1 | b4q'3 a4q'2 g4q'1) rq | (e5q'5 d5q'4 c5q'3 b4q'2 | a4e'1 c5e'3 b4e'2 d5e'4 c5q'3 g4q'1) | (a5q'5 g5q'4 f5q'3 e5q'2 | d5e'3 f5e'5 b4e'1 d5e'3 c5q'2) rq",
                      lower: "c3e'5 g3e'1 f3e'2 g3e'1 e3e'3 g3e'1 c3e'5 e3e'3 | f3e'2 d3e'4 g3e'1 f3e'2 e3e'3 f3e'2 e3e'3 d3e'4 | e3e'3 g3e'1 d3e'4 g3e'1 c3e'5 g3e'1 e3e'3 g3e'1 | d3e'4 g3e'1 c3e'5 d3e'4 g2h'5 | c3e'5 g3e'1 f3e'2 g3e'1 e3e'3 g3e'1 c3e'5 e3e'3 | f3e'2 d3e'4 g3e'1 f3e'2 e3e'3 f3e'2 e3e'3 d3e'4 | f3e'3 a3e'1 f3e'3 a3e'1 g3e'2 f3e'3 g3e'2 d3e'5 | f3e'3 a3e'1 g3e'2 f3e'3 e3e'4 g3e'2 c3q'5"),
            // 40
            try Score(id: "course-40-visual", title: "", meter: (6, 8), key: 1, upper: "b4e.'3 c5s'4 b4e'3 d5q'5 d5e"),
            try Score(id: "course-40a", title: "Sonata K. 331", detail: LKey("Mozart, dịch sang Sol trưởng"), meter: (6, 8), key: 1, bpm: 60,
                      upper: "p (b4e.'3 c5s'4) b4e'3 d5q'5 d5e | (a4e.'2 b4s'3) a4e'2 c5q'4 c5e | g4q'1 g4e a4q'2 a4e | b4q'3 d5s'5 c5s'4 b4q'3 a4e'2 | (b4e.'3 c5s'4) b4e'3 d5q'5 d5e | (a4e.'2 b4s'3) a4e'2 c5q'4 c5e | g4q'1 a4e'2 b4q'3 c5e^'4 | b4q'3 a4e'2 g4q'1 re",
                      lower: "p g3e.'3 a3s'2 g3e'3 b3q'1 b3e | f#3e.'4 g3s'3 f#3e'4 a3q'2 a3e | e3q'5 e3e f#3q'4 f#3e | g3q'1 c3e'5 d3q.'4 | g3e.'3 a3s'2 g3e'3 b3q'1 b3e | f#3e.'4 g3s'3 f#3e'4 a3q'2 a3e | e3q'5 f#3e'4 g3q'3 c3e'5 | d3q.'4 g2q'5 re"),
            try Score(id: "course-40b", title: "Gymnopédie no. 1", detail: "Erik Satie", beats: 3, key: 2, bpm: 66,
                      upper: "rh. | rh. | pp rq (f#5q'2 a5q'4 | g5q'3 f#5q'2 c#5q'1 | b4q'1 c#5q'2 d5q'3 | a4h.'3) | f#4h.'1~ | f#4h.~ | f#4h.~ | f#4h.",
                      lower: "pp ped \(gymnopedie.g) | * ped \(gymnopedie.d) | * ped \(gymnopedie.g) | * ped \(gymnopedie.d) | * ped \(gymnopedie.g) | * ped \(gymnopedie.d) | * ped \(gymnopedie.g) | * ped \(gymnopedie.d) | * ped \(gymnopedie.g) | * ped \(gymnopedie.d)"),
        ]
    }
}
