/// Lessons 61 to 80 of the course, beyond the first books: two-part counterpoint, 9/8 and 3/8, fast Alberti bass,
/// finger studies in the manner of Czerny, broken chords, cantabile, legato pedal, keys up to four flats and five sharps,
/// a melody in the left hand and harder hand crossing, with short pieces by Bach, Mozart, Brahms and Chopin.
/// Written for Keyra; borrowed tunes are long out of copyright and arranged here in simple form.
extension Course {
    static var fifthLessons: [CourseLesson] {
        [
            CourseLesson(
                id: "course-61", number: 61, title: L("Đối âm hai bè"), summary: L("Hai giai điệu cùng đi, không bè nào chỉ để đệm"),
                paragraphs: [
                    L("Đối âm là khi hai tay cùng hát hai giai điệu riêng. Không tay nào chỉ đệm: mỗi bè đều quan trọng như nhau."),
                    L("Thường một bè đưa ra một câu nhạc ngắn, rồi bè kia nhắc lại, cao hơn hoặc thấp hơn. Câu nhạc ấy gọi là chủ đề."),
                    L("Trong “Hai giọng đuổi nhau”, chùm bốn móc đơn đi lên được chuyền qua lại giữa hai tay. Hãy nghe xem chủ đề đang ở tay nào."),
                    L("Bach viết 15 bản Invention hai bè để dạy con trai học đàn. Đây là bốn ô đầu của Invention số 1 ở Đô trưởng: chủ đề tám móc kép vang ở tay phải, rồi tay trái nhắc lại ngay nửa ô sau. Bè trái ở ô 3–4 được viết gọn, và ô cuối do Keyra thêm để kết bài."),
                ],
                tip: L("Tập từng tay thật kỹ, rồi vừa chơi bè này vừa hát khẽ bè kia."),
                visual: .score(scores["course-61-visual"]!),
                pieces: [scores["course-61a"]!, scores["course-61b"]!]),
            CourseLesson(
                id: "course-62", number: 62, title: L("Điệu bourrée"), summary: L("Hai nốt lấy đà và hai bè độc lập"),
                paragraphs: [
                    L("Bourrée là một điệu nhảy vui của Pháp. Bài luôn bắt đầu bằng hai móc đơn lấy đà, rơi vào phách mạnh của ô đầu."),
                    L("Hai tay thường đi ngược hướng nhau: tay phải đi lên thì tay trái đi xuống. Giữ cả hai bè rõ ràng, như hai người đang trò chuyện."),
                    L("“Bourrée nhỏ” ở Sol trưởng. Tay trái đi từng nốt đen đều đặn như bước chân."),
                    L("Bourrée ở Mi thứ là một chương trong tổ khúc Bach viết cho đàn luýt, và rất được yêu thích trên đàn ghi-ta. Đây là câu nhạc mở đầu; bè trầm đơn giản ở tay trái do Keyra soạn."),
                ],
                tip: L("Đếm “bốn-và” trước khi vào bài: hai nốt lấy đà thật nhẹ, phách một rõ hơn."),
                visual: .score(scores["course-62-visual"]!),
                pieces: [scores["course-62a"]!, scores["course-62b"]!]),
            CourseLesson(
                id: "course-63", number: 63, title: L("Nhịp 9/8"), summary: L("Ba phách lớn, mỗi phách ba móc đơn"),
                paragraphs: [
                    L("Nhịp 9/8 có chín móc đơn trong một ô, chia thành ba nhóm ba. Mỗi nhóm là một phách lớn, dài bằng một nốt đen chấm."),
                    L("Nhịp này giống nhịp 3/4, nhưng mỗi phách lại chia ba thay vì chia hai. Đếm: một-hai-ba, hai-hai-ba, ba-hai-ba."),
                    L("“Vòng xoay ngựa gỗ” ở Fa trưởng: tay trái chơi một nốt cho mỗi phách lớn, tay phải xoay tròn với những nhóm ba móc đơn."),
                    L("“Jesu, Joy of Man's Desiring” là khúc hợp xướng trong cantata BWV 147 của Bach. Dòng móc đơn chảy đều không ngừng, ba nốt một nhóm. Hai ô đầu theo bản gốc; hai ô sau được viết gọn lại để kết."),
                ],
                tip: L("Gõ chân ba lần mỗi ô, và nói “một-hai-ba” trên mỗi tiếng gõ."),
                visual: .score(scores["course-63-visual"]!),
                pieces: [scores["course-63a"]!, scores["course-63b"]!]),
            CourseLesson(
                id: "course-64", number: 64, title: L("Nhịp 3/8"), summary: L("Ba móc đơn, đếm một phách cho cả ô"),
                paragraphs: [
                    L("Nhịp 3/8 có ba móc đơn trong mỗi ô. Ô nhịp rất ngắn, nên khi chơi nhanh ta chỉ đếm một phách cho cả ô."),
                    L("Nốt đen chấm lấp đầy cả ô. Nốt đầu ô nhấn nhẹ, hai nốt sau nhẹ hơn, như “ùm-ba-ba”."),
                    L("“Con quay” có nốt ngắt ở tay phải và kiểu “trầm, hợp âm, hợp âm” ở tay trái, quay tít không ngừng."),
                    L("“Bướm vàng” ở Sol trưởng có những cặp nốt luyến: nốt đầu đặt xuống, nốt sau nhấc lên nhẹ như cánh bướm."),
                ],
                tip: L("Tập chậm với ba tiếng gõ mỗi ô, rồi nhanh dần đến khi chỉ còn cảm thấy một phách."),
                visual: .score(scores["course-64-visual"]!),
                pieces: [scores["course-64a"]!, scores["course-64b"]!]),
            CourseLesson(
                id: "course-65", number: 65, title: L("Bass Alberti nhanh"), summary: L("Hợp âm rải đều và nhẹ dưới giai điệu"),
                paragraphs: [
                    L("Bạn đã gặp bass Alberti ở bài 24: thấp, cao, giữa, cao. Giờ ta chơi nó nhanh hơn, bằng móc kép, hoặc bằng móc đơn ở tốc độ cao."),
                    L("Bí quyết là cổ tay mềm, hơi xoay qua lại, thay vì nhấn mạnh từng ngón. Ngón cái chơi nốt lặp lại thật nhẹ."),
                    L("Trong “Bánh xe nước”, mỗi phách có bốn móc kép ở tay trái. Tay phải hát giai điệu chậm rãi phía trên."),
                    L("“Sonatina Sol trưởng” viết theo kiểu các sonatina cổ điển: giai điệu rõ ràng, tay trái là dòng móc đơn đều như bánh xe."),
                ],
                tip: L("Tay trái luôn nhỏ hơn tay phải một bậc: giai điệu mf thì Alberti chỉ p."),
                visual: .score(scores["course-65-visual"]!),
                pieces: [scores["course-65a"]!, scores["course-65b"]!]),
            CourseLesson(
                id: "course-66", number: 66, title: L("Luyện ngón kiểu Czerny"), summary: L("Móc kép đều trong thế năm ngón"),
                paragraphs: [
                    L("Carl Czerny là học trò của Beethoven và là thầy của Liszt. Ông viết hàng nghìn bài luyện ngón, như tập op. 599 cho người mới học."),
                    L("Hai bài ở đây do Keyra viết theo lối ấy: một hình móc kép lặp lại trong thế năm ngón, với hợp âm đơn giản ở tay kia."),
                    L("“Luyện ngón tay phải” chạy lên xuống từ Đô đến Sol. Bốn móc kép phải đều như hạt chuỗi. Bốn ô sau nhắc lại nhỏ hơn, như tiếng vọng."),
                    L("“Tay trái chạy ngón” đổi vai: tay trái chạy, tay phải chỉ gõ hợp âm ngắn. Ngón 4 và 5 tay trái thường yếu, hãy nghe kỹ chúng."),
                ],
                tip: L("Bật máy đếm nhịp thật chậm. Chỉ tăng tốc khi đã chơi đều được ba lần liền."),
                visual: .score(scores["course-66-visual"]!),
                pieces: [scores["course-66a"]!, scores["course-66b"]!]),
            CourseLesson(
                id: "course-67", number: 67, title: L("Hợp âm rải hai tay"), summary: L("Tay trái bắt đầu, tay phải nối tiếp"),
                paragraphs: [
                    L("Một hợp âm rải có thể trải dài trên cả hai tay: tay trái chơi nốt trầm, tay phải nối tiếp lên cao rồi quay xuống."),
                    L("Chỗ chuyền giữa hai tay phải liền như một tay. Đừng để có khoảng hở hay nốt nào to hẳn lên."),
                    L("“Sóng vỗ bờ” dùng pedal cho mỗi ô, để cả hợp âm vang chung như một con sóng."),
                    L("“Thác nước” là bài luyện ở Sol trưởng, theo lối Czerny: tay phải rải hợp âm lên đến quãng tám rồi đổ xuống, tay trái giữ nốt trầm."),
                ],
                tip: L("Tập riêng chỗ nối: nốt cuối của tay trái và nốt đầu của tay phải."),
                visual: .score(scores["course-67-visual"]!),
                pieces: [scores["course-67a"]!, scores["course-67b"]!]),
            CourseLesson(
                id: "course-68", number: 68, title: L("Giai điệu trên hợp âm lặp"), summary: L("Tay trái đều đặn, tay phải hát"),
                paragraphs: [
                    L("Nhiều bài có tay trái lặp đi lặp lại một hợp âm bằng móc đơn. Tiếng lặp ấy như nhịp tim, giữ cho bài đi đều."),
                    L("Hợp âm lặp phải nhẹ và ngắn. Để ngón tay sát phím, chỉ nhấn từ khớp ngón, không nhấc cả cánh tay."),
                    L("“Chiều làng quê” ở Fa trưởng: tay phải hát giai điệu dài, tay trái gõ tám hợp âm nhỏ mỗi ô."),
                    L("Rondo alla Turca là chương cuối của Sonata K. 331 của Mozart, bắt chước ban nhạc quân đội Thổ Nhĩ Kỳ. Đây là câu mở đầu; tay trái được viết gọn thành nốt trầm và hợp âm lặp."),
                ],
                tip: L("Tập tay trái một mình cho thật đều trước, rồi mới thêm giai điệu."),
                visual: .score(scores["course-68-visual"]!),
                pieces: [scores["course-68a"]!, scores["course-68b"]!]),
            CourseLesson(
                id: "course-69", number: 69, title: L("Cantabile và rubato"), summary: L("Hát trên phím đàn"),
                paragraphs: [
                    L("Cantabile nghĩa là “như hát”. Mỗi nốt nối liền với nốt sau, và câu nhạc có chỗ dâng lên, có chỗ lắng xuống như hơi thở."),
                    L("Rubato là kéo dài một chút vài nốt rồi bù lại ngay sau đó. Tay trái vẫn giữ nhịp đều; chỉ giai điệu được thả lỏng một chút."),
                    L("“Khúc hát dịu dàng” ở Rê trưởng: tay trái rải hợp âm đều, tay phải hát với những vòng luyến dài."),
                    L("Prelude op. 28 số 4 của Chopin gần như chỉ có một nốt Si ngân dài, trong khi hợp âm tay trái chậm rãi đổi màu. Đây là bản rút gọn: hòa âm đơn giản hơn nhiều so với bản gốc, để bạn tập hát nốt ngân trên hợp âm lặp."),
                ],
                tip: L("Hát to giai điệu trước khi chơi. Chỗ nào bạn lấy hơi, chỗ đó câu nhạc nghỉ."),
                visual: .score(scores["course-69-visual"]!),
                pieces: [scores["course-69a"]!, scores["course-69b"]!]),
            CourseLesson(
                id: "course-70", number: 70, title: L("Pedal liền tiếng"), summary: L("Đổi pedal ngay sau khi đổi hợp âm"),
                paragraphs: [
                    L("Ở bài 34, bạn đã giữ pedal cho cả ô. Giờ ta học cách đổi pedal để tiếng đàn liền mà không bị nhòe."),
                    L("Chơi hợp âm mới trước, rồi mới nhả pedal và nhấn lại ngay. Chân đi sau tay một chút, nhờ vậy hai hợp âm nối nhau mà không trộn vào nhau."),
                    L("Trong “Mặt hồ đêm”, pedal đổi ở mỗi nửa ô, theo nốt trầm tay trái."),
                    L("“Khúc nocturne” ở Fa trưởng: tay trái rải hợp âm rộng, chỉ nối liền được nhờ pedal. Đổi pedal ở đầu mỗi ô."),
                ],
                tip: L("Nghe thật kỹ: nếu hai hợp âm nghe đục, bạn đã đổi pedal quá muộn."),
                visual: .score(scores["course-70-visual"]!),
                pieces: [scores["course-70a"]!, scores["course-70b"]!]),
            CourseLesson(
                id: "course-71", number: 71, title: L("La giáng trưởng"), summary: L("Bốn dấu giáng: Si, Mi, La, Rê"),
                paragraphs: [
                    L("La giáng trưởng có bốn dấu giáng: Si giáng, Mi giáng, La giáng và Rê giáng. Gam bắt đầu từ phím đen La giáng."),
                    L("Bàn tay đặt sâu hơn vào trong, gần các phím đen. Ngón cái thường nằm trên phím trắng Đô và Fa."),
                    L("“Hoàng hôn” ở thế tay La giáng: tay phải từ La giáng đến Mi giáng, tay trái giữ quãng năm."),
                    L("Bài hát ru (Wiegenlied) của Johannes Brahms ra đời năm 1868. Bản gốc ở Mi giáng trưởng; ở đây được dịch sang La giáng trưởng, tay trái đung đưa nhẹ như chiếc nôi."),
                ],
                tip: L("Chơi gam La giáng trưởng thật chậm trước khi vào bài, để tay quen bốn phím đen."),
                visual: .score(scores["course-71-visual"]!),
                pieces: [scores["course-71a"]!, scores["course-71b"]!]),
            CourseLesson(
                id: "course-72", number: 72, title: L("Fa thứ"), summary: L("Giọng thứ cùng dấu hóa với La giáng trưởng"),
                paragraphs: [
                    L("Fa thứ có cùng bốn dấu giáng với La giáng trưởng. Nốt Mi thường có thêm dấu bình, để kéo giai điệu về Fa."),
                    L("Thế tay Fa thứ: tay phải từ Fa đến Đô, ngón 3 trên phím đen La giáng. Tay trái giữ Fa và Đô."),
                    L("“Mưa đêm” buồn và chậm. Hãy nghe nốt Mi bình ở ô bảy dẫn giai điệu về Fa."),
                    L("“Dies irae” là bài thánh ca Gregorian từ thế kỷ 13, sau được Berlioz, Liszt và Rachmaninoff dùng lại. Câu hát vang ba lần: ở tay phải, ở tay trái, rồi hai tay cùng chơi."),
                ],
                tip: L("Khi tay trái hát, tay phải chỉ giữ hợp âm thật nhẹ để bè trầm nổi lên."),
                visual: .score(scores["course-72-visual"]!),
                pieces: [scores["course-72a"]!, scores["course-72b"]!]),
            CourseLesson(
                id: "course-73", number: 73, title: L("Si trưởng"), summary: L("Năm dấu thăng"),
                paragraphs: [
                    L("Si trưởng có năm dấu thăng: Fa, Đô, Sol, Rê và La. Chỉ còn Mi và Si là phím trắng."),
                    L("Vì gần hết là phím đen, các ngón dài 2, 3, 4 nằm trên phím đen, ngón cái trên phím trắng Si và Mi. Bàn tay thấy rất thoải mái."),
                    L("“Bầu trời xanh” ở thế tay Si: tay phải từ Si đến Fa thăng, tay trái giữ quãng năm."),
                    L("“Valse Si trưởng” là một bài valse nhỏ: tay trái chơi trầm, hợp âm, hợp âm, tay phải lượn trên các phím đen."),
                ],
                tip: L("Nhìn dấu hóa đầu khuông trước khi chơi, và đọc to năm nốt thăng."),
                visual: .score(scores["course-73-visual"]!),
                pieces: [scores["course-73a"]!, scores["course-73b"]!]),
            CourseLesson(
                id: "course-74", number: 74, title: L("Đô thăng thứ"), summary: L("Bốn dấu thăng, giọng thứ của Mi trưởng"),
                paragraphs: [
                    L("Đô thăng thứ có bốn dấu thăng giống Mi trưởng: Fa, Đô, Sol và Rê. Nốt chủ là phím đen Đô thăng."),
                    L("Beethoven viết Sonata “Ánh trăng” ở giọng này; ở bài 41 bạn đã chơi phần mở đầu, dịch sang La thứ. Đô thăng thứ nghe trầm và sâu."),
                    L("“Lá thu” chơi trong thế tay Đô thăng: tay phải từ Đô thăng đến Sol thăng."),
                    L("“Scarborough Fair” là bài dân ca Anh rất cổ. Giai điệu dùng điệu thức Dorian, nên có nốt La thăng không nằm trong dấu hóa. Tay trái chỉ giữ quãng năm, như tiếng kèn túi."),
                ],
                tip: L("Ngón cái dễ trượt khỏi phím đen; hãy đặt bàn tay tiến sâu vào trong một chút."),
                visual: .score(scores["course-74-visual"]!),
                pieces: [scores["course-74a"]!, scores["course-74b"]!]),
            CourseLesson(
                id: "course-75", number: 75, title: L("Hợp âm rải và dấu lặng"), summary: L("Im lặng cũng là âm nhạc"),
                paragraphs: [
                    L("Hợp âm rải nhanh đi lên như một tiếng gọi. Dấu lặng ngay sau đó phải thật im: nhấc tay khỏi phím đúng lúc."),
                    L("Đếm dấu lặng như đếm nốt. Dấu lặng móc đơn chỉ dài nửa phách, nhưng nếu thiếu nó, câu nhạc mất sức bật."),
                    L("“Hiệu kèn buổi sáng” giống tiếng kèn gọi mọi người thức dậy. Tay trái gõ hợp âm ngắn rồi nghỉ."),
                    L("Mozart viết Eine kleine Nachtmusik (Khúc nhạc đêm nhỏ) năm 1787 cho dàn dây. Bốn ô đầu là tiếng gọi nổi tiếng; ô cuối do Keyra thêm để kết về Sol."),
                ],
                tip: L("Nhấc tay đúng vào dấu lặng, như đang thở ra."),
                visual: .score(scores["course-75-visual"]!),
                pieces: [scores["course-75a"]!, scores["course-75b"]!]),
            CourseLesson(
                id: "course-76", number: 76, title: L("Nốt ngắt kiểu Baroque"), summary: L("Móc đơn nảy nhẹ, móc kép liền và đều"),
                paragraphs: [
                    L("Nhạc thời Baroque thường chơi móc đơn hơi ngắt, còn móc kép thì liền và nhẹ. Nhờ vậy câu nhạc nghe trong và nảy."),
                    L("Hình “một móc đơn, hai móc kép” rất hay gặp. Đếm “một, và-a” để hai móc kép đều nhau."),
                    L("“Chim sáo” ở Sol trưởng nhảy nhót với những nốt ngắt ở cả hai tay."),
                    L("Badinerie là chương cuối Tổ khúc cho dàn nhạc số 2 của Bach, viết cho sáo. Tên bài nghĩa là “trò đùa”. Đây là bốn ô đầu ở Si thứ; ô cuối do Keyra thêm."),
                ],
                tip: L("Móc kép chơi bằng đầu ngón, sát phím; đừng nhấc tay cao."),
                visual: .score(scores["course-76-visual"]!),
                pieces: [scores["course-76a"]!, scores["course-76b"]!]),
            CourseLesson(
                id: "course-77", number: 77, title: L("Giai điệu ở tay trái"), summary: L("Tay trái hát, tay phải đệm"),
                paragraphs: [
                    L("Đôi khi giai điệu nằm ở tay trái, như tiếng đàn cello. Lúc ấy tay phải chỉ đệm những hợp âm nhẹ."),
                    L("Tay trái chơi chắc và liền tiếng, tay phải nhỏ hơn hẳn. Đây là bài tập rất tốt để cân bằng hai tay."),
                    L("Trong “Tiếng đàn cello”, tay phải nghỉ ở phách một rồi chơi hai hợp âm, như một điệu valse chậm."),
                    L("“Người lái đò” ở La thứ, nhịp 6/8: tay trái chèo đều theo giai điệu, tay phải đáp lại sau mỗi phách lớn."),
                ],
                tip: L("Tập tay trái một mình và hát theo, để biết giai điệu muốn đi về đâu."),
                visual: .score(scores["course-77-visual"]!),
                pieces: [scores["course-77a"]!, scores["course-77b"]!]),
            CourseLesson(
                id: "course-78", number: 78, title: L("Bắt chéo tay nâng cao"), summary: L("Tay trái bay lên cao hát giai điệu"),
                paragraphs: [
                    L("Ở bài 55, tay trái vắt qua tay phải để chơi một nốt. Giờ tay trái vừa giữ bè trầm, vừa bay lên hát giai điệu ở trên cao."),
                    L("Nốt tay trái vắt lên được viết ở khuông trên, nhưng vẫn do tay trái chơi. Nhấc tay trái qua phía trên tay phải, không luồn bên dưới."),
                    L("“Ngôi sao trên cao”: tay phải rải hợp âm đều ở giữa, tay trái chơi nốt trầm rồi vắt lên gõ một nốt sáng."),
                    L("“Hai bàn tay nhảy múa” ở Sol trưởng: tay phải chơi hai phách đầu, tay trái chơi nốt trầm rồi vắt qua chơi phách ba ở trên cao."),
                ],
                tip: L("Nhìn trước chỗ tay trái sẽ rơi xuống, rồi mới nhấc tay."),
                visual: .score(scores["course-78-visual"]!),
                pieces: [scores["course-78a"]!, scores["course-78b"]!]),
            CourseLesson(
                id: "course-79", number: 79, title: L("Hai bè trong tay phải"), summary: L("Giai điệu ở ngón ngoài, bè trong ở ngón cái"),
                paragraphs: [
                    L("Ở bài 56, bạn đã giữ hai bè trong một tay. Giờ tay phải hát giai điệu bằng ngón 4 và 5, đồng thời chơi một bè trong chuyển động bằng ngón 1 và 2."),
                    L("Giai điệu có đuôi nốt hướng lên và phải to hơn; bè trong có đuôi nốt hướng xuống và chỉ thì thầm. Đè sâu ngón 4–5, chạm nhẹ ngón 1–2."),
                    L("“Buổi sáng trên đồi”: giai điệu nốt trắng ở trên, bè trong là những nốt đen chuyển động bên dưới."),
                    L("“Khúc ca chiều” ở Sol trưởng đảo lại: bè trong giữ nốt dài, giai điệu đi từng nốt đen."),
                ],
                tip: L("Chơi riêng giai điệu trước với đúng ngón 4–5, rồi thêm bè trong thật nhẹ."),
                visual: .score(scores["course-79-visual"]!),
                pieces: [scores["course-79a"]!, scores["course-79b"]!]),
            CourseLesson(
                id: "course-80", number: 80, title: L("Tốt nghiệp trung cấp"), summary: L("Ôn lại cả đợt bài 61–80"),
                paragraphs: [
                    L("Chúc mừng bạn đã đến bài 80! Hai bài cuối gom lại những gì vừa học: nhịp kép, hợp âm rải, pedal, giọng thứ và sắc thái."),
                    L("“Tarantella nhỏ” là điệu nhảy nhanh của Ý ở nhịp 6/8, giọng La trưởng. Giữ móc đơn nhẹ và đều, nhấn vào hai phách lớn."),
                    L("“Khúc dạo đầu tốt nghiệp” ở Đô thứ: tay trái rải hợp âm rộng với pedal, tay phải hát cantabile, lớn dần rồi nhỏ lại."),
                    L("Sau bài này, bạn có thể tìm đọc bản gốc của Bach, Mozart hay Chopin. Những bài rút gọn trong khóa là cánh cửa để bước vào."),
                ],
                tip: L("Thu âm bài của mình rồi nghe lại như một khán giả."),
                visual: .score(scores["course-80-visual"]!),
                pieces: [scores["course-80a"]!, scores["course-80b"]!]),
        ]
    }

    public static func makeFifthScores() throws -> [Score] {
        /// One chord or note `count` times in a row, with the fingers written on the first only.
        func repeated(_ first: String, _ count: Int) -> String {
            let plain = first.split(separator: "'").first.map(String.init) ?? first
            return ([first] + Array(repeating: plain, count: count - 1)).joined(separator: " ")
        }
        /// The same notes without fingers, for a bar that repeats an earlier one.
        func plain(_ text: String) -> String {
            text.split(separator: " ").map { $0.split(separator: "'").first.map(String.init) ?? String($0) }.joined(separator: " ")
        }
        let alberti16 = (
            c: "c3s'5 g3s'1 e3s'3 g3s'1 c3s g3s e3s g3s",
            g7: "b2s'5 g3s'1 f3s'2 g3s'1 b2s g3s f3s g3s",
            f: "c3s'5 a3s'1 f3s'2 a3s'1 c3s a3s f3s a3s"
        )
        let alberti8 = (
            g: "g2e'5 d3e'1 b2e'3 d3e'1 g2e d3e b2e d3e",
            d7: "f#2e'5 d3e'1 c3e'2 d3e'1 f#2e d3e c3e d3e",
            c: "g2e'5 e3e'1 c3e'3 e3e'1 g2e e3e c3e e3e",
            d: "f#2e'5 d3e'1 a2e'3 d3e'1 f#2e d3e a2e d3e"
        )
        // Lesson 70b: root, fifth, octave, fifth, third, fifth.
        let nocturne = (
            f: "f2e'5 c3e'2 f3e'1 c3e a2e c3e",
            dm: "d2e'5 a2e'2 d3e'1 a2e f2e a2e",
            bb: "bb2e'5 f3e'2 bb3e'1 f3e d3e f3e",
            c7: "c3e'5 g3e'2 bb3e'1 g3e e3e g3e",
            gm: "g2e'5 d3e'2 g3e'1 d3e bb2e d3e"
        )
        // Lesson 80b: the same, over a whole bar.
        let prelude = (
            cm: "c3e'5 g3e'2 c4e'1 g3e eb3e g3e c4e g3e",
            fm: "f2e'5 c3e'2 f3e'1 c3e ab2e c3e f3e c3e",
            g7: "g2e'5 d3e'2 f3e'1 d3e b2e d3e f3e d3e",
            ab: "ab2e'5 eb3e'2 ab3e'1 eb3e c3e eb3e ab3e eb3e"
        )
        let lullaby = (
            ab: "ab2q'5 c3+eb3q'31 c3+eb3q",
            db: "ab2q'5 db3+f3q'31 db3+f3q",
            eb7: "bb2q'5 db3+g3q'31 db3+g3q"
        )
        let waltz = (
            b: "b2q'5 d#3+f#3q'31 d#3+f#3q",
            f7: "c#3q'5 e3+a#3q'31 e3+a#3q",
            e: "b2q'5 e3+g#3q'31 e3+g#3q"
        )
        return [
            // 61
            try Score(id: "course-61-visual", title: "", upper: "c5e'1 d5e'2 e5e'3 c5e'1 g5h'5", lower: "rh c3e'5 d3e'4 e3e'3 c3e'5"),
            try Score(id: "course-61a", title: LKey("Hai giọng đuổi nhau"), bpm: 72,
                      upper: "mf c5e'1 d5e'2 e5e'3 f5e'4 g5q'5 c5q'1 | d5h'2 b4h'1 | e5e'2 f5e'3 g5e'4 a5e'5 g5q'4 e5q'2 | f5q'3 d5q'1 g5h'4 | p e5h'2 g5h'4 | f5e'3 e5e'2 d5e'1 e5e'2 f5q'3 d5q'1 | e5q'2 c5q'1 d5h'2 | c5w'1",
                      lower: "c3h'5 e3h'3 | g2e'5 a2e'4 b2e'3 c3e'2 d3q'1 g2q'5 | c3q'5 e3q'3 g3h'1 | d3e'1 c3e'2 b2e'3 a2e'4 g2h'5 | c3e'5 d3e'4 e3e'3 f3e'2 g3q'1 c3q'5 | d3h'4 b2h'5 | c3q'1 f2q'5 g2h'4 | c2+c3w'51"),
            try Score(id: "course-61b", title: "Invention no. 1", detail: "Johann Sebastian Bach", bpm: 56,
                      upper: "mf rs c5s'1 d5s'2 e5s'3 f5s'4 d5s'2 e5s'3 c5s'1 g5e'4 c6e'5 b5e'4 c6e'5 | d5s'2 g4s'1 a4s'2 b4s'3 c5s'4 a4s'2 b4s'3 g4s'1 d5e'2 g5e'5 f5e'4 g5e'5 | e5s'2 a5s'5 g5s'4 f5s'3 e5s'2 g5s'4 f5s'3 a5s'5 g5s'5 f5s'4 e5s'3 d5s'2 c5s'1 e5s'3 d5s'2 f5s'4 | e5s'5 d5s'4 c5s'3 b4s'2 a4s'1 c5s'3 b4s'2 d5s'4 c5s'3 b4s'2 a4s'1 g4s'2 f#4s'1 a4s'3 g4s'2 b4s'4 | g4w'2",
                      lower: "rh rs c3s'5 d3s'4 e3s'3 f3s'2 d3s'4 e3s'3 c3s'5 | g3e'1 g2e'5 rq rs g3s'4 a3s'3 b3s'2 c4s'1 a3s'3 b3s'2 g3s'4 | c4e'3 b3e'4 c4e'3 d4e'2 e4e'1 g3e'5 a3e'4 b3e'3 | c4e'1 e3e'5 f#3e'4 g3e'3 a3e'2 b3e'1 a3e'2 d3e'5 | g2+g3w'51"),
            // 62
            try Score(id: "course-62-visual", title: "", key: 1, pickup: 1, upper: "e5e'2 f#5e'3 | g5q'4 f#5e'3 e5e'2 d#5q'1"),
            try Score(id: "course-62a", title: LKey("Bourrée nhỏ"), key: 1, pickup: 1, bpm: 84,
                      upper: "mf g4e'1 a4e'2 | b4q'3 a4e'2 g4e'1 d5q'5 g4e'1 a4e'2 | b4q'3 c5e'4 b4e'3 a4q'2 g4e'1 a4e'2 | b4q'3 g4e'1 b4e'3 c5q'4 a4e'2 c5e'4 | d5q'5 c5e'4 a4e'2 g4q'1",
                      lower: "rq | g2q'5 d3q'2 b2q'3 g2q'5 | g2q'5 a2q'4 d3q'1 c3q'2 | b2q'3 g2q'5 a2q'4 d3q'1 | d3q'1 d2q'5 g2q'4"),
            try Score(id: "course-62b", title: "Bourrée in E minor", detail: "Johann Sebastian Bach", key: 1, pickup: 1, bpm: 72,
                      upper: "mf e5e'2 f#5e'3 | g5q'4 f#5e'3 e5e'2 d#5q'1 e5e'2 f#5e'3 | b4q'1 c#5e'2 d#5e'3 e5q'4 d5e'3 c5e'2 | b4q'4 a4e'3 g4e'2 f#4q'1 g4e'2 a4e'3 | b4e'5 a4e'4 g4e'3 f#4e'2 e4q'1",
                      lower: "rq | e3q'1 d3q'2 b2q'4 e3q'1 | g2q'5 a2q'4 c3q'2 b2q'3 | g2q'4 c3q'1 b2q'2 e2q'5 | b2h'1 e2q'5"),
            // 63
            try Score(id: "course-63-visual", title: "", meter: (9, 8), key: -1, upper: "f4e'1 g4e'2 a4e'3 c5q.'5 a4q.'3"),
            try Score(id: "course-63a", title: LKey("Vòng xoay ngựa gỗ"), meter: (9, 8), key: -1, bpm: 84,
                      upper: "mf f4q.'1 a4e'3 g4e'2 a4e'3 c5q.'5 | bb4q'4 a4e'3 g4q'2 f4e'1 g4q.'2 | a4q.'3 c5e'5 bb4e'4 a4e'3 g4q'2 a4e'3 | g4q'2 e4e'1 f4h.'2 | p a4q.'3 c5e'5 a4e'3 f4e'1 g4q.'2 | bb4q'4 a4e'3 g4e'2 a4e'3 bb4e'4 c5q.'5 | a4e'3 bb4e'4 c5e'5 bb4e'4 a4e'3 g4e'2 a4q'3 e4e'1 | f4h.'2 rq.",
                      lower: "f2q.'5 a2q.'3 c3q.'1 | c3q.'1 bb2q.'2 g2q.'4 | f2q.'5 a2q.'3 c3q.'1 | c3q.'1 f2h.'5 | f2q.'5 a2q.'3 c3q.'1 | g2q.'4 bb2q.'2 c3q.'1 | f2q.'5 c3q.'1 c3q. | f2+c3h.'51 rq."),
            try Score(id: "course-63b", title: "Jesu, Joy of Man's Desiring", detail: "Johann Sebastian Bach", meter: (9, 8), key: 1, bpm: 84,
                      upper: "mp g4e'1 a4e'2 b4e'3 d5e'5 c5e'4 c5e'4 e5e'5 d5e'4 d5e'4 | g5e'5 f#5e'4 g5e'5 d5e'3 b4e'2 g4e'1 a4e'2 b4e'3 c5e'4 | d5e'4 e5e'5 d5e'4 c5e'3 b4e'2 a4e'1 b4e'2 g4e'1 a4e'2 | b4e'3 a4e'2 f#4e'1 g4h.'2",
                      lower: "g2q.'3 f#2q.'4 e2q.'5 | b2q.'2 g2q.'4 d3q.'1 | b2q.'3 c3q.'2 d3q.'1 | d3q.'1 g2h.'5"),
            // 64
            try Score(id: "course-64-visual", title: "", meter: (3, 8), upper: "c4e'1 e4e'3 g4e'5 | c4q.'1"),
            try Score(id: "course-64a", title: LKey("Con quay"), meter: (3, 8), bpm: 100,
                      upper: "mf e4e!'3 f4e!'4 g4e!'5 | c4q'1 e4e!'3 | d4e!'2 e4e!'3 f4e!'4 | g4q.'5 | g4e!'5 f4e!'4 e4e!'3 | f4q'4 d4e!'2 | e4e!'3 c4e!'1 d4e!'2 | c4q.'1",
                      lower: "p c3e'5 g3e!'1 g3e! | c3e g3e! g3e! | g2e'5 f3e!'1 f3e! | g2e'5 d3e!'2 g3e!'1 | c3e'5 g3e!'1 g3e! | g2e'5 f3e!'1 f3e! | c3e'5 g3e!'1 g2e!'5 | c3q.'4"),
            try Score(id: "course-64b", title: LKey("Bướm vàng"), meter: (3, 8), key: 1, bpm: 96,
                      upper: "mp b4e'3( a4e'2) g4e!'1 | c5e'4( b4e'3) a4e!'2 | d5e'5( c5e'4) b4e!'3 | a4q.'2 | b4e'3( c5e'4) d5e!'5 | c5e'4( b4e'3) a4e!'2 | a4e'2( b4e'3) a4e!'2 | g4q.'1",
                      lower: "g2e'5 b2+d3e!'31 b2+d3e! | f#2e'5 c3+d3e!'21 c3+d3e! | g2e'5 b2+d3e!'31 b2+d3e! | f#2e'5 c3+d3e!'21 c3+d3e! | g2e'5 b2+d3e!'31 b2+d3e! | e2e'5 g2+c3e!'31 g2+c3e! | f#2e'5 c3+d3e!'21 c3+d3e! | g2+b2+d3q.'531"),
            // 65
            try Score(id: "course-65-visual", title: "", beats: 2, lower: alberti16.c),
            try Score(id: "course-65a", title: LKey("Bánh xe nước"), beats: 2, bpm: 66,
                      upper: "mf e5q'3 g5q'5 | f5e'4 e5e'3 d5q'2 | e5e'3 d5e'2 c5e'1 e5e'3 | c5q'1 f5q'4 | g5q'5 e5q'3 | f5e'4 d5e'2 b4e'1 d5e'2 | c5e'1 e5e'3 d5e'2 b4e'1 | c5h'1",
                      lower: "p \(alberti16.c) | \(alberti16.g7) | \(plain(alberti16.c)) | \(alberti16.f) | \(plain(alberti16.c)) | \(plain(alberti16.g7)) | c3s'5 g3s'1 e3s'3 g3s'1 b2s'5 g3s'1 f3s'2 g3s'1 | c3s'5 g3s'1 e3s'3 g3s'1 c3q'5"),
            try Score(id: "course-65b", title: LKey("Sonatina Sol trưởng"), key: 1, bpm: 96,
                      upper: "mf d5q'5 b4q'3 g4e'1 a4e'2 b4e'3 c5e'4 | d5q'5 a4q'2 c5h'4 | b4e'3 c5e'4 d5e'5 b4e'3 g4h'1 | a4e'2 b4e'3 c5e'4 a4e'2 f#4h'1 | d5q'5 b4q'3 g4e'1 a4e'2 b4e'3 c5e'4 | e5q'5 c5q'3 a4q'2 c5q'4 | b4q'3 d5q'5 a4q'2 c5q'4 | g4h'1 rh",
                      lower: "p \(alberti8.g) | \(alberti8.d7) | \(plain(alberti8.g)) | \(alberti8.d) | \(plain(alberti8.g)) | \(alberti8.c) | g2e'5 d3e'1 b2e'3 d3e'1 f#2e'5 d3e'1 c3e'2 d3e'1 | g2e'5 d3e'1 b2e'3 d3e'1 g2h'5"),
            // 66
            try Score(id: "course-66-visual", title: "", beats: 2, upper: "c5s'1 d5s'2 e5s'3 f5s'4 g5s'5 f5s'4 e5s'3 d5s'2"),
            try Score(id: "course-66a", title: LKey("Luyện ngón tay phải"), beats: 2, bpm: 63,
                      upper: "f c5s'1 d5s'2 e5s'3 f5s'4 g5s'5 f5s'4 e5s'3 d5s'2 | f5s e5s d5s e5s f5s g5s f5s d5s | e5s f5s g5s f5s e5s d5s c5s e5s | d5e'2 g5e'5 d5q'2 | p c5s'1 d5s'2 e5s'3 f5s'4 g5s'5 f5s'4 e5s'3 d5s'2 | f5s e5s d5s e5s f5s g5s f5s d5s | e5s g5s f5s e5s d5s f5s e5s d5s | c5h",
                      lower: "c3q'5 e3+g3q'31 | b2q'5 f3+g3q'21 | c3q'5 e3+g3q'31 | g2q'5 b2+d3q'31 | c3q'5 e3+g3q'31 | b2q'5 f3+g3q'21 | c3+g3q'51 b2+f3q'52 | c3+e3+g3h'531"),
            try Score(id: "course-66b", title: LKey("Tay trái chạy ngón"), beats: 2, key: 1, bpm: 60,
                      upper: "p g4+b4+d5q!'135 g4+b4+d5q! | g4+b4+d5q! g4+b4+d5q! | f#4+a4+c5q!'124 f#4+a4+c5q! | g4+b4+d5q!'135 g4+b4+d5q! | g4+c5+e5q!'135 g4+c5+e5q! | g4+b4+d5q!'135 g4+b4+d5q! | f#4+a4+c5q!'124 f#4+a4+c5q! | g4+b4+d5h'135",
                      lower: "mf g2s'5 a2s'4 b2s'3 c3s'2 d3s'1 c3s'2 b2s'3 a2s'4 | b2s c3s d3s c3s b2s a2s g2s a2s | a2s b2s c3s d3s c3s b2s a2s b2s | g2s b2s d3s b2s g2s a2s b2s c3s | c3s b2s a2s g2s a2s b2s c3s d3s | b2s a2s g2s a2s b2s c3s d3s b2s | c3s b2s a2s b2s c3s d3s c3s a2s | g2h'5"),
            // 67
            try Score(id: "course-67-visual", title: "", upper: "rq c4e'1 e4e'2 g4e'3 c5e'5 g4e'3 e4e'2", lower: "ped c3e'5 g3e'2 rh."),
            try Score(id: "course-67a", title: LKey("Sóng vỗ bờ"), bpm: 72,
                      upper: "rq p c4e'1 e4e'2 g4e'3 c5e'5 g4e'3 e4e'2 | rq c4e'1 e4e'2 a4e'4 c5e'5 a4e'4 e4e'2 | rq c4e'1 f4e'2 a4e'4 c5e'5 a4e'4 f4e'2 | rq b3e'1 d4e'2 g4e'4 b4e'5 g4e'4 d4e'2 | rq c4e'1 e4e'2 g4e'3 c5e'5 g4e'3 e4e'2 | rq c4e'1 f4e'2 a4e'4 c5e'5 a4e'4 f4e'2 | rq b3e'1 d4e'2 f4e'3 b4e'5 f4e'3 d4e'2 | rq c4e'1 e4e'2 g4e'3 c5q.'5",
                      lower: "p ped c3e'5 g3e'2 rh. | * ped a2e'5 e3e'2 rh. | * ped f2e'5 c3e'2 rh. | * ped g2e'5 d3e'2 rh. | * ped c3e'5 g3e'2 rh. | * ped f2e'5 c3e'2 rh. | * ped g2e'5 d3e'2 rh. | * ped c3e'5 g3e'2 rh."),
            try Score(id: "course-67b", title: LKey("Thác nước"), beats: 3, key: 1, bpm: 88,
                      upper: "mf g4e'1 b4e'2 d5e'3 g5e'5 d5e'3 b4e'2 | g4e'1 c5e'2 e5e'3 g5e'5 e5e'3 c5e'2 | f#4e'1 a4e'2 d5e'4 f#5e'5 d5e'4 a4e'2 | g4e'1 b4e'2 d5e'3 b4e'2 g4q'1 | g4e'1 b4e'2 e5e'4 g5e'5 e5e'4 b4e'2 | a4e'1 c5e'2 e5e'3 a5e'5 e5e'3 c5e'2 | f#4e'1 a4e'2 c5e'3 a4e'2 f#4e'1 a4e'2 | g4h.'1",
                      lower: "ped g2h.'5 | * ped c3h.'4 | * ped d3h.'3 | * ped g2h.'5 | * ped e2h.'5 | * ped a2h.'4 | * ped d3h.'2 | * ped g2h.'5"),
            // 68
            try Score(id: "course-68-visual", title: "", upper: "e5h'5 d5h'4", lower: "\(repeated("c3+g3e'51", 4)) \(repeated("b2+g3e'51", 4))"),
            try Score(id: "course-68a", title: LKey("Chiều làng quê"), key: -1, bpm: 80,
                      upper: "mf a4h'3 c5q'5 a4q'3 | g4q.'2 a4e'3 bb4q'4 g4q'2 | a4q'3 f4q'1 c5h'5 | g4w'2 | bb4h'4 a4q'3 g4q'2 | a4h'3 f4h'1 | g4q'2 a4q'3 g4q'2 e4q'1 | f4w'2",
                      lower: "p \(repeated("a2+c3+f3e'521", 8)) | \(repeated("g2+bb2+e3e'531", 8)) | \(repeated("a2+c3+f3e", 8)) | \(repeated("g2+c3+e3e'521", 8)) | \(repeated("bb2+d3+f3e'531", 8)) | \(repeated("a2+c3+f3e'521", 8)) | \(repeated("g2+bb2+e3e", 8)) | a2+c3+f3h'521 rh"),
            try Score(id: "course-68b", title: "Rondo alla Turca", detail: "Wolfgang Amadeus Mozart", beats: 2, pickup: 1, bpm: 60,
                      upper: "p b4s'3 a4s'2 g#4s'1 a4s'2 | c5e'4 re d5s'3 c5s'2 b4s'1 c5s'2 | e5e'4 re f5s'3 e5s'2 d#5s'1 e5s'2 | b5s'4 a5s'3 g#5s'2 a5s'3 b5s'4 a5s'3 g#5s'2 a5s'3 | f c6q'5 a5e'3 c6e'5 | b5e'4 a5e'3 g5e'2 a5e'3 | b5e'4 a5e'3 g5e'2 a5e'3 | b5e'5 a5e'4 g5e'3 f#5e'2 | e5q'1",
                      lower: "rq | a2e'5 c3+e3e'31 c3+e3e c3+e3e | a2e c3+e3e c3+e3e c3+e3e | e2e'5 g#2+b2e'31 g#2+b2e g#2+b2e | a2e'5 c3+e3e'31 c3+e3e c3+e3e | e2e'5 g2+b2e'31 g2+b2e g2+b2e | g2e'5 b2+d3e'31 b2+d3e b2+d3e | b2e'5 d#3+f#3e'31 d#3+f#3e d#3+f#3e | e2+b2q'51"),
            // 69
            try Score(id: "course-69-visual", title: "", upper: "e5h'3( d5q'2 c5q'1)"),
            try Score(id: "course-69a", title: LKey("Khúc hát dịu dàng"), key: 2, bpm: 66,
                      upper: "p a4h'3( f#4q'1 a4q'3 | d5h'5 b4h'4) | g4q'2( b4q'4 a4q'3 g4q'2 | f#4q'2 g4q'3 e4h'1) | < a4q'1( d5q'3 f#5h'5 | mf e5q'4 d5q'3 b4h'1) | > e5q'5( d5q'4 c#5q'3 e5q'5 | p d5w'4)",
                      lower: "d3e'5 a3e'2 d4e'1 a3e'2 d3e a3e d4e a3e | g2e'5 d3e'2 g3e'1 d3e'2 g2e d3e g3e d3e | e2e b2e e3e b2e e2e b2e e3e b2e | a2e e3e g3e e3e a2e e3e g3e e3e | d3e a3e d4e a3e d3e a3e d4e a3e | e2e b2e e3e b2e g2e d3e g3e d3e | a2e e3e g3e e3e a2e e3e g3e e3e | d3e a3e d4e a3e d3h"),
            try Score(id: "course-69b", title: "Prelude op. 28 no. 4", detail: LKey("Phỏng theo Chopin, rút gọn"), key: 1, pickup: 0.5, bpm: 50,
                      upper: "p b4e'2 | b4h.'2 c5e'3 b4e'2 | b4w'2 | b4h.'2 c5e'3 b4e'2 | a4w'1 | a4h.'2 b4e'3 a4e'2 | g4w'1 | f#4h.'2 g4e'3 f#4e'2 | e4h.'1 re",
                      lower: "re | \(repeated("g3+b3+e4e'521", 8)) | \(repeated("f#3+a3+d#4e'521", 8)) | \(repeated("g3+b3+e4e'521", 8)) | \(repeated("e3+a3+c4e'521", 8)) | \(repeated("f#3+a3+c4e'421", 8)) | \(repeated("g3+b3+d4e'521", 8)) | \(repeated("f#3+a3+d#4e'521", 8)) | e3+g3+b3h.'531 re"),
            // 70
            try Score(id: "course-70-visual", title: "", upper: "e5h'5 c5h'3", lower: "ped a2+e3h'51 * ped f2+c3h'51"),
            try Score(id: "course-70a", title: LKey("Mặt hồ đêm"), bpm: 60,
                      upper: "mp e5h'5 c5h'3 | d5h'4 b4h'2 | c5h'3 a4h'1 | b4w'2 | e5h'5 c5h'3 | f5h'5 d5h'3 | c5h'3 b4h'2 | a4w'1",
                      lower: "ped a2+e3h'51 * ped f2+c3h'51 | * ped d2+a2h'51 * ped e2+b2h'51 | * ped a2+e3h'51 * ped f2+c3h'51 | * ped e2+b2w'51 | * ped a2+e3h'51 * ped c3+g3h'51 | * ped d2+a2h'51 * ped g2+d3h'51 | * ped f2+c3h'51 * ped e2+b2h'51 | * ped a2+e3w'51"),
            try Score(id: "course-70b", title: LKey("Khúc nocturne"), beats: 3, key: -1, bpm: 66,
                      upper: "p c5h'5 a4e'3 bb4e'4 | a4h'3 f4q'1 | d5h'5 c5e'4 bb4e'3 | c5q'4 bb4q'3 g4q'1 | < a4q'1 c5q'2 f5q'5 | mf > d5h'4 bb4q'2 | g4q'1 c5q'4 bb4q'3 | p a4h.'2",
                      lower: "pp ped \(nocturne.f) | * ped \(nocturne.dm) | * ped \(nocturne.bb) | * ped \(nocturne.c7) | * ped \(plain(nocturne.f)) | * ped \(nocturne.gm) | * ped \(plain(nocturne.c7)) | * ped f2+c3+f3h.'521"),
            // 71
            try Score(id: "course-71-visual", title: "", key: -4, upper: "ab4q'1 bb4q'2 c5q'3 db5q'4"),
            try Score(id: "course-71a", title: LKey("Hoàng hôn"), key: -4, bpm: 80,
                      upper: "mf c5q'3 eb5q'5 c5q'3 ab4q'1 | db5h'4 bb4h'2 | c5q'3 bb4q'2 ab4q'1 c5q'3 | bb4w'2 | c5q'3 eb5q'5 c5q'3 ab4q'1 | p db5q'4 eb5q'5 db5q'4 c5q'3 | bb4q'2 c5q'3 bb4q'2 g4q'1 | ab4w'2",
                      lower: "ab2+eb3w'51 | db3+ab3h'51 eb3+bb3h'51 | ab2+eb3w'51 | eb2+bb2w'51 | ab2+eb3w'51 | db3+ab3w'51 | eb2+bb2h'51 eb2+db3h'51 | ab2+eb3w'51"),
            try Score(id: "course-71b", title: "Wiegenlied", detail: LKey("Brahms, dịch sang La giáng trưởng"), beats: 3, key: -4, pickup: 1, bpm: 72,
                      upper: "p c4e'1 c4e | eb4q.'3 c4e'1 c4q | eb4h'3 c4e'1 eb4e'3 | ab4q'5 g4q.'4 f4e'3 | f4q'3 eb4q'2 bb3e'1 c4e'2 | db4q'3 bb3q'1 bb3e c4e'2 | db4h'3 bb3e'1 db4e'3 | g4e'4 f4e'3 eb4q'2 g4q'4 | ab4h'5",
                      lower: "rq | \(lullaby.ab) | \(plain(lullaby.ab)) | \(lullaby.db) | \(lullaby.eb7) | \(plain(lullaby.eb7)) | \(plain(lullaby.eb7)) | \(plain(lullaby.eb7)) | ab2+eb3h'51"),
            // 72
            try Score(id: "course-72-visual", title: "", key: -4, upper: "f4q'1 ab4q'3 g4q'2 e4q'1"),
            try Score(id: "course-72a", title: LKey("Mưa đêm"), key: -4, bpm: 72,
                      upper: "p f4q'1 ab4q'3 c5q'5 ab4q'3 | bb4q'4 ab4q'3 g4q'2 f4q'1 | ab4q'3 c5q'5 bb4q'4 ab4q'3 | g4w'2 | f4q'1 ab4q'3 c5h'5 | bb4h'4 ab4q'3 g4q'2 | g4q'2 e4q'1 f4q'2 g4q'3 | f4w'2",
                      lower: "f2+c3w'51 | bb2+f3h'51 c3+g3h'51 | f2+c3h'51 db3+ab3h'51 | c3+g3w'51 | f2+c3w'51 | bb2+f3h'51 c3+g3h'51 | c3+g3w'51 | f2+c3w'51"),
            try Score(id: "course-72b", title: "Dies irae", detail: LKey("Thánh ca Gregorian"), key: -4, bpm: 60,
                      upper: "p ab4q'4 g4q'3 ab4q'4 f4q'2 | g4q'3 eb4q'1 f4h'2 | mp c5+f5w'15 | bb4+eb5h'14 c5+f5h'15 | f ab4q'4 g4q'3 ab4q'4 f4q'2 | g4q'3 eb4q'1 f4h'2 | pp f4+c5w'15",
                      lower: "f2+c3w'51 | eb2+bb2h'51 f2+c3h'51 | ab3q'1 g3q'2 ab3q'1 f3q'3 | g3q'2 eb3q'4 f3h'3 | ab2q'1 g2q'2 ab2q'1 f2q'3 | g2q'2 eb2q'4 f2h'3 | f2+c3w'51"),
            // 73
            try Score(id: "course-73-visual", title: "", key: 5, upper: "b4q'1 c#5q'2 d#5q'3 f#5q'5"),
            try Score(id: "course-73a", title: LKey("Bầu trời xanh"), key: 5, bpm: 84,
                      upper: "mf d#5q'3 f#5q'5 d#5q'3 b4q'1 | e5q'4 d#5q'3 c#5h'2 | d#5q'3 e5q'4 f#5q'5 d#5q'3 | c#5w'2 | b4q'1 d#5q'3 f#5h'5 | e5q'4 d#5q'3 c#5q'2 e5q'4 | c#5q'2 d#5q'3 c#5q'2 a#4q'1 | b4w'2",
                      lower: "b2+f#3w'51 | e2+b2h'51 f#2+c#3h'51 | b2+f#3w'51 | f#2+c#3w'51 | b2+f#3w'51 | e2+b2w'51 | f#2+c#3h'51 f#2+e3h'51 | b2+f#3w'51"),
            try Score(id: "course-73b", title: LKey("Valse Si trưởng"), beats: 3, key: 5, bpm: 92,
                      upper: "mf f#5h'5 d#5q'3 | e5q'4 d#5q'3 c#5q'2 | b4q'1 c#5q'2 d#5q'3 | c#5h.'2 | f#5h'5 d#5q'3 | e5q'2 g#5q'5 e5q'2 | d#5q'3 c#5q'2 a#4q'1 | b4h.'2",
                      lower: "\(waltz.b) | \(waltz.f7) | \(plain(waltz.b)) | \(plain(waltz.f7)) | \(plain(waltz.b)) | \(waltz.e) | \(plain(waltz.f7)) | b2+f#3h.'51"),
            // 74
            try Score(id: "course-74-visual", title: "", key: 4, upper: "c#5q'1 d#5q'2 e5q'3 g#5q'5"),
            try Score(id: "course-74a", title: LKey("Lá thu"), beats: 3, key: 4, bpm: 76,
                      upper: "mp e5q'3 d#5q'2 c#5q'1 | c#5q'1 e5q'3 f#5q'4 | f#5h'4 d#5q'2 | e5h.'3 | g#5q'5 f#5q'4 e5q'3 | f#5h'4 e5q'3 | d#5q'2 e5q'3 d#5q'2 | c#5h.'1",
                      lower: "c#3+g#3h.'51 | a2+e3h.'51 | b2+f#3h.'51 | c#3+g#3h.'51 | c#3+g#3h.'51 | f#2+c#3h.'51 | g#2+d#3h.'51 | c#3+g#3h.'51"),
            try Score(id: "course-74b", title: "Scarborough Fair", detail: LKey("Dân ca Anh"), beats: 3, key: 4, bpm: 80,
                      upper: "mp c#4h'1 c#4q | g#4h'5 g#4q | d#4q.'2 e4e'3 d#4q'2 | c#4h.'1 | rq g#4q'2 b4q'4 | c#5h'5 b4q'4 | g#4q'2 a#4q'3 f#4q'1 | g#4h.'2",
                      lower: "c#3+g#3h.'51 | c#3+g#3h. | b2+f#3h.'51 | c#3+g#3h.'51 | c#3+g#3h. | a2+e3h.'51 | f#2+c#3h.'51 | c#3+g#3h.'51"),
            // 75
            try Score(id: "course-75-visual", title: "", key: 1, upper: "g4q'5 re d4e'1 g4q'5 re d4e'1"),
            try Score(id: "course-75a", title: LKey("Hiệu kèn buổi sáng"), bpm: 96,
                      upper: "f c5q'2 re g4e'1 c5q'2 re e5e'3 | g5q'5 re e5e'3 c5h'2 | b4q'2 re g4e'1 b4q'2 re d5e'4 | f5q'5 re d5e'3 b4h'1 | c5q'2 re g4e'1 c5q'2 re e5e'3 | g5q'5 e5q'3 c5q'2 e5q'3 | d5q'3 f5q'5 b4q'1 d5q'3 | c5q'2 rq rh",
                      lower: "c3+g3q'51 rq c3+g3q rq | c3+g3q rq c3+e3q'53 rq | g2+d3q'51 rq g2+d3q rq | b2+f3q'52 rq g2+d3q'51 rq | c3+g3q'51 rq c3+g3q rq | c3+e3q'53 rq c3+g3q'51 rq | g2+d3q'51 rq g2+f3q'51 rq | c3+g3q'51 rq rh"),
            try Score(id: "course-75b", title: "Eine kleine Nachtmusik", detail: "Wolfgang Amadeus Mozart", key: 1, bpm: 100,
                      upper: "f g5q'5 re d5e'1 g5q'5 re d5e'1 | g5e'3 d5e'1 g5e'3 b5e'4 d6q'5 rq | c6q'5 re a5e'3 c6q'5 re a5e'3 | c6e'5 a5e'3 f#5e'2 a5e'3 d5q'1 rq | g5h'4 rh",
                      lower: "g2+d3q'51 rq g2+d3q rq | g2+d3q rq b2+d3q'31 rq | d3+f#3q'31 rq d3+f#3q rq | d3+f#3q rq d2+a2q'51 rq | g2+d3h'51 rh"),
            // 76
            try Score(id: "course-76-visual", title: "", beats: 2, key: 1, upper: "g4e!'1 b4s'3 a4s'2 g4e!'1 d5e!'5"),
            try Score(id: "course-76a", title: LKey("Chim sáo"), beats: 2, key: 1, bpm: 72,
                      upper: "mf g4e!'1 b4s'3 a4s'2 g4e!'1 d5e!'5 | c5e!'4 a4s'2 b4s'3 c5e!'4 a4e!'2 | b4e!'3 d5s'5 c5s'4 b4e!'3 g4e!'1 | a4e!'2 d5e!'5 a4q'2 | g4e!'1 b4s'3 a4s'2 g4e!'1 d5e!'5 | c5e!'4 b4s'3 a4s'2 b4e!'3 c5e!'4 | d5e!'5 c5s'4 b4s'3 a4e!'2 f#4e!'1 | g4q'1 rq",
                      lower: "g2q!'5 d3q!'1 | f#2q!'5 d3q!'1 | g2q!'5 d3q!'1 | d3q!'1 d2q!'5 | g2q!'5 d3q!'1 | c3q!'1 g2q!'5 | d3q!'1 c3q!'2 | g2q'5 rq"),
            try Score(id: "course-76b", title: "Badinerie", detail: "Johann Sebastian Bach", beats: 2, key: 2, bpm: 60,
                      upper: "mf b5e'4 d6s'5 b5s'4 f#5e'1 b5s'4 f#5s'1 | d5e'2 f#5s'4 d5s'2 b4q'1 | f#4s'1 b4s'2 d5s'4 b4s'2 c#5s'3 b4s'2 c#5s'3 b4s'2 | a#4s'1 c#5s'2 e5s'4 c#5s'2 d5e'3 b4e'1 | c#5e'2 a#4e'1 b4q'2",
                      lower: "b2q!'1 f#2q!'5 | d3q!'1 b2q!'3 | b2q!'3 a#2q!'4 | f#2q!'5 b2q!'2 | f#2q!'5 b2q'1"),
            // 77
            try Score(id: "course-77-visual", title: "", beats: 3, upper: "rq e4+g4q'24 e4+g4q", lower: "c3q'5 e3q'3 g3q'1"),
            try Score(id: "course-77a", title: LKey("Tiếng đàn cello"), beats: 3, bpm: 80,
                      upper: "p rq e4+g4q'24 e4+g4q | rq f4+a4q'24 e4+g4q'13 | rq c4+g4q'14 b3+f4q'14 | rq d4+g4q'14 d4+g4q | rq e4+g4q'24 e4+g4q | rq a4+c5q'24 a4+c5q | rq d4+f4q'13 d4+f4q | rq b3+f4q'14 c4+e4q'13",
                      lower: "mf c3q'5 e3q'3 g3q'1 | a3h'1 g3q'2 | f3q'3 e3q'4 d3q'5 | g3h.'1 | c3q'5 e3q'3 g3q'1 | f3q'3 a3q'2 c4q'1 | b3q'1 a3q'2 f3q'4 | e3q'3 d3q'4 c3q'5"),
            try Score(id: "course-77b", title: LKey("Người lái đò"), meter: (6, 8), bpm: 88,
                      upper: "p re c4+e4e'13 c4+e4e re c4+e4e c4+e4e | re d4+f4e'24 d4+f4e re b3+e4e'13 b3+e4e | re c4+e4e'13 c4+e4e re d4+f4e'24 d4+f4e | re b3+e4e'13 b3+e4e re b3+e4e b3+e4e | re c4+e4e'13 c4+e4e re c4+e4e c4+e4e | re d4+f4e'24 d4+f4e re d4+f4e d4+f4e | re c4+e4e'13 c4+e4e re b3+e4e'13 b3+e4e | re c4+e4e'13 c4+e4e a3+c4+e4q.'124",
                      lower: "mp a2q'5 c3e'3 e3q.'1 | d3q.'2 b2q.'4 | a2q'5 c3e'3 d3q.'2 | e3q.'1 e2q.'5 | c3q.'3 e3q.'1 | f3q.'1 d3q.'3 | c3q.'2 e2q.'5 | a2h.'4"),
            // 78
            try Score(id: "course-78-visual", title: "", upper: "c4e'1 e4e'2 g4e'4 e4e'2 c4e e4e g4e e4e", lower: "c3h'5 g5h'2@x"),
            try Score(id: "course-78a", title: LKey("Ngôi sao trên cao"), bpm: 72,
                      upper: "mp c4e'1 e4e'2 g4e'4 e4e'2 c4e e4e g4e e4e | c4e'1 f4e'2 a4e'4 f4e'2 c4e f4e a4e f4e | b3e'1 d4e'2 g4e'4 d4e'2 b3e d4e g4e d4e | c4e'1 e4e'2 g4e'4 e4e'2 c4e e4e g4e e4e | c4e'1 e4e'2 a4e'4 e4e'2 c4e e4e a4e e4e | c4e'1 f4e'2 a4e'4 f4e'2 c4e f4e a4e f4e | b3e'1 d4e'2 f4e'3 d4e'2 b3e d4e f4e d4e | c4+e4+g4w'124",
                      lower: "c3h'5 g5h'2@x | f2h'5 a5h'2@x | g2h'5 b5h'2@x | c3h'5 c6h'2@x | a2h'5 e5h'2@x | d3h'5 f5h'2@x | g2h'5 d5h'2@x | c3h'5 c5h'2@x"),
            try Score(id: "course-78b", title: LKey("Hai bàn tay nhảy múa"), beats: 3, key: 1, bpm: 88,
                      upper: "mf b4q'3 d5q'5 rq | c5q'4 a4q'2 rq | a4q'2 c5q'4 rq | b4h'3 rq | g4q'1 b4q'3 rq | a4q'2 c5q'4 rq | d5q'5 c5q'4 rq | b4h.'3",
                      lower: "g2q'5 rq g5q'2@x | c3q'5 rq e5q'2@x | d3q'5 rq f#5q'2@x | g2q'5 rq d5q'2@x | e2q'5 rq e5q'2@x | a2q'5 rq a5q'2@x | d3q'5 rq f#5q'2@x | g2+d3h.'51"),
            // 79
            try Score(id: "course-79-visual", title: "", upper: "e5h'4 f5h'5", upper2: "c5q'2 g4q'1 a4q'1 c5q'2"),
            try Score(id: "course-79a", title: LKey("Buổi sáng trên đồi"), bpm: 72,
                      upper: "mp e5h'4 f5h'5 | e5h'4 d5h'3 | c5h'4 e5h'5 | d5w'4 | e5h'4 f5h'5 | g5h'5 a5h'5 | g5h'5 f5h'4 | e5w'4",
                      lower: "c3h'5 f3h'2 | c3h'4 g2h'5 | a2h'5 c3h'3 | g2w'5 | c3h'5 f3h'2 | c3h'4 f2h'5 | g2w'5 | c2+c3w'51",
                      upper2: "c5q'2 g4q'1 a4q'1 c5q'2 | g4q c5q b4q g4q | e4q a4q g4q c5q | g4q b4q f4q b4q | c5q g4q a4q c5q | e5q c5q f5q c5q | b4q d5q b4q d5q | c5w"),
            try Score(id: "course-79b", title: LKey("Khúc ca chiều"), beats: 3, key: 1, bpm: 80,
                      upper: "mp b4q'3 c5q'4 d5q'5 | e5h'5 d5q'4 | b4q'4 a4q'3 g4q'2 | a4h.'3 | b4q'3 c5q'4 d5q'5 | e5q'5 d5q'4 c5q'3 | b4q'3 a4h'2 | g4h.'2",
                      lower: "g2h.'5 | c3h'5 d3q'4 | g2h.'5 | d3h.'3 | g2h.'5 | c3h'4 a2q'5 | d3h.'3 | g2h.'5",
                      upper2: "g4h.'1 | g4h'1 f#4q'1 | d4h.'1 | f#4h.'1 | g4h.'1 | g4h'1 a4q'2 | g4q'1 f#4h'1 | d4h.'1"),
            // 80
            try Score(id: "course-80-visual", title: "", meter: (6, 8), key: 3, upper: "a4e'1 c#5e'3 e5e'5 a4q.'1"),
            try Score(id: "course-80a", title: LKey("Tarantella nhỏ"), meter: (6, 8), key: 3, bpm: 100,
                      upper: "f a4e'1 c#5e'3 e5e'5 c#5e'3 a4e'1 c#5e'3 | b4e'2 d5e'4 e5e'5 d5e'4 b4e'2 d5e'4 | c#5e'3 e5e'5 c#5e'3 a4q.'1 | b4e'2 c#5e'3 d5e'4 e5q.'5 | p a4e'1 d5e'3 f#5e'5 d5e'3 a4e'1 d5e'3 | c#5e'2 e5e'4 c#5e'2 a4q.'1 | b4e'2 d5e'4 b4e'2 g#4e'1 b4e'2 d5e'4 | f c#5e'3 b4e'2 g#4e'1 a4q.'2",
                      lower: "a2q.'5 c#3+e3q.'31 | e2q.'5 b2+d3q.'21 | a2q.'5 c#3+e3q.'31 | e2q.'5 g#2+b2q.'31 | d3q.'5 f#3+a3q.'31 | a2q.'5 c#3+e3q.'31 | e2q.'5 b2+d3q.'21 | e2q.'5 a2+e3q.'41"),
            try Score(id: "course-80b", title: LKey("Khúc dạo đầu tốt nghiệp"), key: -3, bpm: 72,
                      upper: "mp g4q'1 c5q'3 eb5h'5 | d5q'4 c5q'3 ab4h'1 | b4q'2 c5q'3 d5q'4 f5q'5 | eb5h'4 c5h'2 | < c5q'1 eb5q'2 ab5h'5 | f g5q'4 f5q'3 eb5q'2 c5q'1 | > f5q'5 d5q'3 b4q'2 d5q'3 | p c5w'1",
                      lower: "p ped \(prelude.cm) | * ped \(prelude.fm) | * ped \(prelude.g7) | * ped \(plain(prelude.cm)) | * ped \(prelude.ab) | * ped \(plain(prelude.fm)) | * ped \(plain(prelude.g7)) | * ped c3e'5 g3e'2 c4e'1 g3e'2 c3h'5"),
        ]
    }
}
