# Nhật ký quyết định nâng cấp AI Squat và công cụ đánh giá

Tài liệu này tổng hợp các quyết định kỹ thuật đã áp dụng cho phần **AI Squat** trên nhánh `week9-qa` (commit `9884bd0`, `2a38b76`) cùng lý do lựa chọn và trạng thái kiểm chứng thực tế.

## 1. Các quyết định kỹ thuật đã chốt

| Hạng mục | Quyết định đã chọn | Lý do |
|---|---|---|
| Telemetry trực tiếp (`squat_analyzer.dart`) | Bổ sung `LiveFormTelemetry` (`kneeDeg`, `torsoDeg`, `fullBodyVisible`, `depthTargetDeg`, `depthReached`) qua getter `telemetry` trên `SquatAnalyzer` | Giữ nguyên chữ ký `add()`, `finish()`, `SquatAnalysis` để không làm gãy `PushupAnalyzer` và toàn bộ 168 test hiện có. Khi khung hình thiếu khớp, giá trị tự đặt về `null`/`false`. |
| Bộ đếm chuẩn bị `3-2-1` (`squat_check.dart`) | Mặc định `countdownSeconds = 3`, tự về `0` khi `MediaQuery.disableAnimationsOf(context)` bật | Người dùng có 3 giây lùi vào khung hình trước khi AI bắt đầu đếm lần, đồng thời widget test `pumpAndSettle()` và người dùng giảm chuyển động không bị chờ hoặc treo. |
| HUD trực tiếp trên camera (`squat_check.dart`) | Chỉ hiển thị HUD góc gối, góc thân và thanh độ sâu hướng ngưỡng `100°` khi `widget.analyzer is SquatAnalyzer` | Tránh hiện nhầm nhãn `Góc gối` khi người dùng mở kiểm tra tư thế cho bài `Push-up` dùng chung `SquatLivePage`. |
| Bảng `Chi tiết từng lần` (`squat_check.dart`) | Thêm thẻ `Chi tiết từng lần` (`Lần | Góc gối | Thân | Nhịp | Kết quả`) trên `SquatResultPage` khi `analysis.reps` có `minKneeDeg` | Giúp người tập thấy ngay độ sâu, độ đổ thân và nhịp từng lần thay vì chỉ xem tổng số lần lỗi; bài `Push-up` không bị hiện sai cột. |
| Đồng bộ ngưỡng `tools/ai_eval/eval_video.py` | Đọc trực tiếp `standAboveDeg`, `downBelowDeg` và mảng `rules[].pass` từ `squat_rules.json` / `pushup_rules.json`, bổ sung `--summary` | Khắc phục lỗi lệch tên khóa JSON cũ (`standKneeDeg`, `heelMaxRise`, ...) khiến công cụ chấm video offline dùng sai ngưỡng (`0.035` thay vì `0.015` cho `SQ-HEEL`, `12°` thay vì `15°` cho `SQ-FATIGUE`). |
| Quy trình lấy số liệu thật (`HUONG_DAN_QUAY_NHANH.md`) | Quay video điện thoại 1 lần đặt vào `tools/ai_eval/videos_squat/` để chấm tự động Vòng 1 → hiệu chỉnh → Vòng 2, kết hợp 1 hiệp webcam thật trên Windows đo `FPS` | Tiết kiệm thời gian tập lại 34 hiệp trực tiếp trước webcam mà vẫn có đầy đủ `MAE`, `Precision`, `Recall`, `F1` và `FPS` thực tế. |

## 2. Kết quả kiểm chứng đã chạy thật
- `tools/ai_eval` unittest: `18/18 OK` (`0.015s`).
- `flutter analyze`: `No issues found!`.
- `flutter test --no-pub`: `173/173 PASS` (`15s`).
- `flutter build web` (`35.1s`) và `flutter build windows --debug` (`23.7s`): thành công.
- `playwright-cli` (cổng `8090`, API `5202`, tài khoản `Duy`): kiểm tra luồng mở màn hình AI Squat tại `BaoCao/MinhChung_Tuan9/kiem_tra_infographic/pw_28_squat_ai_entry.png`, `0` lỗi console, `0` asset lỗi.
- Số liệu đánh giá trên video/webcam thật (`MAE`, `Precision`, `Recall`, `F1`, `FPS`): `[CHƯA CÓ SỐ LIỆU]` (chờ người dùng quay video bỏ vào `tools/ai_eval/videos_squat/` và thử 1 hiệp trên `fit_gym_mobile.exe`).
