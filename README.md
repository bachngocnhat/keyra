# Keyra

App macOS giúp tự học piano bằng đàn MIDI. Viết bằng Swift và SwiftUI, không cần mạng.

## Chạy app

Cần macOS 14 trở lên và Xcode 16 trở lên.

1. Mở `Package.swift` bằng Xcode.
2. Chọn scheme **Keyra**, đích **My Mac**, rồi nhấn **Run** (⌘R).

Hoặc chạy `swift run Keyra` trong Terminal. Chạy kiểm thử bằng `swift test`.

## Chơi đàn

Cắm đàn MIDI qua USB, app tự nhận. Đèn trên thân đàn và nút trên thanh công cụ cho biết trạng thái: xám là chưa có đàn, vàng là máy đã thấy đàn, xanh là app đã nhận được phím bấm. Khi chưa có đàn, dùng chuột click vào phím trên màn hình: click gần mép dưới phím sẽ mạnh hơn. Ở màn hình hợp âm, phím được giữ sau khi click để bấm đủ hợp âm.

## Chức năng

- **Của bạn:** kế hoạch hằng ngày, lộ trình, thống kê, huy hiệu
- **Luyện tập:** tìm nốt, đọc khuông nhạc, luyện ngón, âm giai, bài hát, tiết tấu
- **Hợp âm và nhạc lý:** thư viện hợp âm có hình bàn tay, vòng hợp âm và kiểu đệm, vòng bậc 5, cảm âm, bài học nhạc lý
- **Game:** Nốt rơi, Bắn nốt, Nhại theo, Xây tháp hợp âm, Đua âm giai, Mạnh hay nhẹ
- **Sáng tạo:** chơi tự do có nhận diện hợp âm, phòng thu (ghi chồng, sửa, nhập và xuất MIDI, xuất âm thanh)
- **Âm thanh:** 18 tiếng có sẵn, SoundFont hoặc file riêng, trống đệm, vang và dội

## Giao diện

- Mỗi nhóm chức năng có một cặp màu riêng, khai báo trong `Views/Theme.swift`
- Hình minh họa và chú chim Nốt được vẽ bằng code trong `Views/Artwork.swift`, không cần file ảnh

## Cấu trúc

- `Sources/KeyraCore`: luật bài học, game, ghi nốt, xuất MIDI; không phụ thuộc giao diện
- `Sources/Keyra`: giao diện SwiftUI, âm thanh, kết nối MIDI
- `Tests/KeyraCoreTests`: kiểm thử phần lõi
