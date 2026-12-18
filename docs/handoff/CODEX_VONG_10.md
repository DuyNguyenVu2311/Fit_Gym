# CODEX vòng 10 — widget test cho giao diện Phần A

Người giao: Claude Code, 18/12/2026. Đọc `docs/handoff/AGY_PHAN_A.md` (yêu cầu + REPORT_PHAN_A) và mẫu mock trong `mobile/fit_gym_mobile/test/progress_page_test.dart`, `test/account_screens_test.dart`, `test/member_navigation_test.dart`.
Skill: superpowers:test-driven-development, ponytail lite.

## TASK (chỉ test, không sửa lib)
1. `test/progress_page_test.dart`: thẻ `plan-progress` hiện `Tuần X/Y`, `Hoàn thành c/p buổi tuần này`, số buổi lỡ, 3 số 4 tuần khi `/api/member/progress/plan` trả dữ liệu; hiện câu mời khi trả 204/null; lỗi 500 chỉ ẩn thẻ, các thẻ khác còn.
2. Test tab Tôi (file test hiện có phù hợp nhất): `maxFreezeDays == 0` → sheet hiện `Gói hiện tại không áp dụng bảo lưu`; `pendingFreeze` → `Đang chờ quầy duyệt`, không có `freeze-submit`; gửi hợp lệ → POST `/api/member/freezes` đúng body `{start, days, reason}` và thông báo `Đã gửi yêu cầu bảo lưu, chờ quầy duyệt`; 400 → hiện nguyên văn `message`; `effectiveEndDate` khác hạn gốc → `(đã cộng ngày bảo lưu)`.
Nếu test lộ lỗi thật trong lib: KHÔNG sửa lib, ghi lại trong REPORT.

## OWN
`mobile/fit_gym_mobile/test/progress_page_test.dart`, `mobile/fit_gym_mobile/test/account_screens_test.dart`, `mobile/fit_gym_mobile/test/member_navigation_test.dart`.

## VERIFY
`dart format` các file test. Flutter test có thể treo trong sandbox; Claude chạy.

## REPORT

- `progress_page_test.dart`: thêm test dữ liệu thẻ tiến độ theo kế hoạch, phản hồi 204 và lỗi 500 chỉ ẩn thẻ này.
- `account_screens_test.dart`: thêm test gói không được bảo lưu, yêu cầu đang chờ, body POST hợp lệ, lỗi 400 và hạn gói sau bảo lưu.
- `member_navigation_test.dart`: không đổi nội dung.
- `dart format` chạy trên cả ba file `OWN`: hoàn tất, 1 file được format lại.
- Flutter test chưa chạy trong phiên Codex theo mục `VERIFY`; Claude Code chạy phần này.
- Lỗi trong `lib`: chưa xác định vì chưa chạy Flutter test. Không sửa file `lib`.
