# Antigravity — Đợt 5 Phần B: Hội viên (gói tập, gia hạn, lịch sử, thông báo, đổi mật khẩu)

Người giao: Claude Code, 18/12/2026. Đọc trước: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, `docs/KE_HOACH_THIET_KE_LAI.md` mục "Thiết kế lại giao diện toàn app" và "Phần B", `docs/design/v4/TIEN_BO_TOI.md` (đợt 1 đã duyệt chạy, giữ cùng ngôn ngữ), `lib/core/ui/fit_tokens.dart`, `fit_widgets.dart`, `fit_effects.dart`.
Skill: ui-ux-pro-max:design, unslop:unslop, superpowers (verification-before-completion), ponytail lite, graphify. Cần thêm thì find-skills.

## Mục tiêu
Phong cách hiện đại thể thao, chỉ đổi trình bày: số liệu chữ đậm hẹp cỡ lớn kiểu bảng điểm (`FitText.number`), nút ấn lún + `HapticFeedback.lightImpact`, thẻ hiện lần lượt khi vào màn (dùng `FitEntrance` có sẵn), số tiền và ngày dạng bảng điểm, dòng thời gian lịch sử, trạng thái thanh toán rõ ràng, chuyển trạng thái mượt. Tắt mọi hiệu ứng khi `MediaQuery.disableAnimationsOf(context)`.

## OWN (chỉ sửa các file này, KHÔNG tạo file mới)
- `mobile/fit_gym_mobile/lib/features/member/subscriptions_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/renewal_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/history_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/notifications_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/change_password_page.dart`

Dùng lại widget trong `lib/core/ui/fit_effects.dart`; không sửa file đó. Số tiền hiện bằng `FitText.number` kiểu bảng điểm; nút thanh toán/gia hạn giữ nguyên luồng và kiểm tra dữ liệu. Ô mật khẩu giữ nguyên quy tắc kiểm tra và thông báo lỗi.

## NO-TOUCH
`api_client.dart`, mọi `*_models.dart`, `src/**`, `database/**`, `test/**`, `progress_page.dart`, `member_home_page.dart`, `docs/CODEX_HANDOFF.md`, `context.md`.

## Ràng buộc
- Không đổi API, model, đích điều hướng, kiểm tra dữ liệu nhập, `Key(...)`, chuỗi chữ test đang tìm (giữ nguyên văn bản nút, tiêu đề). Không thêm, bớt chức năng. Không thêm thư viện.
- Số lời gọi `api.`/`apiClient.` và `Navigator.` mỗi file giữ nguyên.
- Màu, chữ, khoảng cách lấy từ `fit_tokens.dart`; không hex mới. 360 px, chữ 1,5× không tràn; vùng bấm ≥ 48 px; `Semantics` cho nút chỉ có icon.
- Văn bản theo `QUY_TAC_VIET.md`: không dấu chấm than, không emoji, không số bịa.

## REPORT
Ghi `## REPORT_DOT5` ở cuối file này: file đã sửa, thay đổi trình bày từng màn, chuỗi chữ nào đổi (nếu có, Claude sửa test), rủi ro. Claude chạy `flutter analyze`, `flutter test`, playwright-cli.


## Lỗi đợt 2 cần tránh
Dart không cho `x case final y?` trong biểu thức ba ngôi (đợt 2 làm `home_tab.dart` không biên dịch được). Dùng `snap.hasData ? ... snap.requireData : ...` hoặc `if-case` trong câu lệnh. Mọi widget có `onPressed`/lưu dữ liệu giữ nguyên thứ tự gọi API.


## Lỗi đợt 3 cần tránh
Thanh nghỉ trong `workout_log_page.dart` tràn 9,6 px ở 360 px vì `Text` số lớn đặt cạnh `Spacer`. Số cỡ lớn trong `Row` phải nằm trong `Expanded`/`Flexible` + `FittedBox(fit: BoxFit.scaleDown)`.

## REPORT_DOT5

### File đã sửa
- `mobile/fit_gym_mobile/lib/features/member/subscriptions_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/renewal_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/history_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/notifications_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/change_password_page.dart`

### Thay đổi trình bày từng màn
- `subscriptions_page.dart`:
  - Bọc trạng thái tải/lỗi/nội dung và danh sách sau lọc trong `FitStateSwitcher`; bộ lọc `ChoiceChip` giữ nguyên nhãn, dùng màu từ `FitColors`, kích thước vùng chạm `MaterialTapTargetSize.padded`, có `HapticFeedback.lightImpact()` khi chưa tắt hiệu ứng.
  - Thẻ gói tập vào tuần tự bằng `FitStaggerEntrance`; gói đang hiệu lực hiển thị số ngày còn lại kiểu bảng điểm (`FitText.number(36)`) trong `Flexible` + `FittedBox(scaleDown)`, đổi sang `FitColors.warn` khi còn từ 7 ngày trở xuống, giữ nguyên chuỗi `Còn $left ngày`.
  - Khối mã đăng ký, ngày bắt đầu, ngày kết thúc đặt trong nền `FitColors.bg` với chữ số `FitText.number(17)`.
  - Dải trạng thái thanh toán tô nền mềm (`positiveSoft`/`warnSoft`/`raised`), chấm màu và số tiền `FitText.number(18)` bên phải, giữ nguyên chuỗi trạng thái và phương thức.
- `renewal_page.dart`:
  - Bọc trạng thái tải và bảng báo giá trong `FitStateSwitcher`; các khối vào tuần tự bằng `FitStaggerEntrance`.
  - Thẻ gói hiện tại bọc số ngày còn lại (`FitText.number(40)`) trong `Flexible` + `FittedBox(scaleDown)`, cảnh báo `FitColors.warn` khi còn từ 7 ngày trở xuống.
  - Dòng chọn gói đổi sang `FitHapticPress` + `AnimatedContainer` (tắt chuyển động khi `disableAnimationsOf`), vùng chạm tối thiểu 56 px, có `Semantics(button: true, selected: on)`, giá tiền `FitText.number(22)` trong `Flexible` + `FittedBox(scaleDown)`.
  - Bảng báo giá dùng `FitText.number(18)` cho ngày và khuyến mãi (`FitColors.positive`), `FitText.number(30)` màu `FitColors.accent` cho tổng tiền; khối lỗi đặt trong nền `FitColors.negativeSoft`.
  - `PaymentQrPage` và `PaymentQrCard`: vào tuần tự bằng `FitStaggerEntrance`, số tiền `FitText.number(34)` trong `FittedBox(scaleDown)` cạnh `FitStatusChip('Chờ xác nhận', tone: FitTone.warn)`, chuyển trạng thái tải QR bằng `FitStateSwitcher`, thêm `Semantics(image: true, label: 'Mã QR giao dịch')` cho ảnh QR.
- `history_page.dart`:
  - Bọc trạng thái tải/lỗi/nội dung trong `FitStateSwitcher`; 3 khối (tóm tắt, thanh toán, lượt vào phòng) vào tuần tự bằng `FitStaggerEntrance`.
  - Hai ô `FitStatTile` đầu màn tự xếp dọc khi `textScaler > 1.25` để không tràn ở 360 px.
  - Dòng thanh toán hiển thị số tiền `FitText.number(22)` và `FitStatusChip` (trong `FittedBox(scaleDown)`), biểu tượng trong khung 40×40; dòng QR chờ xác nhận dùng `FitHapticPress` + `Semantics(button: true)` và nhãn `Xem mã QR` trên nền `FitColors.accentSoft`.
  - Danh sách lượt vào phòng đổi sang dòng thời gian dọc (trục nối `FitColors.line` và nút tròn `FitColors.accent`/`FitColors.t3`), thời gian dùng `FitText.number(17)` trong `FittedBox(scaleDown)`, phương thức đặt trong thẻ nhỏ `FitColors.raised`.
- `notifications_page.dart`:
  - Bọc trạng thái tải/lỗi/nội dung và vùng chuyển chủ đề trong `FitStateSwitcher`; nút `Đánh dấu đã đọc` đặt vùng chạm tối thiểu 48×48 và `HapticFeedback.lightImpact()`.
  - Thanh chọn chủ đề vào bằng `FitEntrance`, từng tab dùng `FitHapticPress` + `AnimatedContainer` (tôn trọng `disableAnimationsOf`).
  - Nhóm theo ngày vào tuần tự bằng `FitStaggerEntrance`, thêm đường kẻ ngang cạnh nhãn ngày; dòng thông báo chưa đọc dùng `FitHapticPress` (tối thiểu 56 px), giờ hiển thị bằng `FitText.number(15)` trong `FittedBox(scaleDown)`.
- `change_password_page.dart`:
  - Các khối vào tuần tự bằng `FitStaggerEntrance`; gom 3 `TextFormField` (giữ đúng thứ tự 0, 1, 2 và nguyên bộ kiểm tra/thông báo lỗi) vào `FitCard`.
  - Khung quy tắc mật khẩu thêm thanh tiến độ 5 đoạn (`AnimatedContainer`, tắt khi `disableAnimationsOf`) và bộ đếm `$metCount/5` bằng `FitText.number(18)`, giữ nguyên biểu tượng `LucideIcons300.circleCheck` chỉ dùng cho 5 dòng quy tắc.
  - Khối lỗi bọc trong `FitStateSwitcher` với nền `FitColors.negativeSoft`; hộp thoại thành công thêm `FitCompletionBurst(size: 52)` và vùng chạm 48×48 cho nút `Đăng nhập lại`.

### Chuỗi chữ thay đổi
- Không đổi chuỗi chữ, tiêu đề, nhãn nút, thông báo lỗi hay `Key(...)` nào test đang kiểm tra.
- Giữ nguyên số lời gọi `apiClient.` và `Navigator.` ở cả 5 file.

### Rủi ro và phần chưa kiểm
- Chưa chạy `flutter analyze`, `flutter test` và `playwright-cli` do ràng buộc không chạy shell ở lượt này; Claude cần chạy kiểm chứng đầy đủ.
- `IntrinsicHeight` kết hợp `Expanded` trong dòng thời gian của `history_page.dart` và độ rộng `FitStatusChip` ở 360 px chữ 1,5× cần được xác nhận trực tiếp khi chạy test và chụp màn hình web.
