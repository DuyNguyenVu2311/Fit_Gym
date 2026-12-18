# Antigravity — Đợt 6 Phần B: Onboarding, hồ sơ tập luyện, khuôn mặt, rà màn đăng nhập

Người giao: Claude Code, 18/12/2026. Đọc trước: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, `docs/KE_HOACH_THIET_KE_LAI.md` mục "Thiết kế lại giao diện toàn app" và "Phần B", `docs/design/v4/TIEN_BO_TOI.md` (đợt 1 đã duyệt chạy, giữ cùng ngôn ngữ), `lib/core/ui/fit_tokens.dart`, `fit_widgets.dart`, `fit_effects.dart`.
Skill: ui-ux-pro-max:design, unslop:unslop, superpowers (verification-before-completion), ponytail lite, graphify. Cần thêm thì find-skills.

## Mục tiêu
Phong cách hiện đại thể thao, chỉ đổi trình bày: số liệu chữ đậm hẹp cỡ lớn kiểu bảng điểm (`FitText.number`), nút ấn lún + `HapticFeedback.lightImpact`, thẻ hiện lần lượt khi vào màn (dùng `FitEntrance` có sẵn), thanh tiến độ các bước, thẻ lựa chọn ấn lún, chỉ số cơ thể dạng bảng điểm, chuyển trạng thái mượt. Tắt mọi hiệu ứng khi `MediaQuery.disableAnimationsOf(context)`.

## OWN (chỉ sửa các file này, KHÔNG tạo file mới)
- `mobile/fit_gym_mobile/lib/features/onboarding/onboarding_page.dart`
- `mobile/fit_gym_mobile/lib/features/onboarding/training_profile_page.dart`
- `mobile/fit_gym_mobile/lib/features/face/face_enroll_page.dart` (chỉ khung, chữ, nút; KHÔNG đổi luồng camera, đồng ý sinh trắc, `FaceSource`)
- `mobile/fit_gym_mobile/lib/features/face/face_settings_page.dart`
- `mobile/fit_gym_mobile/lib/features/auth/login_page.dart` (chỉ rà cho đồng bộ với các đợt trước; màn này đã duyệt ở vòng 1, đổi tối thiểu)

Dùng lại widget trong `lib/core/ui/fit_effects.dart`; không sửa file đó. Onboarding: bước hiện thanh tiến độ góc vát, lựa chọn dạng thẻ ấn lún kèm rung nhẹ, chuyển bước trượt. Giữ nguyên mọi `Key` (`days-*` v.v.), kiểm tra dữ liệu nhập, thứ tự bước, tham số `steps`.

## NO-TOUCH
`api_client.dart`, mọi `*_models.dart`, `src/**`, `database/**`, `test/**`, `progress_page.dart`, `member_home_page.dart`, `docs/CODEX_HANDOFF.md`, `context.md`.

## Ràng buộc
- Không đổi API, model, đích điều hướng, kiểm tra dữ liệu nhập, `Key(...)`, chuỗi chữ test đang tìm (giữ nguyên văn bản nút, tiêu đề). Không thêm, bớt chức năng. Không thêm thư viện.
- Số lời gọi `api.`/`apiClient.` và `Navigator.` mỗi file giữ nguyên.
- Màu, chữ, khoảng cách lấy từ `fit_tokens.dart`; không hex mới. 360 px, chữ 1,5× không tràn; vùng bấm ≥ 48 px; `Semantics` cho nút chỉ có icon.
- Văn bản theo `QUY_TAC_VIET.md`: không dấu chấm than, không emoji, không số bịa.

## REPORT
Ghi `## REPORT_DOT6` ở cuối file này: file đã sửa, thay đổi trình bày từng màn, chuỗi chữ nào đổi (nếu có, Claude sửa test), rủi ro. Claude chạy `flutter analyze`, `flutter test`, playwright-cli.


## Lỗi đợt 2 cần tránh
Dart không cho `x case final y?` trong biểu thức ba ngôi (đợt 2 làm `home_tab.dart` không biên dịch được). Dùng `snap.hasData ? ... snap.requireData : ...` hoặc `if-case` trong câu lệnh. Mọi widget có `onPressed`/lưu dữ liệu giữ nguyên thứ tự gọi API.


## Lỗi đợt 3 cần tránh
Thanh nghỉ trong `workout_log_page.dart` tràn 9,6 px ở 360 px vì `Text` số lớn đặt cạnh `Spacer`. Số cỡ lớn trong `Row` phải nằm trong `Expanded`/`Flexible` + `FittedBox(fit: BoxFit.scaleDown)`.

NO-TOUCH thêm: `door_scanner_page.dart`, `face_source.dart`, `onboarding_models.dart`.

## REPORT_DOT6

### File đã sửa (chỉ trong OWN)
- `mobile/fit_gym_mobile/lib/features/onboarding/onboarding_page.dart`
- `mobile/fit_gym_mobile/lib/features/onboarding/training_profile_page.dart`
- `mobile/fit_gym_mobile/lib/features/face/face_enroll_page.dart`
- `mobile/fit_gym_mobile/lib/features/face/face_settings_page.dart`
- `mobile/fit_gym_mobile/lib/features/auth/login_page.dart`

### Thay đổi trình bày từng màn
- `onboarding_page.dart`: đổi thanh tiến độ bước sang dạng vát xiên (`Matrix4.skewX(-0.28)`) kèm `AnimatedContainer` và `Semantics`; thêm chuyển bước trượt ngang (`AnimatedSwitcher` + `SlideTransition` theo hướng tiến/lùi) và `FitStateSwitcher` cho chuyển sang màn sẵn sàng; đổi thẻ chọn (`_option`) và nút chọn (`_pick`) sang `FitHapticPress` (ấn lún + `HapticFeedback.lightImpact`), vùng bấm tối thiểu 48 px, giữ nguyên `ValueKey('days-*')`, `ValueKey('minutes-*')`, `ValueKey('value-*')`; gom phần nhập số vào `FitCard` dạng bảng điểm (`FitText.number(76)` trong `Expanded` + `FittedBox(fit: BoxFit.scaleDown)`), nút giảm/tăng 48×48 px có `Semantics`, thanh kéo dùng màu `FitColors.accent` kèm mốc min/max; thêm khung `FitCard` và bộ đếm `x/3` cho bước chọn nhóm cơ; thêm `FitCompletionBurst` và `FitStaggerEntrance` cho màn hoàn tất. Mọi hiệu ứng tắt khi `MediaQuery.disableAnimationsOf(context)` là true.
- `training_profile_page.dart`: thêm `FitStateSwitcher` cho chuyển trạng thái tải/lỗi/nội dung; thêm bảng điểm đầu màn trong `FitStaggerEntrance` hiển thị TDEE (`FitText.number(34)`) và 3 ô chỉ số cơ thể (`Cao`, `Nặng`, `Cân mục tiêu`) dùng `FitText.number(28)` trong `FittedBox(fit: BoxFit.scaleDown)`, tự chuyển sang xếp dọc khi hệ số phóng chữ lớn hơn 1,25×, bấm từng ô gọi `_edit` tương ứng; đổi các dòng hồ sơ sang `FitHapticPress` với chiều cao tối thiểu 52 px; thêm thanh kéo đầu sheet `_offerPlan`.
- `face_enroll_page.dart`: giữ nguyên luồng camera, đồng ý sinh trắc, `FaceSource` và `ValueKey('face-guide')`; dùng `FitStateSwitcher` giữ chung khóa `face-camera` giữa các trạng thái quét/lưu/lỗi để không dựng lại preview camera; gom 4 mục đồng ý vào `FitCard` có biểu tượng nền `FitColors.accentSoft` và `FitStaggerEntrance`; đóng khung camera trong `FitCard` tối màu, tách thẻ trạng thái có chấm màu theo trạng thái và khung lỗi `FitColors.negativeSoft` có `Semantics(liveRegion: true)`; thay biểu tượng hoàn tất bằng `FitCompletionBurst` + `FitStaggerEntrance`.
- `face_settings_page.dart`: bọc phần thân bằng `FitStateSwitcher`, từng thẻ và nhóm nút bằng `FitStaggerEntrance`; bố cục lại thẻ trạng thái với khung biểu tượng 48×48 px và `Wrap` để không tràn ở 360 px với chữ 1,5×; thêm khung biểu tượng 36×36 px `FitColors.accentSoft` và chiều cao tối thiểu 52 px cho 3 dòng thông tin.
- `login_page.dart`: giữ nguyên bố cục đã duyệt vòng 1, chỉ bổ sung `FittedBox(fit: BoxFit.scaleDown)` cho tiêu đề tên phòng gym `FitText.number(48)`, đặt vùng bấm tối thiểu 48×48 px kèm `HapticFeedback.lightImpact` (tắt khi `disableAnimationsOf`) cho nút hiện/ẩn mật khẩu, bọc `_errorBanner` bằng `FitStateSwitcher` và bọc dòng ghi chú cuối bằng `FitStaggerEntrance`.

### Chuỗi chữ và ràng buộc
- Không đổi chuỗi chữ cũ nào test đang tìm; chỉ thêm nhãn phụ ngắn không trùng khớp test (`Đã chọn`, `Cao`, `Nặng`, `Cân mục tiêu`, `--`, `Tiến độ bước ...`).
- Giữ nguyên số lời gọi `apiClient.` và `Navigator.` ở cả 5 file; không thêm thư viện, không dùng mã màu hex ngoài `fit_tokens.dart`.

### Rủi ro và phần chưa kiểm
- Chưa chạy `flutter analyze`, `flutter test` và `playwright-cli` do không chạy lệnh shell trong đợt này.
- Cần Claude chạy `flutter analyze`, `flutter test` (đặc biệt `onboarding_test.dart`, `face_test.dart`, `account_screens_test.dart`) và kiểm tràn chữ 1,5× ở khung 360 px trên bản web bằng `playwright-cli`.

