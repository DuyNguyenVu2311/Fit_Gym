# Antigravity — Đợt 3 Phần B: Tập luyện (lịch, xem trước kế hoạch, ghi buổi tập, tổng kết buổi)

Người giao: Claude Code, 18/12/2026. Đọc trước: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, `docs/KE_HOACH_THIET_KE_LAI.md` mục "Thiết kế lại giao diện toàn app" và "Phần B", `docs/design/v4/TIEN_BO_TOI.md` (đợt 1 đã duyệt chạy, giữ cùng ngôn ngữ), `lib/core/ui/fit_tokens.dart`, `fit_widgets.dart`, `fit_effects.dart`.
Skill: ui-ux-pro-max:design, unslop:unslop, superpowers (verification-before-completion), ponytail lite, graphify. Cần thêm thì find-skills.

## Mục tiêu
Phong cách hiện đại thể thao, chỉ đổi trình bày: số liệu chữ đậm hẹp cỡ lớn kiểu bảng điểm (`FitText.number`), nút ấn lún + `HapticFeedback.lightImpact`, thẻ hiện lần lượt khi vào màn (dùng `FitEntrance` có sẵn), hiệu ứng mừng khi xong buổi và đạt PR, vòng tiến độ số hiệp đã ghi, chuyển trạng thái mượt. Tắt mọi hiệu ứng khi `MediaQuery.disableAnimationsOf(context)`.

## OWN (chỉ sửa các file này, KHÔNG tạo file mới)
- `mobile/fit_gym_mobile/lib/features/member/schedule_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/plan_preview_page.dart`
- `mobile/fit_gym_mobile/lib/features/workout/workout_log_page.dart`
- `mobile/fit_gym_mobile/lib/features/workout/workout_summary_page.dart`

Dùng lại widget hiệu ứng đợt 2 trong `lib/core/ui/fit_effects.dart` (`FitStaggerEntrance`, `FitHapticPress`, `FitProgressRing`, `FitStateSwitcher`, `FitCompletionBurst`); không sửa file đó. Hiệu ứng mừng khi xong buổi và khi đạt PR ở màn tổng kết.

## NO-TOUCH
`api_client.dart`, mọi `*_models.dart`, `src/**`, `database/**`, `test/**`, `progress_page.dart`, `member_home_page.dart`, `docs/CODEX_HANDOFF.md`, `context.md`.

## Ràng buộc
- Không đổi API, model, đích điều hướng, kiểm tra dữ liệu nhập, `Key(...)`, chuỗi chữ test đang tìm (giữ nguyên văn bản nút, tiêu đề). Không thêm, bớt chức năng. Không thêm thư viện.
- Số lời gọi `api.`/`apiClient.` và `Navigator.` mỗi file giữ nguyên.
- Màu, chữ, khoảng cách lấy từ `fit_tokens.dart`; không hex mới. 360 px, chữ 1,5× không tràn; vùng bấm ≥ 48 px; `Semantics` cho nút chỉ có icon.
- Văn bản theo `QUY_TAC_VIET.md`: không dấu chấm than, không emoji, không số bịa.

## REPORT
Ghi `## REPORT_DOT3` ở cuối file này: file đã sửa, thay đổi trình bày từng màn, chuỗi chữ nào đổi (nếu có, Claude sửa test), rủi ro. Claude chạy `flutter analyze`, `flutter test`, playwright-cli.


## Lỗi đợt 2 cần tránh
Dart không cho `x case final y?` trong biểu thức ba ngôi (đợt 2 làm `home_tab.dart` không biên dịch được). Dùng `snap.hasData ? ... snap.requireData : ...` hoặc `if-case` trong câu lệnh. Mọi widget có `onPressed`/lưu dữ liệu giữ nguyên thứ tự gọi API.

## REPORT_DOT3

### File đã sửa (đúng danh sách OWN, không tạo file mới)
- `mobile/fit_gym_mobile/lib/features/member/schedule_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/plan_preview_page.dart`
- `mobile/fit_gym_mobile/lib/features/workout/workout_log_page.dart`
- `mobile/fit_gym_mobile/lib/features/workout/workout_summary_page.dart`

### Thay đổi trình bày từng màn
- `schedule_page.dart`:
  - Thêm `FitStaggerEntrance` cho tiêu đề, thẻ lịch tháng, khối số liệu tháng và phần chi tiết ngày chọn.
  - Đổi 2 ô thống kê (`Ngày có tập`, `Buổi bỏ lỡ`) sang số cỡ lớn kiểu bảng điểm (`FitText.number(36)`), gắn `FitProgressRing` hiển thị tiến độ buổi đã hoàn thành trong tháng; tự xếp dọc khi màn dưới 360 px hoặc chữ trên 1,25×.
  - Bọc khối chi tiết ngày chọn bằng `FitStateSwitcher` để chuyển ngày mượt; đưa nhãn trạng thái ngày vào pill có màu từ `FitColors` và tự xuống dòng khi chữ lớn.
  - Nút chuyển tháng trước/sau đặt vùng bấm 48×48 px, có `Semantics` và `HapticFeedback.lightImpact()` (tắt khi `disableAnimationsOf`).
  - Mỗi dòng bài tập dùng `FitHapticPress` có hiệu ứng ấn lún + rung nhẹ, tối thiểu cao 48 px, tự đưa `PlateRow` xuống dưới khi chữ lớn.
  - Giữ nguyên 4 lời gọi `apiClient.` và 3 lời gọi `Navigator.`.
- `plan_preview_page.dart`:
  - Bọc chuyển trạng thái tải/lỗi/xem trước bằng `FitStateSwitcher`.
  - Thêm `FitStaggerEntrance` cho tiêu đề, 3 ô chỉ số (`FitText.number(34)`), thẻ ghi chú (giữ nguyên `ValueKey('cardio-note')`, `ValueKey('safe-loss-note')`, `ValueKey('bodyweight-note')`), thẻ lịch tuần và nút áp dụng.
  - Tự xếp dọc 3 ô chỉ số và chuyển `_dayRow` sang bố cục 2 tầng khi màn dưới 360 px hoặc chữ trên 1,25×; thêm phản hồi rung nhẹ khi bấm `Áp dụng kế hoạch`.
  - Giữ nguyên 3 lời gọi `apiClient.` và 1 lời gọi `Navigator.`.
- `workout_log_page.dart`:
  - Thêm thẻ tiến độ buổi tập ở đầu danh sách với `FitProgressRing` hiển thị số hiệp đã ghi / tổng số hiệp (`$doneSets/$totalSets`, `FitText.number(28)`).
  - Đưa đồng hồ buổi tập vào pill trên `FitBackHeader`; thêm `FitStaggerEntrance` cho thẻ tiến độ và từng thẻ bài tập; thêm pill tiến độ hiệp (`$doneInEx/${rows.length}`) trên từng thẻ bài tập.
  - Bọc trạng thái tải/lỗi/nội dung và thanh đếm giờ nghỉ bằng `FitStateSwitcher`; thêm `FitProgressRing` đếm ngược thời gian nghỉ trên thanh `_restBar`.
  - Nút kiểm tra tư thế AI, nút đánh dấu hiệp (`ValueKey('done-${x.exerciseId}-$n')`), `Thêm hiệp`, `Bớt hiệp`, `Bỏ qua` đều có vùng bấm tối thiểu 48 px; gắn `Semantics` cho nút chỉ có icon.
  - Giữ nguyên `IconButton` cho `ValueKey('done-${x.exerciseId}-$n')` và không gắn `HapticFeedback.lightImpact()` vào `_toggle` để tránh làm lệch bài test `the phone vibrates when the rest ends` trong `workout_log_test.dart`.
  - Giữ nguyên 5 lời gọi `apiClient.` và 4 lời gọi `Navigator.`.
- `workout_summary_page.dart`:
  - Dùng `FitStaggerEntrance` cho phần mừng xong buổi, khối 3 chỉ số (`FitText.number(32)`), khối kỷ lục mới và nút `Xong`.
  - Giữ `FitCompletionBurst` ở đầu màn khi xong buổi và thêm `FitCompletionBurst` cạnh mục `Kỷ lục mới` khi `summary.newRecords.isNotEmpty`.
  - Tự xếp dọc 3 ô chỉ số khi màn dưới 360 px hoặc chữ trên 1,25×; thêm `HapticFeedback.lightImpact()` (tắt khi `disableAnimationsOf`) khi bấm `Xong`.
  - Giữ nguyên 0 lời gọi `apiClient.` và 1 lời gọi `Navigator.`.

### Chuỗi chữ đã đổi
- Không đổi chuỗi chữ nút, tiêu đề, thông báo hay `Key(...)` nào hiện có. Có thêm chuỗi hiển thị mới `hiệp đã ghi` cạnh `$doneSets/$totalSets` ở thẻ vòng tiến độ trong `workout_log_page.dart`.

### Rủi ro và phần chưa kiểm
- Chưa chạy `flutter analyze`, `flutter test --no-pub` và `playwright-cli` do yêu cầu không chạy shell trong lượt này.
- Cần Claude kiểm lại bố cục thực tế ở 360 px với cỡ chữ 1,5× cho bảng nhập hiệp trong `workout_log_page.dart` (cột `Lần trước` + `kg` + `Lần` + nút `✓`) và kiểm `workout_log_test.dart` trên máy chạy thật.
