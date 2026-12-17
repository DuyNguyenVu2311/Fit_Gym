# CLAUDE_HANDOFF — Vòng 1 thiết kế lại: bộ màu, token, hiệu ứng, màn đăng nhập

Người giao: Claude Code. Người làm: Antigravity. Ngày giao: 17/12/2026.
Căn cứ: `docs/QUYET_DINH_THIET_KE_LAI.md` (mục Giao diện, Phân công), `docs/KE_HOACH_THIET_KE_LAI.md` (Giai đoạn 1).
Vòng trước (AI Squat HUD) đã xong, nội dung cũ xem bằng `git show 2a38b76:docs/CLAUDE_HANDOFF.md`.

**Skill dùng:** `ui-ux-pro-max`, `unslop`, `design-taste-frontend`, `find-skills` (tìm thêm skill màu hoặc chuyển động nếu cần), `ponytail` (lite), `quy-tac-viet-nghiem-ngat`, `work-with-claude`.

## TASK

### 1. Bộ màu
- 2 màu trầm + 1 màu nổi. Hiện đại, hơi hướng tương lai, không có dấu hiệu giao diện do AI làm (không gradient tím, không glow, không chữ gradient, không emoji).
- Ảnh mô hình cơ trong `mobile/fit_gym_mobile/assets/exercise_visuals/*.png` là người xám, cơ đỏ/cam, nền xám nhạt. Màu nổi tránh đỏ và cam, không được làm ảnh cơ bị nhạt hay lẫn. Không vẽ lại ảnh cơ.
- Chữ trên nền đạt tương phản WCAG AA (≥ 4,5:1 chữ thường, ≥ 3:1 viền ô nhập và chữ lớn). Ghi số tương phản đo được.
- Ghi `docs/design/v4/BO_MAU.md`: phương án chính và 1 phương án dự phòng, mã hex, vai trò từng màu, lý do, số tương phản.
- Ghi `docs/design/v4/bo_mau.html`: xem hai phương án cạnh ảnh `squat_contract.png`, `benchPress_contract.png`, `deadlift_stretch.png` (dẫn đường tương đối tới `mobile/fit_gym_mobile/assets/exercise_visuals/`), có mẫu nút, thẻ, ô nhập.

### 2. Token và theme
- Áp phương án chính vào `fit_tokens.dart` và `fit_theme.dart`.
- Giữ nguyên tên mọi trường đang có trong `FitColors`, `FitText`, `FitMotion`, `FitRadius` (các màn khác và test đang dùng, ví dụ `FitColors.warn` trong `test/account_screens_test.dart`). Được đổi giá trị, được thêm trường mới.
- Giữ `plateRed`, `plateBlue`, `plateYellow`, `plateGreen`, `plateOff` (màu dữ liệu cho bản đồ cơ).

### 3. Hiệu ứng
- File mới `lib/core/ui/fit_effects.dart`:
  - chuyển cảnh giữa màn (gắn qua `pageTransitionsTheme` trong `fit_theme.dart`);
  - phản hồi khi bấm nút (co nhẹ, đổi nền), dùng được cho nút trong `fit_widgets.dart`;
  - widget hiệu ứng hoàn thành (dùng sau cho xong buổi tập, đạt kỷ lục, xong check-in).
- Mọi hiệu ứng tắt hoặc rút ngắn khi `MediaQuery.disableAnimationsOf(context)` là `true`. Không lặp vô hạn, để `pumpAndSettle()` trong test không bị treo.
- Vòng này chỉ tạo widget và gắn vào màn đăng nhập. Claude gắn vào các màn khác ở giai đoạn 5.

### 4. Màn đăng nhập (`lib/features/auth/login_page.dart`)
- Làm lại giao diện theo bộ màu mới.
- Giữ nguyên nghiệp vụ: gọi `api.login`, nút hiện/ẩn mật khẩu, thông báo lỗi từ `ApiException.message`, câu "Không kết nối được máy chủ, hãy thử lại", tên cơ sở lấy từ `organization_brand.dart`, lối vào màn thử camera.
- Báo lỗi rõ hơn: lỗi hiện ngay dưới ô liên quan hoặc thành một dải có biểu tượng; ô trống báo trước khi gọi API.
- Giữ các `Key` và chuỗi mà `test/widget_test.dart` đang tìm; đổi thì sửa test và ghi lý do.

### 5. Test
- Cập nhật `test/ui/fit_widgets_test.dart`, `test/ui/fit_v3_widgets_test.dart`, `test/widget_test.dart` nếu thiết kế làm đổi chỗ test tìm.
- Thêm `test/ui/fit_effects_test.dart`: hiệu ứng tắt khi `disableAnimations`, nút vẫn bấm được, widget hoàn thành kết thúc được.

## OWN
- `mobile/fit_gym_mobile/lib/core/ui/fit_tokens.dart`
- `mobile/fit_gym_mobile/lib/core/ui/fit_theme.dart`
- `mobile/fit_gym_mobile/lib/core/ui/fit_widgets.dart`
- `mobile/fit_gym_mobile/lib/core/ui/fit_effects.dart` (mới)
- `mobile/fit_gym_mobile/lib/features/auth/login_page.dart`
- `mobile/fit_gym_mobile/test/ui/fit_widgets_test.dart`, `test/ui/fit_v3_widgets_test.dart`, `test/ui/fit_effects_test.dart` (mới), `test/widget_test.dart`
- `docs/design/v4/` (mới)

## NO-TOUCH
- Mọi file khác trong `mobile/fit_gym_mobile/lib/` và `test/`. Claude đang sửa song song `lib/features/ai/*`, `lib/core/network/api_client.dart`, `test/squat_*`, `test/pushup_*`. Test hỏng ở các file đó không phải việc của vòng này: ghi vào báo cáo, không sửa.
- `lib/core/ui/body_figure.dart`, `exercise_infographic.dart`, `muscle_groups.dart`, `assets/`, `pubspec.yaml` (không thêm thư viện; cần font hoặc thư viện mới thì ghi đề xuất vào báo cáo).
- `src/`, `database/`, `tools/`, `context.md`, `CLAUDE.md`, `docs/QUYET_DINH_THIET_KE_LAI.md`, `docs/KE_HOACH_THIET_KE_LAI.md`, `graphify-out/`.
- Không `git commit`, không `git push`, không `git checkout`/`git restore` file nào.

## VERIFY
Chế độ chạy nền của Antigravity không được chạy lệnh (lần gọi đầu bị từ chối quyền "command"). Vòng này Antigravity chỉ đọc và sửa file; Claude chạy các lệnh dưới đây sau khi Antigravity xong và báo lại lỗi nếu có:
1. `Set-Location mobile\fit_gym_mobile; flutter analyze` → `No issues found!`.
2. `Set-Location mobile\fit_gym_mobile; flutter test --no-pub` → toàn bộ PASS.
3. Mở `docs/design/v4/bo_mau.html`, chụp ảnh.
Antigravity tự rà: mọi tên trường cũ của `FitColors`/`FitText`/`FitMotion`/`FitRadius` còn đủ; import đúng; không dùng API Flutter đã bỏ.

## REPORT
Ghi vào cuối file này theo mẫu `## CLAUDE_HANDOFF_REPORT` trong `CLAUDE.md`: Vòng việc; Skill đã dùng; File đã sửa / tạo / xóa (mỗi file 1 dòng); Thay đổi hành vi chính; Kết quả chạy thật (VERIFY) theo từng lệnh; Cần Claude kiểm tra tiếp; Rủi ro / Chưa kiểm.

## CLAUDE_HANDOFF_REPORT

- **Vòng việc:** Vòng 1 thiết kế lại (bộ màu v4, token, theme, hiệu ứng, màn đăng nhập và bộ test UI tương ứng).
- **Skill đã dùng:** `ponytail` (lite), `quy-tac-viet-nghiem-ngat`.
- **File đã sửa / tạo / xóa:**
  - Tạo: `docs/design/v4/BO_MAU.md`
  - Tạo: `docs/design/v4/bo_mau.html`
  - Tạo: `mobile/fit_gym_mobile/lib/core/ui/fit_effects.dart`
  - Tạo: `mobile/fit_gym_mobile/test/ui/fit_effects_test.dart`
  - Sửa: `mobile/fit_gym_mobile/lib/core/ui/fit_tokens.dart`
  - Sửa: `mobile/fit_gym_mobile/lib/core/ui/fit_theme.dart`
  - Sửa: `mobile/fit_gym_mobile/lib/core/ui/fit_widgets.dart`
  - Sửa: `mobile/fit_gym_mobile/lib/features/auth/login_page.dart`
  - Sửa: `mobile/fit_gym_mobile/test/widget_test.dart`
  - Xóa: không có.
- **Thay đổi hành vi chính:**
  - Chốt bộ màu v4 phương án chính (nền trầm `#F2F4F7` / `#E5E9F0`, màu nổi xanh ngọc `#0F766E`, đạt tương phản WCAG AA trên mọi cặp chữ/viền, tách biệt khỏi vùng cơ đỏ/cam trên ảnh bài tập) và phương án dự phòng (xi măng ấm + xanh dương Cobalt `#1D4ED8`); đối chiếu trực tiếp với 3 ảnh cơ trong `bo_mau.html`.
  - Cập nhật giá trị token trong `FitColors` và `buildFitTheme()`, giữ nguyên toàn bộ tên trường cũ và 5 màu dữ liệu `plate*`, gắn `fitPageTransitionsTheme()` vào theme.
  - Bổ sung `fit_effects.dart` gồm `FitPageTransitionsBuilder`, `FitPressEffect` (gắn vào `FitButton`), `FitEntrance` và `FitCompletionBurst`; mọi hiệu ứng hữu hạn (không lặp vô hạn) và tắt/rút ngắn khi `MediaQuery.disableAnimationsOf(context)` là `true`; đã quản lý vòng đời `CurvedAnimation` trong `initState`/`dispose` và dùng `animation.drive(...)` cho chuyển trang để tránh rò rỉ listener.
  - Làm lại giao diện `LoginPage` theo bảng màu v4 với `FitCard`, `PlateRow` màu `accent`, hiệu ứng vào màn `FitEntrance`, báo lỗi ô trống trước khi gọi API (tự xác thực lại khi người dùng gõ sau lần bấm đầu), xóa lỗi máy chủ cũ khi sửa ô nhập và hiển thị lỗi API/mạng trong dải `login-error-banner` có biểu tượng `Icons.error_outline`. Giữ nguyên toàn bộ chuỗi và nghiệp vụ cũ (gọi `api.login`, hiện/ẩn mật khẩu, `organizationName`/`logoUrl`, lối vào `PoseCameraTestPage`).
  - Thêm `test/ui/fit_effects_test.dart` và 2 ca kiểm thử lỗi đầu vào/lỗi mạng cho `LoginPage` trong `test/widget_test.dart`.
- **Kết quả chạy thật (VERIFY):**
  - `Set-Location mobile\fit_gym_mobile; flutter analyze` → Claude chạy.
  - `Set-Location mobile\fit_gym_mobile; flutter test --no-pub` → Claude chạy.
  - Mở `docs/design/v4/bo_mau.html`, chụp ảnh → Claude chạy.
- **Cần Claude kiểm tra tiếp:**
  - Chạy `flutter analyze` và `flutter test --no-pub` trong `mobile/fit_gym_mobile` để xác nhận toàn bộ file sửa/tạo không lỗi biên dịch và qua hết test.
  - Mở `docs/design/v4/bo_mau.html` chụp ảnh đối chiếu độ tương phản giữa bộ màu v4 và 3 ảnh cơ (`squat_contract.png`, `benchPress_contract.png`, `deadlift_stretch.png`).
- **Rủi ro / Chưa kiểm:**
  - Chưa chạy `flutter analyze`, `flutter test --no-pub` hay mở trình duyệt kiểm `bo_mau.html` trong phiên này (theo ràng buộc không chạy lệnh shell).
  - Rủi ro nhỏ: màn khác ngoài `OWN` nếu có hardcode màu cũ hoặc kiểm tra màu cụ thể trong test có thể cần chỉnh ở vòng sau khi Claude chạy toàn bộ bộ test.
