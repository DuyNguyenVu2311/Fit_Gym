# CLAUDE_HANDOFF — Nâng cấp trải nghiệm AI Squat (HUD trực tiếp, đếm ngược 3-2-1, bảng chi tiết từng lần)

**Skill kích hoạt bắt buộc:**
- `ponytail` (`lite`)
- `quy-tac-viet-nghiem-ngat`
- `work-with-claude`
- Superpowers: `using-superpowers`, `test-driven-development`, `verification-before-completion`
- ECC: `terminal-ops`, `flutter-dart-code-review`
- UI/UX: `unslop`, `ui-ux-pro-max`

## TASK

Nâng cấp trải nghiệm màn hình kiểm tra tư thế **AI Squat** trong app Flutter (`squat_analyzer.dart`, `squat_check.dart`) mà không làm vỡ luồng `PushupAnalyzer` hoặc các test cũ:

1. **Telemetry trực tiếp trên `SquatAnalyzer` (`mobile/fit_gym_mobile/lib/features/ai/squat_analyzer.dart`):**
   - Bổ sung lớp `LiveFormTelemetry` (hoặc getter read-only trên `SquatAnalyzer`):
     - `double? kneeDeg` (góc gối hiện tại đã làm mượt, null nếu chưa thấy đủ hông–gối–cổ chân)
     - `double? torsoDeg` (góc nghiêng thân hiện tại, null nếu chưa thấy vai–hông)
     - `bool fullBodyVisible` (`true` khi thấy đủ cả hai đầu–chân trong khung hình ở khung gần nhất)
     - `bool depthReached` (`kneeDeg != null && kneeDeg <= depthMaxDeg`, với `depthMaxDeg` đọc từ rule `SQ-DEPTH` `pass.max`, mặc định `100`)
     - `double depthTargetDeg` (mặc định `100` hoặc lấy từ rule `SQ-DEPTH`)
   - Cập nhật các giá trị này sau mỗi lần `addFrame()` (kể cả khi `fullBodyVisible == false`, xóa về `null`/`false` sạch sẽ).
   - Không đổi chữ ký hàm `addFrame`, `finish`, `SquatAnalysis` để giữ tương thích 100% với `PushupAnalyzer` và toàn bộ test cũ.

2. **Đếm ngược chuẩn bị `3-2-1`, HUD trực tiếp và bảng `Chi tiết từng lần` (`mobile/fit_gym_mobile/lib/features/ai/squat_check.dart`):**
   - **Đếm ngược `3-2-1` trên `SquatLivePage`:**
     - Thêm tham số tùy chọn `int countdownSeconds = 3`.
     - Khi `countdownSeconds > 0` và `!MediaQuery.disableAnimationsOf(context)`, hiện bộ đếm `3` → `2` → `1` (`Chuẩn bị vào tư thế...`) trên khung camera trước khi cho `_analyzer` bắt đầu đếm lần (khi hết đếm ngược mới nạp frame vào `_analyzer`).
     - Nếu `MediaQuery.disableAnimationsOf(context)` là `true` hoặc `countdownSeconds == 0`, bỏ qua đếm ngược để không làm chậm/treo `pumpAndSettle()` trong widget test.
   - **HUD trực tiếp trên khung camera (`SquatLivePage`):**
     - Chỉ hiện phần chỉ số góc khi `widget.analyzer is SquatAnalyzer` (để `Push-up` vẫn gọn, không hiện nhầm nhãn `Góc gối` của Squat).
     - Thiết kế theo `unslop` + `ui-ux-pro-max`: nền tối bán trong suốt `Color(0xB3000000)`, bo góc gọn, nhịp spacing 4px, tương phản chữ trắng rõ:
       - Đèn trạng thái toàn thân: chấm xanh + `Đủ toàn thân` khi `fullBodyVisible == true`, chấm vàng/cam + `Lùi lại để thấy toàn thân` khi `false`.
       - Hai chỉ số ngắn: `Góc gối: 95°` (hoặc `--`) và `Thân: 28°`.
       - Thanh tiến độ độ sâu hướng tới ngưỡng `100°` (đổi màu xanh lá + nhãn `Đạt độ sâu` khi `depthReached == true`).
   - **Bảng `Chi tiết từng lần` trên `SquatResultPage`:**
     - Khi `analysis.reps.isNotEmpty`, thêm 1 thẻ gọn `Chi tiết từng lần` hiển thị bảng (`Lần | Góc gối | Thân | Nhịp | Kết quả`):
       - `Lần`: `rep.index`
       - `Góc gối`: `minKneeDeg` (ví dụ `94°`)
       - `Thân`: `torsoAtBottomDeg` (ví dụ `31°`) — nếu là Push-up không có `minKneeDeg` thì bỏ qua hoặc hiển thị theo metric sẵn có của `rep.values`.
       - `Nhịp`: `rep.descentSeconds` (ví dụ `1,4s`)
       - `Kết quả`: `Đạt` nếu lần đó không vượt ngưỡng nào trong `rules`, ngược lại liệt kê ngắn mã lỗi của lần đó (hoặc `Cần chỉnh`).

3. **Cập nhật và bổ sung test (`mobile/fit_gym_mobile/test/squat_check_test.dart`):**
   - Kiểm `LiveFormTelemetry` của `SquatAnalyzer` (cập nhật `kneeDeg`, `torsoDeg`, `fullBodyVisible`, `depthReached` khi có frame, reset khi mất khung).
   - Kiểm widget `SquatLivePage` hiện đếm ngược `3-2-1` khi `countdownSeconds: 3` (và bỏ qua khi `disableAnimations: true` hoặc `countdownSeconds: 0`), hiện HUD `Góc gối`, `Thân`, `Đủ toàn thân` / `Đạt độ sâu`.
   - Kiểm widget `SquatResultPage` hiển thị thẻ `Chi tiết từng lần` khi `analysis.reps` có dữ liệu.
   - Giữ toàn bộ test cũ PASS 100%.

## OWN
- `mobile/fit_gym_mobile/lib/features/ai/squat_analyzer.dart`
- `mobile/fit_gym_mobile/lib/features/ai/squat_check.dart`
- `mobile/fit_gym_mobile/test/squat_check_test.dart`

## NO-TOUCH
- **KHÔNG** chạm `tools/ai_eval/`, `mobile/fit_gym_mobile/assets/ai/`, `context.md`, `graphify-out/`.
- **KHÔNG** chạy `git commit` hoặc `git push`.

## VERIFY
1. `Set-Location mobile\fit_gym_mobile; flutter analyze` → `No issues found!`.
2. `Set-Location mobile\fit_gym_mobile; flutter test --no-pub` → 100% PASS (ghi rõ tổng số test).

## REPORT
Ghi kết quả vào cuối `docs/CLAUDE_HANDOFF.md` và in ra theo đúng mẫu `## CLAUDE_HANDOFF_REPORT`:

```markdown
## CLAUDE_HANDOFF_REPORT
- **Vòng việc**: Nâng cấp trải nghiệm AI Squat (HUD trực tiếp, đếm ngược 3-2-1, bảng chi tiết từng lần)
- **Skill đã dùng**: ...
- **File đã sửa / tạo / xóa**:
  - ...
- **Thay đổi hành vi chính (UI / API / CSDL)**:
  - ...
- **Kết quả chạy thật (VERIFY)**:
  - `flutter analyze`: ...
  - `flutter test --no-pub`: ...
- **Cần Antigravity kiểm tra tiếp**:
  - ...
- **Rủi ro / Chưa kiểm**:
  - ...
```

## CLAUDE_HANDOFF_REPORT
- **Vòng việc**: Nâng cấp trải nghiệm AI Squat (HUD trực tiếp, đếm ngược 3-2-1, bảng chi tiết từng lần)
- **Skill đã dùng**: `ponytail` (lite), `quy-tac-viet-nghiem-ngat`, `using-superpowers`, `test-driven-development`, `verification-before-completion`, `terminal-ops`, `flutter-dart-code-review`, `unslop`, `ui-ux-pro-max`. Không có skill `work-with-claude` trong danh sách skill của Claude Code nên không gọi được.
- **File đã sửa / tạo / xóa**:
  - `mobile/fit_gym_mobile/lib/features/ai/squat_analyzer.dart`: thêm lớp `LiveFormTelemetry` (`kneeDeg`, `torsoDeg`, `fullBodyVisible`, `depthTargetDeg`, getter `depthReached`) và thuộc tính `SquatAnalyzer.telemetry`, cập nhật sau mỗi `add()`; khung không thấy đủ vai–hông–gối–cổ chân–gót thì về `null`/`false`. `depthTargetDeg` lấy từ rule `SQ-DEPTH` `pass.max`, không có thì `100`.
  - `mobile/fit_gym_mobile/lib/features/ai/squat_check.dart`: `SquatLivePage.countdownSeconds` (mặc định 3), widget `_Countdown`, `_LiveHud`, `_RepTable`.
  - `mobile/fit_gym_mobile/test/squat_check_test.dart`: thêm 5 test (telemetry, đếm ngược, bỏ đếm ngược, HUD, bảng chi tiết); helper `_launch` bật `disableAnimations` để 5 test luồng cũ không bị đếm ngược chặn khung hình.
  - Không tạo hay xóa file nào.
- **Thay đổi hành vi chính (UI / API / CSDL)**:
  - UI: sau khi camera mở, `SquatLivePage` phủ nền `0xB3000000` với số `3`→`2`→`1` và dòng `Chuẩn bị vào tư thế…`; khung xương vẫn vẽ nhưng khung hình chưa nạp vào analyzer cho tới khi hết đếm. Bỏ qua khi `countdownSeconds == 0` hoặc `MediaQuery.disableAnimationsOf(context)`. Áp dụng cho cả Push-up vì dùng chung trang.
  - UI: HUD góc trên trái khung camera, chỉ hiện khi analyzer là `SquatAnalyzer`: chấm xanh `Đủ toàn thân` / chấm vàng `Lùi lại để thấy toàn thân`, `Góc gối: 94°`, `Thân: 30°` (`--` khi null), thanh độ sâu từ góc đứng (`standAboveDeg`) tới `depthTargetDeg`, nhãn `Đạt độ sâu` màu xanh hoặc `Mục tiêu 100°`.
  - UI: `SquatResultPage` có thẻ `Chi tiết từng lần` (`Lần | Góc gối | Thân | Nhịp | Kết quả`). Cột `Kết quả` ghi `Đạt` hoặc mã lỗi lấy từ `analysis.allFaults` có chứa số lần đó (gồm cả `SQ-FATIGUE` gắn vào lần cuối). Push-up không hiện bảng vì `rep.values` không có `minKneeDeg`.
  - API, CSDL: không đổi. Chữ ký `add`, `finish`, `SquatAnalysis`, `openSquatCheck` giữ nguyên.
- **Kết quả chạy thật (VERIFY)**:
  - `flutter analyze`: `No issues found! (ran in 67.7s)`.
  - `flutter test --no-pub`: `+173: All tests passed!` (173 test, 0 lỗi). Bước RED đã chạy trước khi sửa code: file test không biên dịch vì thiếu `telemetry` và `countdownSeconds`.
- **Cần Antigravity kiểm tra tiếp**:
  - Dựng bản web hoặc máy thật, mở Squat, chụp màn hình đếm ngược và HUD bằng `playwright-cli` (AGENTS.md yêu cầu); Claude Code chưa chạy app thật.
  - Cập nhật mục 7 và 8 của `context.md` (NO-TOUCH với vòng này) và chạy `graphify update .`.
  - `git status` có `tools/ai_eval/eval_video.py`, `tools/ai_eval/test_cham_diem.py` sửa và `tools/ai_eval/HUONG_DAN_QUAY_NHANH.md` mới; Claude Code không chạm các file này, cần xác nhận đó là việc của Antigravity.
- **Rủi ro / Chưa kiểm**:
  - `fullBodyVisible` dựa trên 5 khớp một bên (vai, hông, gối, cổ chân, gót) đạt `minVisibility`, không kiểm khớp đầu (mũi).
  - Đếm ngược mặc định 3 giây cũng chạy ở Push-up; người dùng bật giảm chuyển động thì không có đếm ngược.
  - Trong lúc làm, nhãn HUD trên đĩa bị đổi thành `'Góc gối:${…}'` (mất dấu cách) từ bên ngoài; Claude Code đã đổi lại `'Góc gối: ${…}'` theo handoff.
  - Độ chính xác góc trên camera thật: [CHƯA CÓ SỐ LIỆU].
