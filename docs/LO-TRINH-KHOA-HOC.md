# Lộ trình khóa học piano của Keyra

File này ghi lại khóa học đã làm đến đâu và các phần nên làm tiếp. Người hoặc agent làm tiếp chỉ cần đọc file này.
Mỗi khi xong một đợt, **cập nhật file này** (mục "Đã xong" và "Làm tiếp").

Cập nhật lần cuối: 23/12/2026, sau đợt 4.

## Khóa học là gì

Khóa cho người mới học, do Keyra tự soạn. Nó đi theo **kiểu trình tự** của các giáo trình piano cổ điển của Pháp (như Méthode Rose): mỗi bài chỉ thêm một ý mới, học thế tay năm ngón trước, rồi đọc nốt, đếm phách và chơi hai tay.

**Khóa học không chép Méthode Rose.** Sách vẫn còn bản quyền và nhóm cũng không có sách trong tay. Lời giảng và bài tập do Keyra tự viết. Bản nhạc mượn chỉ dùng dân ca và nhạc cổ điển đã hết bản quyền, và do Keyra tự soạn lại cho dễ chơi.

Mức phủ ước lượng (chưa đối chiếu với sách thật):
- khoảng 90% kiến thức của Méthode Rose năm 1;
- khoảng 50% kiến thức năm 2;
- khoảng 10–15% kiến thức năm 3;
- tổng cộng khoảng 50% kiến thức của cả bộ;
- về lượng bài luyện thì ít hơn nhiều, khoảng 30–40%.

## Đã xong

### Đợt 1 (bài 1–10), commit `8726a32`

Các bài:
1. tư thế, Đô giữa;
2. Đô Rê Mi;
3. thế Đô;
4. đếm phách;
5. tay trái và khóa Fa;
6. hỏi đáp;
7. nhịp 3/4;
8. hai tay;
9. legato, staccato, f/p;
10. móc đơn.

Phần nền đi kèm: khuông nhạc đầy đủ, nghe mẫu, gợi ý phím và số ngón, chế độ Chờ từng nốt và Theo nhịp, sao, mở khóa bài.

### Đợt 2 (bài 11–30), commit `ff46c2f`

Các bài:
- 11–15: thế Sol, nhịp 2/4, dấu nối, nhịp lấy đà;
- 16–20: Sol trưởng, Fa trưởng, dấu hóa và dấu bình (Für Elise rút gọn), mở rộng bàn tay, đổi thế tay;
- 21–25: luồn ngón cái, vắt ngón 3, thang âm, hợp âm ba, bass Alberti, crescendo và diminuendo;
- 26–30: La thứ, móc kép, hai tay độc lập, canon, Minuet in G.

Chức năng mới:
- chế độ Biểu diễn;
- tập theo đoạn, có lặp lại;
- ở chế độ Chờ từng nốt, app chơi tay kia;
- Sổ liên lạc: biểu đồ, ô nhịp hay sai, nhận xét;
- nhập MusicXML.

### Đợt 3 (bài 31–40), commit `0cd73b8`

Các bài:
- 31: nhịp 6/8;
- 32: Rê trưởng;
- 33: Mi thứ;
- 34: pedal;
- 35: nốt nhấn;
- 36: Bach (Musette in D);
- 37: Clementi (op. 36 số 1);
- 38: Burgmüller (La candeur);
- 39: Schumann (Melodie);
- 40: Mozart (K. 331) và Satie (Gymnopédie số 1).

Chức năng mới:
- đọc nhạc nhanh, app tự tạo bài;
- gợi ý "Hôm nay nên tập";
- nghe lại phần mình vừa chơi;
- chứng nhận hoàn thành;
- xuất sổ liên lạc ra PDF;
- MusicXML đọc được pedal và dấu nhấn.

### Đợt 4 (bài 41–60)

Các bài:
- 41: chùm ba (Vó ngựa; mở đầu Sonata "Ánh trăng" của Beethoven, dịch sang La thứ);
- 42: nhịp 12/8 (Dòng sông chiều; Stille Nacht);
- 43: nhịp 2/2 (Cờ bay trong gió; Alouette). **Không phải 9/8 như kế hoạch**, vì bộ đọc bản nhạc chưa hỗ trợ 9/8 (xem "Làm tiếp");
- 44: nốt dựa (Chim sẻ hót; Auld Lang Syne);
- 45: dấu láy (Chuông gió; Korobeiniki);
- 46: láy rền (Họa mi; Canon in D của Pachelbel, nửa sau là biến tấu tự viết);
- 47–50: La trưởng (Yankee Doodle), Mi trưởng (Mùa xuân của Vivaldi), Si giáng trưởng (Old Hundredth), Mi giáng trưởng (Adeste Fideles), mỗi bài thêm một bản tự viết;
- 51–53: Rê thứ (Drunken Sailor), Sol thứ (chủ đề Giao hưởng số 40 của Mozart), Si thứ (Hồ thiên nga của Tchaikovsky), mỗi bài thêm một bản tự viết;
- 54: quãng tám (Chuông nhà thờ; Westminster Quarters);
- 55: bắt chéo tay (Chú ếch nhảy qua; Tiếng chuông gió);
- 56: hai bè trong một tay (Hai giọng hát; Đồng ca);
- 57: giữ nốt ngân (Tiếng kèn ngân; Prelude in C của Bach);
- 58: thang âm nửa cung (Thang âm nửa cung; Bóng ma tinh nghịch);
- 59: Grieg (Rondo nhỏ; In the Hall of the Mountain King);
- 60: Mozart (Sonatina tốt nghiệp; mở đầu Sonata K. 545).

Phần lõi mới:
- ký hiệu văn bản: chùm ba `3[ … ]`, nốt dựa `{d5}`, láy `@m`, láy rền `@tr`, bè thứ hai `upper2:` / `lower2:` (xem chú thích đầu `Score.swift`);
- khuông nhạc vẽ số 3 của chùm ba, nốt dựa nhỏ có gạch chéo, dấu "tr" và dấu láy, hai bè với đuôi nốt ngược chiều;
- chấm điểm: chỉ chấm nốt chính; phím của nốt dựa và nốt láy không bị tính là sai;
- nghe mẫu chơi cả nốt dựa và nốt láy;
- MusicXML đọc được chùm ba, nốt dựa, láy, láy rền và hai bè;
- đọc nhạc nhanh: thêm thế tay ở 7 giọng mới (từ bài 47–53) và chùm ba (từ bài 41).

Cùng đợt này, game Nốt rơi có thêm: mở file MIDI và MusicXML (nút hoặc kéo thả), luyện đoạn A–B nhanh dần, mèo tự ẩn khi đang chơi.

Hiện có **60 bài, 120 bản nhạc**, dịch đủ 11 ngôn ngữ.

### Chưa kiểm tra được (nên làm trước đợt 4)

- Chưa ai chơi thử bằng **đàn MIDI thật**. Cần thử chế độ Theo nhịp, chế độ Biểu diễn, phần nghe lại, pedal, máy đếm nhịp 6/8, và tiếng tay kia đệm theo ở chế độ Chờ từng nốt.
- Chưa mở thử một file **.mxl thật**.
- **Giai điệu soạn theo trí nhớ** cần chơi thử để so với bản gốc:
  - 11b Mary Had a Little Lamb, 15a When the Saints, 22b Joy to the World, 24b Oh! Susanna;
  - 31b Row Row Row, 32b Go Tell Aunt Rhody, 33b God Rest Ye, 35b chủ đề của Haydn;
  - đợt 4, cần soát kỹ nhất: 60b K. 545 (ô 4–8 và bè trái), 45b Korobeiniki (ô 5), 48b Mùa xuân, 53b Hồ thiên nga, 41b "Ánh trăng" (hoà âm ô 3), 59b Mountain King;
  - đợt 4, nên xem lại: 52b Giao hưởng số 40, 43b Alouette, 46b Pachelbel, 57b Prelude in C.
- **Bài 55 (bắt chéo tay):** nốt tay trái vắt sang trên vẫn viết ở khoá Fa với 3–4 dòng kẻ phụ, hơi khó đọc. Cần cách đổi khoá giữa bài hoặc cho nốt tay trái nằm ở khuông trên (ghi "m.g.").
- **Bài 57b (Prelude in C):** móc kép dày, khuông nhạc hơi chật.
- **Bản dịch cần người bản xứ xem lại:** các thuật ngữ nhạc trong tiếng Ả Rập và Hindi, câu trên chứng nhận ở tiếng Nhật, và cách đếm móc kép ở tiếng Nga và tiếng Nhật.

## Làm tiếp

**Thứ tự đề xuất:** kiểm tra với người học thật và sửa theo phản hồi trước, rồi mới thêm bài mới.

### Bước 0: kiểm tra và sửa (nên làm trước)

1. Chơi thử bài 1–40 trên đàn MIDI, ghi lại chỗ khó quá, nhạc chưa hay, hoặc lỗi chấm điểm.
2. Sửa theo phản hồi đó.
3. Nếu có sách Méthode Rose: lấy **mục lục hoặc thứ tự chủ đề** (không chép lời giảng hay bản soạn), sắp lại thứ tự bài của Keyra cho khớp, và thêm bài cho những chủ đề còn thiếu.
4. **Thêm bài luyện cho năm 1:** mỗi ý mới nên có 3–4 bản nhạc thay vì 2. Có thể thêm `course-Nc`, `course-Nd`.

### Còn thiếu sau đợt 4 (làm trước đợt 5)

- **Nhịp 9/8 và 3/8:** `beatsPerBar` đang là số nguyên nốt đen, nên ô nhịp dài 4,5 hay 1,5 nốt đen bị báo lỗi. Cần đổi sang `Double` (hoặc đếm theo móc đơn) ở `Score`, máy đếm nhịp, `SightReading` và MusicXML, rồi thêm một bài 9/8 (ví dụ bài 43c).
- **Đổi khoá giữa bài** và nốt tay trái viết ở khuông trên (cho bài bắt chéo tay).
- **Bài dài hơn:** trọn một bài Burgmüller op. 100 (Arabesque, Progrès) hay một chương sonatina của Clementi/Kuhlau/Diabelli. Đợt 4 chưa làm vì cần bản nhạc gốc để đối chiếu, không viết theo trí nhớ được.
- **Bài luyện theo giọng:** app tự tạo thang âm, hợp âm rải và năm ngón cho mọi giọng đã học. Có thể dùng lại cách làm của `SightReading`.

### Đợt 5 (bài 61–80): trung cấp, vượt Méthode Rose

Bach (Invention, các bài prelude nhỏ), Czerny, thêm các bài Burgmüller op. 100, Chopin (Prelude op. 28 số 4 và số 7), Tchaikovsky (Album for the Young).

### Đợt 6: đệm hát và chơi theo hợp âm

Đọc ký hiệu hợp âm (C, Am, G7), đệm cho bài hát, tự hòa âm cho giai điệu.

### Đợt 7: công cụ cho giáo viên

Giáo viên giao bài, xem sổ liên lạc của học trò. Đợt này cần gửi dữ liệu qua mạng, nên phải bàn kỹ chuyện riêng tư trước khi làm, vì hiện app chạy hoàn toàn offline.

## Cách làm một đợt bài mới

### Các file chính

| File | Nội dung |
|---|---|
| `Sources/KeyraCore/Course.swift` | `CourseLesson`, bài 1–10 (`firstLessons`, `makeScores()`), `lessons`, `scores`, `isOpen` |
| `Sources/KeyraCore/CourseSecond.swift` | bài 11–30 (`secondLessons`, `makeSecondScores()`) |
| `Sources/KeyraCore/CourseThird.swift` | bài 31–40 (`thirdLessons`, `makeThirdScores()`) |
| `Sources/KeyraCore/CourseFourth.swift` | bài 41–60 (`fourthLessons`, `makeFourthScores()`) |
| `Sources/KeyraCore/Score.swift` | bản nhạc và ký hiệu văn bản (đọc phần chú thích đầu file) |
| `Sources/KeyraCore/ScorePractice.swift` | chấm điểm: chế độ Chờ từng nốt, Theo nhịp, Biểu diễn; sao |
| `Sources/KeyraCore/PracticeJournal.swift` | sổ liên lạc |
| `Sources/KeyraCore/CourseReview.swift` | gợi ý "Hôm nay nên tập", kiểm tra đã học xong khóa |
| `Sources/KeyraCore/SightReading.swift` | đọc nhạc nhanh (thế tay và giọng mở theo bài, trong `positions`) |
| `Sources/KeyraCore/MusicXML.swift` | nhập MusicXML |
| `Sources/Keyra/Views/ScoreView.swift` | vẽ khuông nhạc |
| `Sources/Keyra/Views/CourseViews.swift` | bản đồ khóa học, trang bài học, màn hình tập (`ScorePlayer`) |
| `Sources/Keyra/Views/JournalViews.swift`, `CourseExtrasViews.swift` | sổ liên lạc, chứng nhận, PDF |
| `Tests/KeyraCoreTests/ScoreTests.swift` | `testEveryCoursePieceReads` kiểm tra số bài, id, ngón 1–5, giới hạn dòng kẻ phụ, lời bài hát |

### Các bước (ví dụ đợt 5)

1. Tạo `Sources/KeyraCore/CourseFifth.swift`, chép cấu trúc của `CourseFourth.swift`: `static var fifthLessons` và `public static func makeFifthScores()`.
2. Trong `Course.swift`, nối vào `lessons` (`… + fourthLessons + fifthLessons`) và vào `scores` (`+ makeFifthScores()`).
3. Trong `testEveryCoursePieceReads`, sửa số bài (60 thành 80) và thêm `makeFifthScores()`. Nếu bài mở giọng hoặc nhịp mới, thêm thế tay vào `positions` trong `SightReading.swift`.
4. Đặt id theo quy ước:
   - bài: `course-N`;
   - bản nhạc: `course-Na`, `course-Nb`;
   - hình minh hoạ: `course-N-visual`.
5. Chữ:
   - lời giảng dùng `L("…")` bằng tiếng Việt;
   - tên bài tự viết dùng `LKey("…")`;
   - bản nhạc mượn giữ tên gốc, ghi tác giả hoặc nguồn ở `detail`, ví dụ `LKey("Dân ca Mỹ")`.
6. Văn phong: tiếng Việt, ấm áp, câu ngắn. Mỗi bài có 3–4 đoạn và một mẹo. Tên nốt dùng Đô, Rê, Mi… Hình minh hoạ chỉ dài khoảng một ô nhịp, vì thẻ hình hẹp.
7. Bản nhạc: dài 4–16 ô nhịp, tốc độ 50–100. Ghi số ngón ở nốt đầu và ở mỗi lần đổi thế tay. Phách mạnh phải nghe thuận tai. **Không dùng trùng bài đã có.** Ví dụ đợt 3 suýt trùng Jingle Bells với bài 10b, nên phải soát danh sách bài cũ trong README.
8. Chạy `swift build` và `swift test`.
9. Chụp màn hình để soát:
   - lệnh: `KEYRA_SNAPSHOTS=<thư mục> KEYRA_SCREENS=course KEYRA_COURSE=course-41a .build/debug/Keyra`;
   - `course-41` để xem trang bài học;
   - `sight-41` để xem bài đọc nhanh;
   - `notebook`, `certificate`, `pdf` cho các màn hình còn lại.
10. Dịch:
    1. `python3 scripts/localize.py extract`;
    2. dịch các câu còn thiếu vào `Localization/<ngôn ngữ>.json` (en, zh-Hans, es, hi, ar, fr, pt, ru, ja, de). Giữ đúng định dạng: `indent=1`, `ensure_ascii=False`, không sắp xếp key, không có dòng trống cuối file, key mới thêm vào cuối;
    3. `python3 scripts/localize.py check`;
    4. `python3 scripts/localize.py build`;
    5. `rm -rf scripts/__pycache__`.
11. Thêm bài mới vào phần "Khóa học piano" trong `README.md`, và **cập nhật file lộ trình này**.
12. Commit lên `main` rồi push.

### Thuật ngữ đã chọn trong bản dịch (giữ cho thống nhất)

- "Sổ liên lạc": Practice notebook / 练琴记录本 / Cuaderno de práctica / अभ्यास डायरी / دفتر التدريب / Carnet de suivi / Caderno de prática / Дневник занятий / 練習ノート / Übungstagebuch.
- Chế độ "Biểu diễn": Perform / 演奏 / Interpretar / परफ़ॉर्म / أداء / Concert / Apresentação / Выступление / 本番 / Vorspiel.
- "Đọc nhạc nhanh": Sight-reading / 视奏 / Lectura a primera vista / साइट-रीडिंग / القراءة الفورية / Déchiffrage / Leitura à primeira vista / Чтение с листа / 初見演奏 / Vom-Blatt-Spiel.
