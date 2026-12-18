# Antigravity — Phần A giao diện: bảo lưu trong app, thẻ gói, tiến độ theo kế hoạch

Người giao: Claude Code, 18/12/2026. Backend đã xong và đã kiểm (commit 7157245). Đọc: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, `docs/KE_HOACH_THIET_KE_LAI.md` mục "Phần A", `docs/design/v4/TIEN_BO_TOI.md`, `lib/core/ui/fit_effects.dart`.
Skill: ui-ux-pro-max:design, unslop:unslop, superpowers, ponytail lite, graphify.

## Dữ liệu có sẵn (KHÔNG sửa các file này)
- `ApiClient.loadFreezes()` → `List<MemberFreeze>` (`lib/features/member/freeze_models.dart`); `ApiClient.requestFreeze(FreezeRequest)` → id, lỗi 400 ném `ApiException` có thông báo tiếng Việt từ máy chủ: hiển thị nguyên văn.
- `CurrentSubscription` (`member_models.dart`) có thêm `effectiveEndDate`, `frozenUntil`, `maxFreezeDays`, `pendingFreeze`.
- `ApiClient.loadPlanProgress()` → `PlanProgress?` (null khi chưa có kế hoạch `DangApDung`), trường: `planName`, `weekIndex`, `totalWeeks`, `endDate`, `thisWeek {planned, completed, missed}`, `sessionsLeft`, `last4Weeks {checkInDays, trainedDays, checkInWithoutTraining}`.

## Việc
1. Tab Tôi (`member_home_page.dart`):
   - Nút "Bảo lưu" mở sheet gửi yêu cầu: chọn ngày bắt đầu (từ hôm nay đến ngày hết hạn), số ngày 1..`maxFreezeDays`, lý do (tùy chọn). `maxFreezeDays == 0` → chỉ hiện "Gói hiện tại không áp dụng bảo lưu" và nút đóng. `pendingFreeze == true` → hiện "Đang chờ quầy duyệt" kèm ngày và số ngày từ `loadFreezes()`, không cho gửi thêm. Gửi xong: thông báo, tải lại gói.
   - Thẻ gói: hạn dùng hiện `effectiveEndDate` (nếu khác `NgayKetThuc` thì ghi "đã cộng ngày bảo lưu"); nếu `frozenUntil != null` hiện nhãn "Đang bảo lưu đến dd/MM".
   - Danh sách "Lịch sử bảo lưu" ngắn (tối đa 3 dòng, trạng thái ChoDuyet/DaDuyet/TuChoi hiện chữ tiếng Việt).
2. Tab Tiến bộ (`progress_page.dart`): thêm thẻ "Theo kế hoạch" ngay dưới thẻ tóm tắt tuần: tên kế hoạch, "Tuần X/Y", vòng `FitProgressRing` completed/planned, số buổi lỡ hiện màu trung tính kèm câu "Có thể dời buổi lỡ sang ngày trống trong tuần", số buổi còn lại, ngày kết thúc. Khối "4 tuần gần nhất": ngày check-in cửa, ngày có ghi hiệp, ngày vào mà không ghi hiệp. `null` → thẻ mời "Áp dụng một kế hoạch để theo dõi tiến độ" (dẫn tới đích lịch tập hiện có nếu đã có hàm điều hướng trong file; không tạo đích mới). Lỗi tải → chỉ ẩn thẻ này, phần khác giữ nguyên.

## OWN (KHÔNG tạo file mới)
- `mobile/fit_gym_mobile/lib/features/home/member_home_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/progress_page.dart`

## NO-TOUCH
`api_client.dart`, mọi `*_models.dart`, `src/**`, `database/**`, `test/**`, `fit_effects.dart`, các trang khác.

## Ràng buộc
- Chỉ thêm đúng các lời gọi API mới nêu trên; lời gọi cũ giữ nguyên. Giữ mọi `Key` và chuỗi đang có. Thêm `Key`: `freeze-start`, `freeze-days`, `freeze-reason`, `freeze-submit`, `plan-progress`.
- Màu/chữ từ `fit_tokens.dart`; 360 px và chữ 1,5× không tràn (số lớn trong Row dùng `Flexible` + `FittedBox`); vùng bấm ≥ 48 px; tắt hiệu ứng khi `disableAnimations`.
- Dart không cho `x case ... ?` trong biểu thức ba ngôi.
- Văn bản theo `QUY_TAC_VIET.md`, không số bịa.

## REPORT
Ghi `## REPORT_PHAN_A` cuối file này: file sửa, lời gọi API mới, Key mới, chuỗi mới, rủi ro.

## REPORT_PHAN_A

- **File sửa:**
  - `mobile/fit_gym_mobile/lib/features/home/member_home_page.dart`
  - `mobile/fit_gym_mobile/lib/features/member/progress_page.dart`
- **Lời gọi API mới:**
  - `widget.apiClient.loadFreezes()` trong `_MemberHomePageState._loadAccountDetails()` (`member_home_page.dart`)
  - `widget.apiClient.requestFreeze(FreezeRequest(...))` trong `_FreezeRequestSheetState._submit()` (`member_home_page.dart`)
  - `widget.apiClient.loadPlanProgress()` trong `_ProgressPageState._loadPlanProgress()` (`progress_page.dart`)
- **Key mới:**
  - `Key('freeze-start')` (ô chọn ngày bắt đầu trong `_FreezeRequestSheet`)
  - `Key('freeze-days')` (ô nhập số ngày bảo lưu trong `_FreezeRequestSheet`)
  - `Key('freeze-reason')` (ô nhập lý do trong `_FreezeRequestSheet`)
  - `Key('freeze-submit')` (nút gửi yêu cầu bảo lưu trong `_FreezeRequestSheet`)
  - `Key('plan-progress')` (thẻ "Theo kế hoạch" ở cả trạng thái có kế hoạch và trạng thái `null` trong `progress_page.dart`)
- **Chuỗi mới:**
  - Tab Tôi (`member_home_page.dart`): `Lịch sử bảo lưu`, `Chờ duyệt`, `Đã duyệt`, `Từ chối`, `Hạn đến <dd/MM/yyyy> (đã cộng ngày bảo lưu)`, `Đang bảo lưu đến <dd/MM>`, `Chưa có gói tập đang hiệu lực để bảo lưu`, `Đang chờ quầy duyệt`, `Bắt đầu <dd/MM/yyyy> · <N> ngày`, `Lý do: <text>`, `Gói hiện tại không áp dụng bảo lưu`, `Đã gửi yêu cầu bảo lưu, chờ quầy duyệt`, `Tối đa <N> ngày, gửi quầy duyệt trước khi áp dụng`, `Ngày bắt đầu`, `Số ngày bảo lưu (1–<N> ngày)`, `Lý do (tùy chọn)`, `Nhập số ngày từ 1 đến <N>`, `Không gửi được yêu cầu bảo lưu, hãy thử lại`, `Gửi yêu cầu bảo lưu`, `Đóng`
  - Tab Tiến bộ (`progress_page.dart`): `Theo kế hoạch`, `Áp dụng một kế hoạch để theo dõi tiến độ`, `Mở lịch tập`, `Tuần <X>/<Y>`, `Hoàn thành <completed>/<planned> buổi tuần này`, `Còn <N> buổi · kết thúc <dd/MM/yyyy>`, `<N> buổi lỡ`, `Có thể dời buổi lỡ sang ngày trống trong tuần`, `0 buổi lỡ tuần này`, `4 tuần gần nhất`, `Ngày check-in cửa`, `Ngày có ghi hiệp`, `Ngày vào không ghi hiệp`
- **Rủi ro:**
  - Chưa chạy `flutter analyze`, `flutter test` và kiểm tra trực tiếp bằng `playwright-cli` do phiên này bị cấm chạy lệnh shell.
  - Ở `ProgressPage`, nút `Mở lịch tập` chỉ hiện khi có callback `onOpenSchedule` (được truyền từ `MemberHomePage` bằng `setState(() => _tab = 1)` hiện có); nếu mở `ProgressPage` độc lập không truyền callback, thẻ `null` chỉ hiện chữ mời.
  - Khi `pendingFreeze == true` nhưng `loadFreezes()` chưa kịp tải hoặc lỗi mạng, sheet chỉ hiện `Đang chờ quầy duyệt` và nút `Đóng` mà không có chi tiết ngày/số ngày.
  - Chưa cập nhật `context.md` và chưa chạy `graphify update .` vì ngoài danh sách `OWN` và cấm chạy shell.
