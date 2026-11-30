# FitGym hội viên

Ứng dụng Flutter cho hội viên. Màn hình và màu sắc theo `docs/IOS_DESIGN_3.md` ở thư mục gốc dự án.

## Kết nối API

Chạy `FitGym.Api` tại `http://localhost:5202`. Trên iOS Simulator và Flutter Web, ứng dụng mặc định dùng địa chỉ này. Android emulator mặc định dùng `http://10.0.2.2:5202`. Với điện thoại thật hoặc API ở máy khác, truyền địa chỉ có thể truy cập từ thiết bị:

```bash
flutter run --dart-define=FITGYM_API_URL=https://api.example.com
```

Đăng nhập trả bearer token. Trên iOS, Android và desktop, token được lưu bằng `flutter_secure_storage` và được xóa khi đăng xuất hoặc đổi mật khẩu. Bản Web giữ token trong bộ nhớ của tab. Mật khẩu không được lưu.

## Chạy và kiểm tra

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Thư mục `ios/` đã có trong dự án. Cần Mac và Xcode để chạy trên iOS Simulator hoặc tạo bản iOS. `flutter build web` dùng được trên Windows.

Tab Lịch tập dùng API kế hoạch và buổi tập: hội viên bấm "Đề xuất kế hoạch", xem trước rồi "Áp dụng kế hoạch". Chưa có kế hoạch thì Lịch tập và Tiến độ hiển thị trạng thái trống.

## Giao diện và tài nguyên

- Hệ màu, chữ và widget dùng chung: `lib/core/ui/`. Chỉ có nền sáng.
- Phông chữ trong `assets/fonts/`: Be Vietnam Pro và Barlow Condensed, giấy phép SIL Open Font License (`OFL-BeVietnamPro.txt`, `OFL-BarlowCondensed.txt`).
- Icon: `lucide_icons_flutter` (MIT). Mã QR: `qr_flutter` (BSD-3-Clause).
- Hình cơ thể và nhóm cơ (`lib/core/ui/body_figure.dart`) do dự án tự vẽ, không dùng hình bên ngoài.

