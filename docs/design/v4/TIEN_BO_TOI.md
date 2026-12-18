# Thiết kế lại Tiến bộ và tab Tôi (vòng 8)

## Màn Tiến bộ (`progress_page.dart`)

- **Đưa phần tóm tắt lên đầu màn:** chuyển thẻ so sánh tuần này với tuần trước (`ValueKey('this-week')`) lên vị trí đầu tiên ngay dưới tiêu đề `Tiến bộ`. Thẻ hiển thị 3 chỉ số chính (Buổi tập, Khối lượng hoặc Số lần không tạ, Tổng Sets) kèm mức thay đổi so với tuần trước và 1 khung bước tiếp theo ưu tiên cao nhất ở cuối thẻ. Khi màn hẹp hoặc chữ phóng to trên 1,2×, 3 ô chuyển thành 3 hàng dọc để không tràn khung 360 px.
- **Chuẩn hóa bố cục thẻ và rút gọn chữ:** mỗi thẻ chi tiết giữ cấu trúc gồm tiêu đề, nút `"i"` (vùng bấm 48×48 px mở sheet giải thích ngắn), con số chính cỡ lớn, mức so sánh tuần trước và 1 dòng bước tiếp theo. Phần giải thích dài của Tập đều, 8 tuần gần nhất, Kỷ lục cá nhân và Cân nặng được chuyển vào nút `"i"`.
- **Sets theo nhóm cơ dạng thanh ngang:** thay danh sách chữ bằng cặp thanh ngang theo từng nhóm cơ (thanh xanh `FitColors.accent` cho tuần này, thanh xám `FitColors.line` cho tuần trước), sắp theo số Sets tuần này giảm dần, gắn `Semantics` cho từng dòng và giữ 1 dòng chú thích `preprint Pelland 2025`.
- **Kỷ lục cá nhân gọn 1 dòng mỗi bài:** mỗi bài hiển thị tên bài, nhãn `Mới` (nếu trong 7 ngày) và chỉ số chính bên phải; bài tay không chỉ hiển thị `Reps`. Chạm vào dòng mở bottom sheet hiển thị đủ 3 loại PR (`Nặng nhất`, `1RM ước tính`, `Hiệp nhiều kg nhất`) hoặc `Nhiều Reps nhất` cho bài tay không, kèm nút mở chi tiết bài tập.
- **Không tô đỏ cho buổi lỡ và biểu đồ:** thay `FitColors.plateRed` bằng `FitColors.accent` ở viền tuần này (thẻ Tập đều) và cột tuần này (biểu đồ 8 tuần), dùng nền trung tính `FitColors.raised` cho tuần chưa tập, tránh hiển thị buổi lỡ như thất bại. Thẻ check-in giữ nguyên nhãn `Hội viên tự khai`.
- **Giữ nguyên `MuscleRecoveryCard`:** không sửa lớp này và giữ nguyên vị trí gọi `MuscleRecoveryCard(_muscles!)`.

## Tab Tôi (`member_home_page.dart`)

- **Thẻ đầu hiển thị gói tập và 4 thao tác nhanh:** đưa thông tin gói hiện tại, trạng thái hiệu lực, số ngày còn lại (cảnh báo `FitColors.warn` khi còn từ 7 ngày trở xuống) và hạn sử dụng lên thẻ đầu tiên ngay dưới hàng định danh hội viên. Bên dưới là 4 nút thao tác nhanh (`Gia hạn`, `Bảo lưu`, `Thanh toán`, `Check-in`) tự chuyển từ 4 cột sang lưới 2×2 khi màn hẹp hoặc chữ 1,5×. Nút `Bảo lưu` mở sheet giải thích quy trình duyệt tại quầy kèm lối mở hợp đồng và gọi quầy, không thêm API mới.
- **Sửa mục tiêu và chỉ số cơ thể tại chỗ:** gom mục `Mục tiêu & chỉ số cơ thể` với 3 dòng chạm trực tiếp vào `OnboardingPage` (`goal`/`schedule` cho mục tiêu, `height`/`weight`/`targetWeight` cho chỉ số cơ thể) và `TrainingProfilePage` cho hồ sơ đầy đủ, dùng lại `loadOnboarding()` đang có.
- **Gom cài đặt về một mục `Cài đặt`:** đưa `Camera và khuôn mặt`, `Nhắc check-in nghỉ ngơi` (giữ nguyên `Key('reminder-time')`, `Key('reminder-switch')` và logic lưu giờ/công tắc), `Dinh dưỡng` (mở màn trống `Tính năng dinh dưỡng sắp có`), `Thông báo` và `Đổi mật khẩu` vào cùng một thẻ.
- **Bỏ mục lặp với tab khác:** gỡ mục `Tập luyện` riêng và dòng `Lịch sử kiểm tra tư thế` (lỗi AI theo tuần đã nằm trong tab Tiến bộ).

## Quy chuẩn màu, chuyển động và tiếp cận

- Chỉ dùng màu, chữ và bo góc từ `fit_tokens.dart`; không dùng đỏ hoặc cam cho nút và biểu đồ, chỉ giữ `FitColors.negative` cho hành động đăng xuất.
- Dùng `FitEntrance` và `FitPressEffect` từ `fit_effects.dart`, tự tắt hiệu ứng khi `MediaQuery.disableAnimationsOf(context)` bật.
- Vùng bấm tối thiểu 48 px cho hàng, nút `"i"` và nút thao tác nhanh; gắn `Semantics` cho biểu đồ 8 tuần, lưới tập đều, thanh ngang Sets và đường cân nặng.
