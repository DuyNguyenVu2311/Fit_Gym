# CODEX vòng 8b — sửa test sau khi Antigravity thiết kế lại Tiến bộ và tab Tôi

Người giao: Claude Code. Ngày 18/12/2026. Chạy song song với vòng 7 (`docs/CODEX_HANDOFF.md`), không đụng file của vòng 7.
Skill: ponytail lite, superpowers:test-driven-development, ecc:flutter-test, ecc:dart-flutter-patterns.
Không commit, không push.

## Bối cảnh
Antigravity vừa thiết kế lại `lib/features/member/progress_page.dart` và `lib/features/home/member_home_page.dart` (chỉ giao diện; Claude đã đối chiếu: không có lời gọi API mới, nghiệp vụ giữ nguyên). Báo cáo của Antigravity ở cuối `docs/CLAUDE_HANDOFF.md` (mục CLAUDE_HANDOFF_REPORT) liệt kê chuỗi đã đổi.
Kết quả Claude chạy: `docs/handoff/vong8_test_fail.txt` (đầy đủ). 6 test hỏng:
- test/account_screens_test.dart: "account tab shows the package, warns near expiry, the gym and AI history"
- test/member_navigation_test.dart: "member can open exercises, goals and password from five tabs"
- test/progress_page_test.dart: "progress shows consistency, week change, records and recovery", "bodyweight PR shows only the most reps", "without a weekly target it shows the count and offers to set one", "the current week is red and a bar tap tells its numbers"
Thêm 3 cảnh báo analyzer `unnecessary_non_null_assertion` ở `progress_page.dart` dòng 488, 490, 640.

## TASK
1. Đọc giao diện mới, sửa từng test cho khớp (đổi chuỗi tìm, cách cuộn tới, mở sheet mới trước khi kiểm). GIỮ NGUYÊN ý kiểm tra của từng test: cùng hành vi nghiệp vụ phải còn được kiểm (ví dụ PR tay không chỉ hiện Reps; tuần hiện tại tô màu nổi bật và chạm cột ra số; không có mục tiêu tuần thì hiện số buổi và nút đặt mục tiêu). Không xóa test, không bỏ lệnh expect nào; nếu một hành vi thật sự không còn trên giao diện thì ghi rõ vào REPORT, không tự sửa giao diện để test qua.
2. Bỏ 3 dấu `!` thừa trong `progress_page.dart` (chỉ 3 chỗ đó).

## OWN
- `mobile/fit_gym_mobile/test/account_screens_test.dart`
- `mobile/fit_gym_mobile/test/member_navigation_test.dart`
- `mobile/fit_gym_mobile/test/progress_page_test.dart`
- `mobile/fit_gym_mobile/lib/features/member/progress_page.dart` (chỉ 3 dòng `!`)

## VERIFY
Thử `flutter test --no-pub <3 file test>` trong `mobile/fit_gym_mobile` (nếu treo trong sandbox thì ghi lại, Claude chạy thay).

## REPORT

- `account_screens_test.dart`: đổi locator sang `Lịch sử AI đánh giá tư thế`. Giữ nguyên các kỳ vọng về Squat, số Reps, ngày buổi tập và độ tin cậy.
- `member_navigation_test.dart`: mở hợp đồng từ tên gói trong thẻ đầu. Dùng hai nút `Thanh toán` và `Check-in` để mở lịch sử; giữ kiểm tra hồ sơ tập luyện và đổi mật khẩu.
- `progress_page_test.dart`: kiểm tra `2/3` trong thẻ `this-week`, cuộn tới `Tập đều` để kiểm tra streak, rồi chạm Squat và Push-up để kiểm tra PR trong sheet. Biểu đồ được tìm qua `8 tuần gần nhất` và tuần hiện tại được kiểm bằng `FitColors.accent`.
- `progress_page.dart`: bỏ ba dấu `!` khỏi các lần dùng `now` tại ba vị trí cảnh báo analyzer.
- Hành vi không còn trên giao diện trong các test này: không ghi nhận. Lối vào lịch sử AI vẫn có, với nhãn mới `Lịch sử AI đánh giá tư thế`.
- VERIFY: đã thử `flutter test --no-pub test/account_screens_test.dart test/member_navigation_test.dart test/progress_page_test.dart`. Lệnh không trả log sau hơn hai phút nên đã dừng. `flutter --version` cũng không trả log sau 10 giây. Chưa xác nhận kết quả test hoặc analyzer; cần chạy lại khi Flutter khởi chạy được.
