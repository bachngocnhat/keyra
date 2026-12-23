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
- **Luyện tập:** tìm nốt, đọc khuông nhạc, luyện ngón, âm giai, bài hát, tiết tấu. Khi luyện bài có thể chọn tay phải, tay trái hoặc cả hai, và xem bài dưới dạng tên nốt hoặc khuông nhạc
- **Ôn lại:** bài đã hoàn thành sẽ được nhắc ôn trên màn hình Hôm nay, cách 1, 3, 7, 14, 30 rồi 60 ngày
- **Hợp âm và nhạc lý:** thư viện hợp âm có hình bàn tay, vòng hợp âm và kiểu đệm, vòng bậc 5, cảm âm, bài học nhạc lý
- **Game:** Nốt rơi, Bắn nốt, Nhại theo, Xây tháp hợp âm, Đua âm giai, Mạnh hay nhẹ, và bốn game mới:
  - **Bắt đom đóm:** đom đóm đậu lên một phím, nhấn đúng phím đó trước khi nó bay mất; càng nhanh càng nhiều điểm
  - **Ếch qua sông:** mỗi lá sen có một nốt trên khuông nhạc (khóa Sol hoặc Fa), nhấn đúng phím đúng quãng tám để ếch nhảy, trong 60 giây
  - **Leo núi quãng:** từ phím có chấm, tìm nốt cách một quãng cho trước; đúng thì leo lên, sai thì trượt xuống
  - **Giữ nhịp tim:** chơi theo tiếng gõ, rồi tự giữ nhịp khi tiếng gõ tắt, qua 4 vòng nhanh dần
- **Sáng tạo:** chơi tự do có nhận diện hợp âm, phòng thu (ghi chồng, sửa, nhập và xuất MIDI, xuất âm thanh)
- **Âm thanh:** 18 tiếng có sẵn, SoundFont hoặc file riêng, plug-in nhạc cụ (Audio Unit), trống đệm, vang và dội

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
- Chụp ảnh mọi màn hình để soát giao diện: `KEYRA_SNAPSHOTS=/thư/mục swift run Keyra`. App dùng dữ liệu mẫu, không đụng dữ liệu thật, chụp xong tự thoát. Thêm `KEYRA_SCREENS=findNote,staff` để chỉ chụp vài màn hình, `KEYRA_APPEARANCE=dark` cho giao diện tối, `KEYRA_RENDERER=image` khi màn hình máy đang khóa (khi đó các nút của AppKit hiện thành ô vàng), `KEYRA_SNAPSHOT_HANDS=1` để xem bàn tay với nhiều hợp âm, `KEYRA_LANGUAGE=ja` để chụp bằng một ngôn ngữ khác (không đổi lựa chọn đã lưu), `KEYRA_SNAPSHOT_DEMO=1` để bốn game mới mở sẵn giữa ván, `KEYRA_SCREENS=plugins` để chụp cửa sổ hướng dẫn plug-in

## Cấu trúc

- `Sources/KeyraCore`: luật bài học, game, ghi nốt, xuất MIDI, lưu dữ liệu; không phụ thuộc giao diện
- `Sources/Keyra`: giao diện SwiftUI, âm thanh, kết nối MIDI
  - `AppModel`: trạng thái chung, phím bấm, tiến độ, cài đặt
  - `Playback`: phát bài và trống đệm
  - `Studio`: ghi âm, ghi chồng, nhập và xuất
  - `Plugins`: tìm, mở và ghi nhớ plug-in nhạc cụ
- `Tests/KeyraCoreTests`: kiểm thử phần lõi

## Dữ liệu

Tiến độ nằm trong `~/Library/Application Support/Keyra/data.json`, mỗi bản ghi là một file trong thư mục `takes/` bên cạnh. App ghi file ở luồng nền và chỉ ghi phần có thay đổi. Bản cũ lưu bản ghi ngay trong `data.json`; lần đầu chạy bản mới, file cũ được giữ lại thành `data-before-takes-folder.json`.
