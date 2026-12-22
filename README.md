# Keyra

App macOS giúp tự học piano bằng đàn MIDI, bàn phím máy tính hoặc chuột. Viết bằng Swift và SwiftUI, không cần mạng.

## Chạy app

Cần macOS 14 trở lên và Xcode 16 trở lên.

1. Mở `Package.swift` bằng Xcode.
2. Chọn scheme **Keyra**, đích **My Mac**, rồi nhấn **Run** (⌘R).

Hoặc chạy `swift run Keyra` trong Terminal. Chạy kiểm thử bằng `swift test`.

## Chơi bằng bàn phím máy tính

- Phím trắng: `A S D F G H J K L ; '`
- Phím đen: `W E T Y U O P`
- `Z` / `X`: xuống / lên một quãng tám

Khi cắm đàn MIDI qua USB, app tự nhận đàn.

## Đã có

- Tìm nốt (nốt hay sai xuất hiện nhiều hơn), âm giai Đô trưởng có số ngón, hợp âm trưởng/thứ với ba thế bấm
- Game Nốt rơi
- Ghi, nghe lại, xuất `.mid`, lưu lại 5 phút vừa chơi
- Đổi tiếng đàn, dùng file `.sf2`, `.dls` hoặc file âm thanh riêng
- Giao diện sáng, tối hoặc theo máy

## Cấu trúc

- `Sources/KeyraCore`: luật bài học, game, ghi nốt, xuất MIDI; không phụ thuộc giao diện
- `Sources/Keyra`: giao diện SwiftUI, âm thanh, kết nối MIDI
- `Tests/KeyraCoreTests`: kiểm thử phần lõi
