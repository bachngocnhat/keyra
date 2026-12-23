# Keyra

App macOS giúp tự học piano bằng đàn MIDI. Viết bằng Swift và SwiftUI, không cần mạng.

## Chạy app

Cần macOS 14 trở lên và Xcode 16 trở lên.

1. Mở `Package.swift` bằng Xcode.
2. Chọn scheme **Keyra**, đích **My Mac**, rồi nhấn **Run** (⌘R).

Hoặc chạy `swift run Keyra` trong Terminal. Chạy kiểm thử bằng `swift test`.

Để có app thật (`Keyra.app`, kéo vào Applications hoặc gửi cho người khác), chạy `scripts/build-app.sh`. App nằm ở `.build/app/Keyra.app`, ký ad hoc nên chạy được trên máy này. Muốn gửi cho máy khác thì truyền tên chứng chỉ Developer ID: `scripts/build-app.sh "Developer ID Application: ..."`, rồi notarize.

GitHub Actions (`.github/workflows/ci.yml`) build, chạy test và đóng gói app cho mỗi lần push và pull request.

## Chơi đàn

Cắm đàn MIDI qua USB, app tự nhận. Đèn trên thân đàn và nút trên thanh công cụ cho biết trạng thái: xám là chưa có đàn, vàng là máy đã thấy đàn, xanh là app đã nhận được phím bấm. Khi chưa có đàn, dùng chuột click vào phím trên màn hình: click gần mép dưới phím sẽ mạnh hơn. Ở màn hình hợp âm, phím được giữ sau khi click để bấm đủ hợp âm.

## Chức năng

- **Của bạn:** kế hoạch hằng ngày, lộ trình, thống kê, huy hiệu
- **Luyện tập:** khóa học piano 10 bài (xem bên dưới), tìm nốt, đọc khuông nhạc, luyện ngón, âm giai, bài hát, tiết tấu. Khi luyện bài có thể chọn tay phải, tay trái hoặc cả hai, và xem bài dưới dạng tên nốt hoặc khuông nhạc
- **Ôn lại:** bài đã hoàn thành sẽ được nhắc ôn trên màn hình Hôm nay, cách 1, 3, 7, 14, 30 rồi 60 ngày
- **Hợp âm và nhạc lý:** thư viện hợp âm có hình bàn tay, vòng hợp âm và kiểu đệm, vòng bậc 5, cảm âm, bài học nhạc lý
- **Game:** Nốt rơi, Bắn nốt, Nhại theo, Xây tháp hợp âm, Đua âm giai, Mạnh hay nhẹ, và bốn game mới:
  - **Bắt đom đóm:** đom đóm đậu lên một phím, nhấn đúng phím đó trước khi nó bay mất; càng nhanh càng nhiều điểm
  - **Ếch qua sông:** mỗi lá sen có một nốt trên khuông nhạc (khóa Sol hoặc Fa), nhấn đúng phím đúng quãng tám để ếch nhảy, trong 60 giây
  - **Leo núi quãng:** từ phím có chấm, tìm nốt cách một quãng cho trước; đúng thì leo lên, sai thì trượt xuống
  - **Giữ nhịp tim:** chơi theo tiếng gõ, rồi tự giữ nhịp khi tiếng gõ tắt, qua 4 vòng nhanh dần
- **Sáng tạo:** chơi tự do có nhận diện hợp âm, phòng thu (ghi chồng, sửa, nhập và xuất MIDI, xuất âm thanh)
- **Âm thanh:** 18 tiếng có sẵn, SoundFont hoặc file riêng, plug-in nhạc cụ (Audio Unit), trống đệm, vang và dội

## Khóa học piano

Mục **Khóa học piano** (đầu nhóm Luyện tập) là một khóa cho người mới bắt đầu do Keyra tự soạn, đi theo trình tự của các giáo trình piano cổ điển kiểu Pháp: mỗi bài chỉ thêm một ý mới. Khóa có 40 bài, mỗi bài gồm một trang lý thuyết (có hình bàn tay hoặc vài ô nhịp, nút "Nghe ví dụ") và 2 bài tập, tổng cộng 80 bản nhạc. Ngoài bài tập tự viết còn có các bài dân ca và nhạc đã hết bản quyền, do Keyra tự soạn lại cho dễ chơi: Au clair de la lune, Frère Jacques, Khúc hoan ca (Beethoven), Jingle Bells, Mary Had a Little Lamb, When the Saints Go Marching In, Hänschen klein, Für Elise (rút gọn), London Bridge, Amazing Grace, Joy to the World, Twinkle Twinkle, Oh! Susanna, Largo (Dvořák), Greensleeves, Old MacDonald, Minuet in G (Petzold), Row Row Row Your Boat, Go Tell Aunt Rhody, God Rest Ye Merry Gentlemen, chủ đề giao hưởng "Bất ngờ" (Haydn), Musette in D (Bach), Sonatina op. 36 số 1 (Clementi), La candeur (Burgmüller), Melodie (Schumann), chủ đề Sonata K. 331 (Mozart) và Gymnopédie số 1 (Satie).

1. Ngồi đẹp, tay tròn: tư thế, số ngón, Đô giữa
2. Đô, Rê, Mi
3. Năm ngón ở thế Đô
4. Đếm phách: nốt tròn, trắng, đen, dấu lặng
5. Tay trái và khóa Fa
6. Hỏi và đáp: hai tay thay phiên nhau
7. Nhịp ba: nhịp 3/4 và nốt trắng chấm (có phần đệm của giáo viên do app chơi)
8. Hai tay cùng lúc
9. Liền tiếng, nảy tiếng, to và nhỏ: dấu luyến, staccato, f và p
10. Móc đơn: nửa phách và nốt đen chấm
11. Thế Sol, tay phải
12. Thế Sol, tay trái và hai tay
13. Nhịp hai: hành khúc 2/4
14. Dấu nối và nốt trắng chấm
15. Nốt lấy đà
16. Fa thăng và Sol trưởng (hóa biểu một dấu thăng)
17. Si giáng và Fa trưởng (hóa biểu một dấu giáng)
18. Dấu hóa bất thường và dấu bình
19. Mở rộng bàn tay
20. Đổi thế tay
21. Luồn ngón cái: thang âm Đô trưởng
22. Ngón 3 vắt qua: thang âm hai tay
23. Hợp âm ba
24. Hợp âm rải và bass Alberti
25. To dần, nhỏ dần: crescendo, diminuendo, mp và mf
26. La thứ
27. Móc kép
28. Hai tay độc lập
29. Canon
30. Buổi biểu diễn nhỏ: Minuet in G
31. Nhịp 6/8
32. Rê trưởng
33. Mi thứ
34. Pedal ngân
35. Nốt nhấn
36. Bach và cuốn sổ của Anna Magdalena
37. Clementi và sonatina
38. Burgmüller: Sự trong sáng
39. Schumann và nhạc lãng mạn
40. Buổi hòa nhạc tốt nghiệp: Mozart và Satie

Khi tập một bản nhạc:

- **Khuông nhạc đầy đủ:** ô nhịp có đánh số, số chỉ nhịp, hóa biểu, dấu hóa bất thường, nhịp lấy đà, nhịp 6/8 (máy đếm nhịp gõ 2 phách chấm mỗi ô), độ dài nốt đến móc kép, pedal (phần nghe mẫu ngân theo pedal), dấu nhấn, dấu lặng, dấu nối, số ngón, lời bài hát, sắc thái và dấu to dần, nhỏ dần (phần nghe mẫu cũng to nhỏ theo); nốt đúng chuyển xanh, nốt lỡ chuyển đỏ, trang tự lật theo vạch chạy
- **Nghe mẫu:** app chơi cả bài hoặc một tay, phím sáng lên và vạch chạy theo nhạc
- **Gợi ý:** phím cần nhấn được viền trên đàn kèm số ngón; bật "Hiện tên nốt" để thấy tên nốt dưới mỗi nốt
- **Chờ từng nốt:** app chờ bạn nhấn đúng mới đi tiếp; khi tập một tay, app chơi tay kia sau mỗi phách bạn nhấn xong
- **Theo nhịp:** đếm vào một ô nhịp, máy đếm nhịp gõ theo, chỉnh tốc độ từ 40% đến 120%; khi tập một tay, app chơi tay kia và phần đệm
- **Biểu diễn:** chơi một lèo như trên sân khấu, không có gợi ý hay màu đúng sai, chấm điểm ở cuối bài
- **Tập theo đoạn:** chọn từ ô nhịp nào đến ô nhịp nào, bật "Lặp lại" để app tự chơi lại đoạn đó
- **Sổ liên lạc:** mỗi bản nhạc lưu các lượt chơi gần đây, có biểu đồ độ chính xác, những ô nhịp hay sai (được tô màu trên khuông) và lời khuyên như "bạn hay vội ở ô nhịp 3"; bấm vào một ô nhịp hay sai là tập riêng đoạn đó. Nút "Sổ liên lạc" ở trang khóa học mở sổ của mọi bản nhạc; nút "Xuất PDF…" lưu sổ thành file PDF khổ A4 để in hoặc gửi giáo viên
- **Nghe lại bạn chơi:** sau mỗi lượt Theo nhịp hoặc Biểu diễn, nút "Nghe lại bạn chơi" phát lại đúng những gì bạn vừa chơi (kể cả pedal), như một bản thu âm
- **Hôm nay nên tập:** đầu trang khóa học gợi ý tối đa 3 việc từ sổ liên lạc: ô nhịp hay sai (bấm vào là tập riêng ô đó, tự lặp lại), bài có sao nhưng đã 7 ngày chưa chơi, bài còn thiếu sao, và bài tiếp theo
- **Đọc nhạc nhanh:** cuối mỗi trang bài học, nút "Thử" tạo một bài 4 ô nhịp mới chỉ dùng thế tay, hóa biểu, số chỉ nhịp và độ dài nốt đã học đến bài đó; "Bài khác" để đọc tiếp. Bài đọc nhanh không tính sao và không ghi vào sổ
- **Chứng nhận:** khi mọi bài tập đều có ít nhất một sao, nút "Chứng nhận" hiện ở đầu trang khóa học; điền tên rồi "Lưu PDF…"
- **Sao:** Chờ từng nốt cho 1 sao; Theo nhịp cho đến 2 sao, và 3 sao khi chơi đủ 100% tốc độ, gần như không sai. Tập một tay của bài hai tay thì chưa tính sao. Bài sau mở khi mọi bài tập của bài trước có ít nhất 1 sao. Tập theo đoạn thì chưa tính sao

**Bản nhạc của bạn (MusicXML):** ở cuối trang khóa học, bấm "Nhập MusicXML…" để mở file `.musicxml`, `.xml` hoặc `.mxl` (ví dụ xuất từ MuseScore) và tập như mọi bài khác, có sao và sổ liên lạc. File được chép vào thư mục dữ liệu của Keyra trên máy bạn, không gửi đi đâu. App đọc được bản piano hai khuông hoặc hai phần (tay phải, tay trái), hóa biểu, nhịp lấy đà, nhịp 6/8, dấu nối, dấu luyến, staccato, dấu nhấn, số ngón, sắc thái, pedal và lời bài hát (lời thứ nhất); nốt hoa mỹ được bỏ qua, nhịp có nửa phách lẻ như 5/8 hay 7/8 chưa hỗ trợ

## Tiếng đàn từ plug-in (Audio Unit)

Keyra phát tiếng được qua plug-in nhạc cụ dạng Audio Unit (AUv2 hoặc AUv3), ví dụ Pianoteq, Spitfire LABS, Keyscape, Kontakt.

1. Cài plug-in từ trang của hãng; khi trình cài đặt hỏi định dạng, chọn **Audio Unit (AU)**.
2. Trong Keyra, mở menu tiếng đàn trên thanh công cụ (chữ **Piano**), chọn **Plug-in nhạc cụ (Audio Unit)…**. Cửa sổ hướng dẫn có ba bước.
3. Bấm **Dùng** cạnh plug-in, rồi **Mở bảng điều khiển của plug-in** để chọn tiếng đàn, hoặc chọn trong danh sách tiếng có sẵn của plug-in. Bấm **Chơi thử** để nghe.

Keyra nhớ plug-in và các chỉnh sửa trong bảng điều khiển (lưu ở `plugin-state.plist` cạnh `data.json`) và mở lại ở lần sau. Chọn một tiếng có sẵn trong menu, hoặc bấm **Quay về tiếng có sẵn**, là thôi dùng plug-in.

- Phím bấm trên đàn được gửi thẳng tới plug-in ngay trên luồng MIDI, như với tiếng có sẵn, nên không trễ thêm (trừ độ trễ riêng của plug-in, được hiện trong cửa sổ hướng dẫn)
- Plug-in được mở ở tiến trình riêng khi có thể, nên plug-in lỗi không làm tắt app, và macOS không đòi plug-in phải được ký cùng nhà phát triển với app
- Kiểm tra plug-in khi phát triển: `KEYRA_PLUGIN_CHECK=1 swift run Keyra` mở từng plug-in nhạc cụ trên máy, cho chơi một hợp âm và in ra độ lớn tiếng đo được

## Ngôn ngữ

App có 11 ngôn ngữ: Tiếng Việt, English, 简体中文, Español, हिन्दी, العربية, Français, Português, Русский, 日本語, Deutsch. Đổi trong **Cài đặt → Ngôn ngữ**, có hiệu lực ngay. Lần đầu chạy, app dùng tiếng Việt nếu máy có tiếng Việt trong danh sách ngôn ngữ, nếu không thì theo ngôn ngữ của máy.

- Câu chữ viết bằng tiếng Việt ngay trong code, bọc trong `L("…")`; phần giá trị `\(…)` thành `{0}`, `{1}`… trong khóa tra cứu
- Bản dịch nằm trong `Localization/<mã>.json`. Sau khi thêm hoặc sửa câu chữ:
  1. `scripts/localize.py extract` cập nhật danh sách câu cần dịch (`Localization/keys.json`)
  2. Dịch các câu mới trong từng file `Localization/<mã>.json`
  3. `scripts/localize.py check` báo câu còn thiếu, `scripts/localize.py build` sinh lại `Sources/KeyraCore/Translations/`
- Câu chưa có bản dịch thì hiện tiếng Việt

## Giao diện

- Mỗi màn hình có một cặp màu, một dòng giới thiệu và một hình minh họa riêng, khai báo trong `Views/Theme.swift`
- Hình minh họa, chú chim Nốt, bàn tay ở màn hình hợp âm và các hình vẽ nhỏ trên nền đều vẽ bằng code (`Views/Artwork.swift`, `Views/HarmonyViews.swift`), không cần file ảnh
- Chụp ảnh mọi màn hình để soát giao diện: `KEYRA_SNAPSHOTS=/thư/mục swift run Keyra`. App dùng dữ liệu mẫu, không đụng dữ liệu thật, chụp xong tự thoát. Thêm `KEYRA_SCREENS=findNote,staff` để chỉ chụp vài màn hình, `KEYRA_APPEARANCE=dark` cho giao diện tối, `KEYRA_RENDERER=image` khi màn hình máy đang khóa (khi đó các nút của AppKit hiện thành ô vàng), `KEYRA_SNAPSHOT_HANDS=1` để xem bàn tay với nhiều hợp âm, `KEYRA_LANGUAGE=ja` để chụp bằng một ngôn ngữ khác (không đổi lựa chọn đã lưu), `KEYRA_SNAPSHOT_DEMO=1` để bốn game mới mở sẵn giữa ván, `KEYRA_SCREENS=plugins` để chụp cửa sổ hướng dẫn plug-in, `KEYRA_SCREENS=course KEYRA_COURSE=course-3` (một bài) hoặc `KEYRA_COURSE=course-3a` (một bản nhạc) để chụp khóa học, `KEYRA_COURSE=notebook` để chụp sổ liên lạc, `KEYRA_COURSE=certificate` để chụp chứng nhận, `KEYRA_COURSE=sight-12` để chụp một bài đọc nhanh của bài 12, `KEYRA_COURSE=pdf` để ghi `notebook.pdf` và `certificate.pdf` mẫu vào thư mục chụp, `KEYRA_IMPORT=/đường/dẫn.musicxml KEYRA_COURSE=import-sample` để chụp một bản MusicXML (không lưu vào dữ liệu thật)

## Cấu trúc

- `Sources/KeyraCore`: luật bài học, khóa học (`Course`, `Score` đọc bản nhạc dạng chữ, `ScorePractice` chấm điểm), game, ghi nốt, xuất MIDI, lưu dữ liệu; không phụ thuộc giao diện
- `Sources/Keyra`: giao diện SwiftUI, âm thanh, kết nối MIDI
  - `AppModel`: trạng thái chung, phím bấm, tiến độ, cài đặt
  - `Playback`: phát bài và trống đệm
  - `Studio`: ghi âm, ghi chồng, nhập và xuất
  - `Plugins`: tìm, mở và ghi nhớ plug-in nhạc cụ
- `Tests/KeyraCoreTests`: kiểm thử phần lõi

## Dữ liệu

Tiến độ nằm trong `~/Library/Application Support/Keyra/data.json`, mỗi bản ghi là một file trong thư mục `takes/` bên cạnh. App ghi file ở luồng nền và chỉ ghi phần có thay đổi. Bản cũ lưu bản ghi ngay trong `data.json`; lần đầu chạy bản mới, file cũ được giữ lại thành `data-before-takes-folder.json`.
