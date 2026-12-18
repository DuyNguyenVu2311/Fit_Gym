# Antigravity — Đợt 2 Phần B: Hôm nay, check-in sheet, recovery sheet

Người giao: Claude Code, 18/12/2026. Đọc trước: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, `docs/KE_HOACH_THIET_KE_LAI.md` mục "Thiết kế lại giao diện toàn app" và "Phần B", `docs/design/v4/TIEN_BO_TOI.md` (đợt 1 đã duyệt chạy, giữ cùng ngôn ngữ), `lib/core/ui/fit_tokens.dart`, `fit_widgets.dart`, `fit_effects.dart`.
Skill: ui-ux-pro-max:design, unslop:unslop, superpowers (verification-before-completion), ponytail lite, graphify. Cần thêm thì find-skills.

## Mục tiêu
Phong cách hiện đại thể thao, chỉ đổi trình bày: số liệu chữ đậm hẹp cỡ lớn kiểu bảng điểm (`FitText.number`), nút ấn lún + `HapticFeedback.lightImpact`, thẻ hiện lần lượt khi vào màn (dùng `FitEntrance` có sẵn), hiệu ứng mừng ngắn khi check-in xong và khi lưu check-in nghỉ ngơi, vòng tiến độ tuần, chuyển trạng thái mượt. Tắt mọi hiệu ứng khi `MediaQuery.disableAnimationsOf(context)`.

## OWN (chỉ sửa các file này, KHÔNG tạo file mới)
- `mobile/fit_gym_mobile/lib/features/home/home_tab.dart`
- `mobile/fit_gym_mobile/lib/features/home/check_in_sheet.dart`
- `mobile/fit_gym_mobile/lib/features/member/recovery_sheet.dart`
- `mobile/fit_gym_mobile/lib/core/ui/fit_effects.dart` (chỉ thêm widget hiệu ứng dùng chung, không đổi chữ ký có sẵn)

## NO-TOUCH
`api_client.dart`, mọi `*_models.dart`, `src/**`, `database/**`, `test/**`, `progress_page.dart`, `member_home_page.dart`, `docs/CODEX_HANDOFF.md`, `context.md`.

## Ràng buộc
- Không đổi API, model, đích điều hướng, kiểm tra dữ liệu nhập, `Key(...)`, chuỗi chữ test đang tìm (giữ nguyên văn bản nút, tiêu đề). Không thêm, bớt chức năng. Không thêm thư viện.
- Số lời gọi `api.`/`apiClient.` và `Navigator.` mỗi file giữ nguyên.
- Màu, chữ, khoảng cách lấy từ `fit_tokens.dart`; không hex mới. 360 px, chữ 1,5× không tràn; vùng bấm ≥ 48 px; `Semantics` cho nút chỉ có icon.
- Văn bản theo `QUY_TAC_VIET.md`: không dấu chấm than, không emoji, không số bịa.

## REPORT
Ghi `## REPORT_DOT2` ở cuối file này: file đã sửa, thay đổi trình bày từng màn, chuỗi chữ nào đổi (nếu có, Claude sửa test), rủi ro. Claude chạy `flutter analyze`, `flutter test`, playwright-cli.

## REPORT_DOT2

### File đã sửa
- `mobile/fit_gym_mobile/lib/core/ui/fit_effects.dart`
- `mobile/fit_gym_mobile/lib/features/home/home_tab.dart`
- `mobile/fit_gym_mobile/lib/features/home/check_in_sheet.dart`
- `mobile/fit_gym_mobile/lib/features/member/recovery_sheet.dart`

### Thay đổi trình bày
- `fit_effects.dart`: thêm 4 widget dùng chung mà không đổi chữ ký có sẵn gồm `FitStaggerEntrance` (hiện thẻ lần lượt bằng một `AnimationController` và `Interval`, không dùng `Timer`), `FitHapticPress` (bọc `FitPressEffect` kèm `HapticFeedback.lightImpact`), `FitProgressRing` (vòng tiến độ `CustomPaint` + `TweenAnimationBuilder`) và `FitStateSwitcher` (`AnimatedSwitcher` chuyển trạng thái mờ). Tất cả tự tắt chuyển động và rung khi `MediaQuery.disableAnimationsOf(context)` bật.
- `home_tab.dart`: bọc các khối thẻ bằng `FitStaggerEntrance` theo thứ tự từ 0 đến 5; tăng cỡ số liệu bảng điểm `FitText.number` (30 ở thẻ gói, 32 ở thẻ buổi hôm nay, 24 ở thẻ gói ngang, 22 ở ngày sắp tới); nâng vùng bấm nút chuông thông báo và các nút chữ lên tối thiểu 48 px kèm `Semantics` cho nút chuông; đổi hàng tiện ích, dòng sắp tới và danh sách gói sang `FitHapticPress`; thêm vòng tiến độ tuần `FitProgressRing` cùng tỷ lệ `$done/$total` vào `_weekProgress` (giữ `PlateRow` bên dưới để không tràn ở 360 px, chữ 1,5×); thêm `FitStateSwitcher` cho thẻ mời bổ sung hồ sơ và sheet hồi phục nhóm cơ; co giãn chiều cao hàng gói ngang theo `MediaQuery.textScalerOf(context)`. Giữ nguyên số lời gọi `apiClient.` và `Navigator.` (2 lời gọi `Navigator.`).
- `check_in_sheet.dart`: đổi `_option` trong chooser sang `FitHapticPress` kèm khung biểu tượng bo góc và vùng bấm tối thiểu 56 px; bọc nội dung sheet QR bằng `SingleChildScrollView` và co kích thước `QrImageView` theo `LayoutBuilder` để không tràn ở 360 px; thêm `FitStateSwitcher` cho 3 trạng thái tải, lỗi, mã QR; thêm khung đếm ngược dạng bảng điểm gồm `FitCompletionBurst` khi cấp mã mới, chuỗi đếm ngược gốc và `FitProgressRing` kèm số giây `FitText.number`; rung nhẹ khi tải xong mã hoặc bấm nút. Giữ nguyên số lời gọi `apiClient.` (2) và `Navigator.` (4).
- `recovery_sheet.dart`: chia 3 nhóm nhập (giờ ngủ, năng lượng, đau cơ) thành các `FitCard` bọc `FitStaggerEntrance`; tăng cỡ số giờ ngủ lên `FitText.number(28)` và các nút mức 1 đến 5 lên chiều cao 48 px dùng `FitHapticPress` + `AnimatedContainer` (giữ nguyên toàn bộ `Key` `recovery-sleep`, `recovery-energy-1..5`, `recovery-soreness-1..5`, `recovery-save`); thêm `FitStateSwitcher` chuyển sang `FitCompletionBurst` (`Đã lưu check-in nghỉ ngơi`) sau khi lưu xong rồi gọi `Navigator.pop(context, advice)` khi hiệu ứng kết thúc. Giữ nguyên số lời gọi `api.` (1) và `Navigator.` (1).

### Chuỗi chữ đã đổi
- Không đổi chuỗi chữ nào trong các tiêu đề, nút, nhãn hoặc thông báo test đang tìm.
- Chuỗi mới bổ sung khi hiển thị trạng thái mừng lưu thành công trong `recovery_sheet.dart`: `Đã lưu check-in nghỉ ngơi`.

### Rủi ro và phần chưa kiểm
- Chưa chạy `flutter analyze`, `flutter test` và `playwright-cli` (do yêu cầu không chạy shell trong lượt này); Claude cần chạy kiểm tra thực tế ở bước tiếp theo.
- Cần kiểm trong test của `recovery_sheet.dart` (nếu có test chỉ gọi `pump()` mà không gọi `pumpAndSettle()` sau khi bấm `Lưu`) vì `FitCompletionBurst` chờ 380 ms trước khi gọi `Navigator.pop` khi hiệu ứng đang bật.
