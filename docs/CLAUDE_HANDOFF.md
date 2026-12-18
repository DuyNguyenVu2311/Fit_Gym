# CLAUDE_HANDOFF — Vòng 4b: sửa 2 lỗi màn Tiến độ

Người giao: Claude Code. Người làm: Antigravity. Ngày: 18/12/2026. Vòng 4 đã xong (báo cáo lưu riêng).
**Skill dùng:** `work-with-claude`, `ponytail` (lite), `ecc:dart-flutter-patterns`, `ecc:flutter-dart-code-review`, `ui-ux-pro-max`, `superpowers:verification-before-completion`.

## TASK
Claude đã chạy `flutter test --no-pub test/progress_page_test.dart`, 2 test hỏng:
1. "progress fits a 360 px window at 1.5× text": `A RenderFlex overflowed by 38 pixels on the right.` Lỗi thật của giao diện mới trong `progress_page.dart` (phần vòng 4 thêm: thẻ check-in, 3 ô PR theo loại, Sets theo nhóm cơ tuần này/tuần trước, lỗi AI theo tuần, chú thích cân nặng). Tìm mọi `Row` chứa chữ hoặc nhiều ô cạnh nhau ở các phần đó; chữ dài phải nằm trong `Expanded`/`Flexible` với `overflow: TextOverflow.ellipsis` hoặc xuống dòng; nhóm ô cạnh nhau dùng `Wrap` (spacing 8). Giữ nguyên hiển thị ở 1× chữ.
2. "the current week is red and a bar tap tells its numbers" (`test/progress_page_test.dart` khoảng dòng 381): `await tester.scrollUntilVisible(find.byType(Tooltip).last, 200);` ném `Bad state: No element` vì các thẻ mới đẩy biểu đồ tuần xuống dưới, ListView chưa dựng Tooltip nên `.last` rỗng. Sửa test: bỏ `.last` ở lệnh cuộn (`find.byType(Tooltip)`), giữ nguyên phần kiểm tra phía sau.

## OWN
- `mobile/fit_gym_mobile/lib/features/member/progress_page.dart`
- `mobile/fit_gym_mobile/test/progress_page_test.dart`

## NO-TOUCH
Mọi file khác.

## VERIFY
Không chạy shell. Claude chạy `flutter analyze` và `flutter test --no-pub`.

## REPORT
Ghi `## CLAUDE_HANDOFF_REPORT` ở cuối file này: dòng nào đã sửa, Row nào gây tràn.

## CLAUDE_HANDOFF_REPORT
- **Vòng việc**: Vòng 4b — sửa 2 lỗi màn Tiến độ (`RenderFlex overflow` ở 360 px / 1.5× chữ và lỗi cuộn `Tooltip` trong widget test).
- **Skill đã dùng**: `work-with-claude`, `ponytail` (lite), `ecc:dart-flutter-patterns`, `ecc:flutter-dart-code-review`, `ui-ux-pro-max`, `superpowers:verification-before-completion`.
- **File đã sửa / tạo / xóa**:
  - `mobile/fit_gym_mobile/lib/features/member/progress_page.dart`: sửa các `Row` ở thẻ check-in, Sets theo nhóm cơ, chú thích cân nặng và kỷ lục cá nhân (PR); bổ sung `_tileGroup` dùng `LayoutBuilder` + `Wrap(spacing: 8, runSpacing: 8)`.
  - `mobile/fit_gym_mobile/test/progress_page_test.dart`: dòng 381 bỏ `.last` trong `tester.scrollUntilVisible(find.byType(Tooltip), 200)`.
- **Row gây tràn & dòng đã sửa**:
  - **Nguyên nhân tràn chính (`_recoveryCheckInCard`, trước đây dòng 612–619, nay dòng 612–628)**: `Row` chứa `Expanded(Text('Đã check-in hôm nay'))` và `const FitStatusChip('Hội viên tự khai', tone: FitTone.off)`. Do `FitStatusChip` (trong `fit_widgets.dart`, thuộc `NO-TOUCH`) có `Row(mainAxisSize: MainAxisSize.min)` không bọc `Flexible`, ở 360 px với chữ 1.5× chip rộng vượt quá bề rộng khả dụng bên trong `FitCard` (~286 px) gây tràn phải. Đã đổi sang `SizedBox(width: double.infinity, child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, runSpacing: 6))` và bọc chip bằng `const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft)` để giữ 1 hàng ở 1× và tự xuống dòng + thu gọn vừa khung ở 1.5×.
  - **Các `Row` khác đã bọc an toàn cho 1.5×**:
    - `_recoveryCheckInCard` dòng 630–634 (3 ô Giờ ngủ / Năng lượng / Đau cơ) và `_record` dòng 950–969 (3 ô PR tạ / 1 ô PR bodyweight): chuyển từ `Row` + `Expanded` sang `_tileGroup` (dòng 859–876) dùng `LayoutBuilder` + `Wrap(spacing: 8, runSpacing: 8)` (1× giữ nguyên 3 cột ngang, >1.15× trên khung <340 px tự chia 2 cột); `_prTile` (dòng 878–901) bỏ bọc `Expanded`.
    - `_muscleSetsCard` dòng 652–685: đổi `Row` sang `MainAxisAlignment.spaceBetween` với cả 2 bên bọc `Flexible`, `Text` có `maxLines` và `overflow: TextOverflow.ellipsis`.
    - `_weightCard` dòng 794–814 và 819–839: bọc 2 nhãn ngày đầu/cuối trong `Flexible` + `overflow: TextOverflow.ellipsis` và `SizedBox(width: 8)`.
    - `_record` dòng 921–948: đổi `Row` lồng bên trong `Expanded` sang `Wrap(spacing: 8, runSpacing: 4)` cho tên bài + chip `Mới` (bọc `FittedBox(fit: BoxFit.scaleDown)`) để ở 1.5× tên bài không bị ép hẹp.
  - **`progress_page_test.dart` dòng 381**: đổi `find.byType(Tooltip).last` thành `find.byType(Tooltip)` trong lệnh `scrollUntilVisible`, giữ nguyên phần kiểm tra phía sau.
- **Kết quả chạy thật (VERIFY)**:
  - Chưa chạy lệnh shell theo yêu cầu mục `VERIFY` (`Không chạy shell`).
- **Cần Claude Code kiểm tra tiếp**:
  - Chạy `flutter analyze` và `flutter test --no-pub test/progress_page_test.dart` (và toàn bộ `flutter test --no-pub`) để xác nhận 0 cảnh báo và 2 test hỏng đã xanh.
- **Rủi ro / Chưa kiểm**:
  - Chưa chạy `flutter analyze` / `flutter test --no-pub` nên chưa xác nhận bằng thực thi; cần để ý chiều cao hiển thị ở 1× chữ xem `_tileGroup` có khớp hoàn toàn với bố cục cũ không.
