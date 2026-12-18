# CODEX_HANDOFF — Vòng 6: cập nhật test màn Tiến độ theo giao diện mới

Người giao: Claude Code. Người làm: Codex. Ngày: 18/12/2026. Vòng 5 đã xong, Claude đã chạy VERIFY SQL thay (đạt).
Quy tắc: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, ponytail lite. Không commit, không push.

## TASK
Antigravity vừa làm lại `lib/features/member/progress_page.dart` (gọi thêm `api.progressInsights()` = GET `/api/member/progress/insights`; thẻ check-in, PR theo loại, Sets theo nhóm cơ, lỗi AI theo tuần, cân nặng). 2 test trong `mobile/fit_gym_mobile/test/progress_page_test.dart` hỏng:
- "progress shows consistency, week change, records and recovery"
- "the current week is red and a bar tap tells its numbers"
Sửa test cho khớp giao diện mới: thêm phản hồi giả cho `/api/member/progress/insights` (dạng JSON xem `ProgressInsights.fromJson` trong `lib/features/member/progress_models.dart`), đổi chuỗi kỳ vọng PR cũ sang nhãn mới ("Nặng nhất", "1RM ước tính", "Hiệp nhiều kg nhất", "Nhiều Reps nhất"). Nếu thấy lỗi thật trong `progress_page.dart` (không phải test cũ), KHÔNG sửa file đó, ghi rõ vào REPORT. Thêm 1 test: bài tay không (`heaviestKg` null) chỉ hiện "Nhiều Reps nhất".

## OWN
- `mobile/fit_gym_mobile/test/progress_page_test.dart`

## NO-TOUCH
Mọi file khác.

## VERIFY
Sandbox có thể không chạy được `flutter test`; thử `flutter test --no-pub test/progress_page_test.dart` trong `mobile/fit_gym_mobile`, nếu treo thì ghi vào REPORT, Claude chạy thay.

## REPORT
Ghi `## CODEX_HANDOFF_REPORT` ở cuối file này.

## CODEX_HANDOFF_REPORT
- Vòng việc: 6.
- Skill đã dùng: ponytail lite; quy-tac-viet-nghiem-ngat.
- File trong OWN đã sửa: `mobile/fit_gym_mobile/test/progress_page_test.dart`.
- Thay đổi: mock GET `/api/member/progress/insights`; fixture PR dùng `heaviestKg`, `bestSetVolumeKg`, `mostReps`; test kiểm tra bốn nhãn mới và case tay không với `heaviestKg: null`.
- Hành vi UI/API/CSDL: chỉ thay đổi kiểm thử, không sửa mã ứng dụng.
- Rà `progress_page.dart`: thấy các nhãn PR theo handoff; không thấy lỗi ứng dụng cần ghi nhận trong phần đã rà.
- VERIFY: `dart format test/progress_page_test.dart` hoàn tất. `flutter test --no-pub test/progress_page_test.dart` không in kết quả sau khoảng 60 giây; đã dừng bằng Ctrl+C theo điều kiện handoff.
- Cần Claude chạy lại lệnh `flutter test --no-pub test/progress_page_test.dart` trong `mobile/fit_gym_mobile`.
- Cần xử lý tiếp: mục 7 và 8 của `context.md` chưa cập nhật vì nằm ngoài OWN.
- Chưa kiểm: chưa có kết quả Flutter test hoặc `flutter analyze`; `graphify query` không chạy được do thiếu Python tại đường dẫn đã cấu hình.
