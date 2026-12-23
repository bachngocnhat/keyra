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
- **Game:** Nốt rơi, Bắn nốt, Nhại theo, Xây tháp hợp âm, Đua âm giai, Mạnh hay nhẹ
- **Sáng tạo:** chơi tự do có nhận diện hợp âm, phòng thu (ghi chồng, sửa, nhập và xuất MIDI, xuất âm thanh)
- **Âm thanh:** 18 tiếng có sẵn, SoundFont hoặc file riêng, trống đệm, vang và dội

## Giao diện

- Mỗi màn hình có một cặp màu, một dòng giới thiệu và một hình minh họa riêng, khai báo trong `Views/Theme.swift`
- Hình minh họa, chú chim Nốt, bàn tay ở màn hình hợp âm và các hình vẽ nhỏ trên nền đều vẽ bằng code (`Views/Artwork.swift`, `Views/HarmonyViews.swift`), không cần file ảnh
- Chụp ảnh mọi màn hình để soát giao diện: `KEYRA_SNAPSHOTS=/thư/mục swift run Keyra`. App dùng dữ liệu mẫu, không đụng dữ liệu thật, chụp xong tự thoát. Thêm `KEYRA_SCREENS=findNote,staff` để chỉ chụp vài màn hình, `KEYRA_APPEARANCE=dark` cho giao diện tối, `KEYRA_RENDERER=image` khi màn hình máy đang khóa (khi đó các nút của AppKit hiện thành ô vàng), `KEYRA_SNAPSHOT_HANDS=1` để xem bàn tay với nhiều hợp âm

## Cấu trúc

- `Sources/KeyraCore`: luật bài học, game, ghi nốt, xuất MIDI, lưu dữ liệu; không phụ thuộc giao diện
- `Sources/Keyra`: giao diện SwiftUI, âm thanh, kết nối MIDI
  - `AppModel`: trạng thái chung, phím bấm, tiến độ, cài đặt
  - `Playback`: phát bài và trống đệm
  - `Studio`: ghi âm, ghi chồng, nhập và xuất
- `Tests/KeyraCoreTests`: kiểm thử phần lõi

## Dữ liệu

Tiến độ nằm trong `~/Library/Application Support/Keyra/data.json`, mỗi bản ghi là một file trong thư mục `takes/` bên cạnh. App ghi file ở luồng nền và chỉ ghi phần có thay đổi. Bản cũ lưu bản ghi ngay trong `data.json`; lần đầu chạy bản mới, file cũ được giữ lại thành `data-before-takes-folder.json`.
