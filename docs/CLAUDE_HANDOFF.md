# CLAUDE_HANDOFF — Vòng 8: thiết kế lại màn Tiến bộ và tab Tôi

Người giao: Claude Code. Người làm: Antigravity (thiết kế + code giao diện). Ngày: 18/12/2026.
Người dùng xem ảnh chạy thật và nhận xét: màn Tiến bộ và tab Tôi "chưa ổn". Vòng này Antigravity tự đánh giá và thiết kế lại; Claude chỉ đặt yêu cầu, ràng buộc và kiểm tra.
**Skill dùng:** `work-with-claude`, `ponytail` (lite), `ui-ux-pro-max`, `unslop`, `taste-skill`, `ecc:dart-flutter-patterns`, `ecc:flutter-dart-code-review`, `quy-tac-viet-nghiem-ngat`, `superpowers:verification-before-completion`.

## Đọc trước
- `docs/QUYET_DINH_THIET_KE_LAI.md` mục "Giao diện", "Tiến độ" (bắt buộc theo).
- Ảnh hiện trạng: `BaoCao/MinhChung_Tuan9/phase3_tien_do/w_prog1.png` … `w_prog5.png`, `w_toi.png`.
- `lib/core/ui/fit_tokens.dart`, `fit_widgets.dart`, `fit_effects.dart` (bộ màu v4 đã duyệt).

## Yêu cầu
Màn Tiến bộ (`progress_page.dart`):
1. Đầu màn là phần tóm tắt nhìn một lần hiểu ngay: tuần này so với tuần trước (buổi, khối lượng, Sets), kèm 1 dòng "bước tiếp theo" quan trọng nhất. Chi tiết đẩy xuống dưới.
2. Mỗi thẻ: tiêu đề, con số chính lớn, so với tuần trước, 1 dòng bước tiếp theo. Bớt chữ giải thích dài (chuyển vào nút "i" hoặc dòng nhỏ 1 dòng).
3. Sets theo nhóm cơ: dạng thanh ngang so sánh tuần này/tuần trước thay cho danh sách chữ; giữ chú thích Pelland 2025 ở 1 dòng nhỏ.
4. Kỷ lục cá nhân: gọn hơn (1 dòng mỗi bài, chạm mở chi tiết 3 loại PR); bài tay không chỉ hiện Reps.
5. Buổi lỡ không hiện như thất bại. Thẻ check-in giữ nhãn "Hội viên tự khai".
6. KHÔNG sửa class `MuscleRecoveryCard` (Claude đang vẽ lại sơ đồ cơ, sẽ thay sau); giữ nguyên chỗ gọi nó.

Tab Tôi (`member_home_page.dart`, phần tab Tôi):
1. Theo quyết định: bố cục gọn, ít chữ; thẻ đầu xem ngay gói tập, số ngày còn lại, nút gia hạn, bảo lưu, thanh toán, lịch sử check-in.
2. Sửa mục tiêu và chỉ số cơ thể tại chỗ (dùng màn/sheet đang có, không thêm API).
3. Gom cài đặt về một mục "Cài đặt": camera và khuôn mặt, nhắc check-in nghỉ ngơi (giờ + công tắc, logic giữ nguyên), thông báo, đổi mật khẩu; chừa sẵn dòng "Dinh dưỡng" (mở màn trống "Sắp có" là được, Claude nối sau).
4. Bỏ thông tin lặp với các tab khác.

## Ràng buộc
- Chức năng và lời gọi API giữ nguyên; không thêm thư viện; chỉ dùng màu/chữ/khoảng cách từ `fit_tokens.dart`; không dùng đỏ/cam cho nút (đỏ/cam dành cho ảnh cơ).
- Giữ nguyên mọi `Key(...)` đang có (test dùng). Chuỗi mà test tìm có thể đổi, nhưng ghi danh sách chuỗi đã đổi vào REPORT để Codex sửa test.
- Khung 360 px với chữ 1,5× không tràn; hiệu ứng tắt khi `disableAnimations`; vùng bấm tối thiểu 48 px; có `Semantics` cho biểu đồ.
- Tiếng Việt có dấu, không dấu chấm than, không emoji; thuật ngữ gym tiếng Anh (Sets, Reps, PR).

## OWN
- `mobile/fit_gym_mobile/lib/features/member/progress_page.dart` (trừ class `MuscleRecoveryCard`)
- `mobile/fit_gym_mobile/lib/features/home/member_home_page.dart`
- `docs/design/v4/TIEN_BO_TOI.md` (mới, Claude đã tạo sẵn: ghi lý do thiết kế ngắn gọn)

## NO-TOUCH
Mọi file khác, đặc biệt `api_client.dart`, `*_models.dart`, `lib/core/**`, `test/**`, `src/**`, `database/**`, `docs/CODEX_HANDOFF.md`.

## VERIFY
Không chạy shell. Claude chạy `flutter analyze`, `flutter test`, chụp bản web và gửi người dùng duyệt.

## REPORT
Ghi `## CLAUDE_HANDOFF_REPORT` ở cuối file: thay đổi chính mỗi màn, chuỗi test có thể hỏng, phần chưa làm.

## CLAUDE_HANDOFF_REPORT

### Thay đổi chính

1. **Màn Tiến bộ (`mobile/fit_gym_mobile/lib/features/member/progress_page.dart`)**
   - Đưa thẻ tóm tắt tuần này so với tuần trước (`ValueKey('this-week')`) lên đầu màn ngay dưới tiêu đề `Tiến bộ`, hiển thị 3 chỉ số chính (Buổi tập, Khối lượng hoặc Số lần không tạ, Tổng Sets) kèm 1 khung bước tiếp theo ưu tiên cao nhất; tự chuyển 1 cột khi màn hẹp hoặc chữ phóng to trên 1,2×.
   - Chuẩn hóa từng thẻ chi tiết theo cấu trúc: tiêu đề + nút `"i"` (48×48 px mở sheet giải thích ngắn), con số chính lớn, mức so sánh tuần trước, 1 dòng bước tiếp theo.
   - Chuyển thẻ `Sets theo nhóm cơ` (`ValueKey('muscle-sets-card')`) sang biểu đồ thanh ngang so sánh tuần này (`FitColors.accent`) và tuần trước (`FitColors.line`), có `Semantics` cho từng dòng, giữ 1 dòng chú thích `preprint Pelland 2025`.
   - Rút gọn `Kỷ lục cá nhân` còn 1 dòng mỗi bài (tối thiểu 48 px); bài tay không chỉ hiện `Reps`; chạm vào dòng mở bottom sheet chi tiết 3 loại PR (`Nặng nhất`, `1RM ước tính`, `Hiệp nhiều kg nhất`) hoặc `Nhiều Reps nhất` kèm nút mở chi tiết bài tập.
   - Bỏ màu đỏ (`FitColors.plateRed`) trên thẻ `Tập đều` và biểu đồ 8 tuần, đổi sang `FitColors.accent` (xanh teal) cho tuần hiện tại và nền trung tính `FitColors.raised` cho tuần chưa tập; không hiển thị chuỗi `0` như thất bại. Giữ nguyên nhãn `Hội viên tự khai` ở thẻ check-in.
   - Giữ nguyên toàn bộ lớp `MuscleRecoveryCard`, chỗ gọi `MuscleRecoveryCard(_muscles!)`, mọi `Key(...)` hiện có và toàn bộ lời gọi API.

2. **Tab Tôi (`mobile/fit_gym_mobile/lib/features/home/member_home_page.dart`)**
   - Gọn hàng định danh hội viên ở đầu màn và đưa thẻ gói tập lên làm thẻ đầu: hiện gói hiện tại, trạng thái hiệu lực, số ngày còn lại (cảnh báo `FitColors.warn` khi còn ≤ 7 ngày), hạn sử dụng và 4 nút thao tác nhanh (`Gia hạn`, `Bảo lưu`, `Thanh toán`, `Check-in`) tự chuyển lưới 2×2 ở chữ 1,5×. Nút `Bảo lưu` mở sheet giải thích quy trình tại quầy kèm lối mở hợp đồng và gọi quầy, không thêm API.
   - Thêm mục `Mục tiêu & chỉ số cơ thể` cho phép sửa trực tiếp mục tiêu/lịch tập và chiều cao/cân nặng/mục tiêu cân nặng bằng `OnboardingPage` đang có, kèm lối mở `TrainingProfilePage`.
   - Gom toàn bộ cài đặt vào 1 mục `Cài đặt`: `Camera và khuôn mặt`, `Nhắc check-in nghỉ ngơi` (giữ nguyên `Key('reminder-time')`, `Key('reminder-switch')` và logic giờ + công tắc), `Dinh dưỡng` (mở màn trống `_NutritionPlaceholderPage` báo `Tính năng dinh dưỡng sắp có`), `Thông báo`, `Đổi mật khẩu`.
   - Gỡ mục `Tập luyện` riêng và dòng `Lịch sử kiểm tra tư thế` để tránh lặp với tab Tiến bộ.

3. **Tài liệu thiết kế (`docs/design/v4/TIEN_BO_TOI.md`)**
   - Ghi ngắn gọn lý do thiết kế bố cục, màu, chuyển động và tiếp cận cho hai màn.

### Chuỗi và kỳ vọng test có thể hỏng (để Codex cập nhật)

- `test/progress_page_test.dart`:
  - `progress shows consistency, week change, records and recovery` và `bodyweight PR shows only the most reps`: các nhãn chi tiết PR (`Nặng nhất`, `1RM ước tính`, `Hiệp nhiều kg nhất`, `400 kg`, `Nhiều Reps nhất`) nay nằm trong bottom sheet sau khi chạm vào dòng bài tập (`Squat` hoặc `Push-up`); ngoài danh sách chính hiện gọn `50 kg`, `1RM 58,3 kg`, `12 Reps`, `Mới`.
  - `the current week is red and a bar tap tells its numbers`: màu cột tuần hiện tại đổi từ `FitColors.plateRed` sang `FitColors.accent` (cần cập nhật kỳ vọng màu trong test).
  - Các chuỗi đã đổi chữ: `Check-in hôm nay` → `Check-in nghỉ ngơi`; `Chưa check-in nghỉ ngơi hôm nay` → `Chưa check-in hôm nay`; `buổi hoàn thành tuần này` → `buổi tuần này`; `Nhóm cơ phụ tính 0,5 hiệp (theo preprint Pelland 2025)` → `Nhóm cơ phụ tính 0,5 Sets (preprint Pelland 2025)`; `Ghi hiệp trong buổi tập để thấy kỷ lục ở đây` → `Ghi hiệp trong buổi tập để xem kỷ lục ở đây`.
- `test/account_screens_test.dart`:
  - `account tab shows the package, warns near expiry, the gym and AI history`: dòng `Lịch sử kiểm tra tư thế` đã được gỡ khỏi tab Tôi (các kiểm tra `HV-00012 · Gói 3 tháng`, `Gói 3 tháng · còn 6 ngày` màu `FitColors.warn`, `Fit_Gym Q9`, `Gọi quầy`, `Đăng xuất` vẫn giữ nguyên).
  - Các nhãn mục/dòng đã đổi: `Hội viên` / `Tài khoản` / `Tập luyện` → `Mục tiêu & chỉ số cơ thể` và `Cài đặt`; `Khuôn mặt vào cửa` → `Camera và khuôn mặt`; `Lịch sử vào phòng & thanh toán` → hai nút nhanh `Thanh toán` và `Check-in` trong thẻ gói tập; thêm dòng `Dinh dưỡng` (`Sắp có`).

### Phần chưa làm

- Không chạy `flutter analyze`, `flutter test`, `flutter build web` và `playwright-cli` theo ràng buộc không chạy shell của vòng 8 (chờ Claude kiểm tra và gửi ảnh duyệt).
- Chưa nối nghiệp vụ thực cho mục `Dinh dưỡng` (đang là màn trống `Tính năng dinh dưỡng sắp có`, chờ Claude nối ở vòng sau).

## Vòng 8c — Claude kiểm vòng 8, cần sửa (18/12/2026)
Claude đối chiếu màn có thể mở từ tab Tôi trước/sau: `AiHistoryPage` (Lịch sử kiểm tra tư thế) không còn lối vào nào trong app, tức là bớt chức năng, vi phạm ràng buộc. Sửa trong `member_home_page.dart`:
1. Thêm lại dòng "Lịch sử AI đánh giá tư thế" mở `AiHistoryPage(apiClient: widget.apiClient)` (đặt trong nhóm Mục tiêu và chỉ số cơ thể, hoặc nhóm riêng "Tập luyện" 1 dòng). Giữ chuỗi phụ "Kết quả AI Squat đã lưu".
2. Sheet "Bảo lưu": chỉ ghi điều app biết chắc: "Bảo lưu làm tại quầy, nhân viên kiểm tra gói của bạn" và 2 nút đang có (xem hợp đồng, gọi quầy). Không ghi số ngày, điều kiện, phí nếu code không có.
OWN vòng 8c: chỉ `mobile/fit_gym_mobile/lib/features/home/member_home_page.dart`. Không tạo file mới, không chạy shell. Ghi kết quả vào cuối file này dưới tiêu đề `## REPORT 8c`.

## REPORT 8c

### Thay đổi đã làm (`mobile/fit_gym_mobile/lib/features/home/member_home_page.dart`)
1. Import `../ai/ai_history_page.dart`, thêm callback `onOpenAiHistory` cho `_AccountTab` nối sang `_open(AiHistoryPage(apiClient: widget.apiClient))`, và thêm dòng `Lịch sử AI đánh giá tư thế` (phụ đề `Kết quả AI Squat đã lưu`, icon `LucideIcons300.scanLine`) vào nhóm `Mục tiêu & chỉ số cơ thể`.
2. Sửa nội dung `_showFreezeSheet` thành đúng câu `Bảo lưu làm tại quầy, nhân viên kiểm tra gói của bạn`, bỏ câu ghép ngày hết hạn/quy trình duyệt và giữ nguyên 2 nút `Xem gói tập & hợp đồng` và `Gọi quầy ($phone)`.

### Ảnh hưởng test (để Claude/Codex cập nhật)
- `test/account_screens_test.dart`: test `account tab shows the package, warns near expiry, the gym and AI history` đang tìm chuỗi `Lịch sử kiểm tra tư thế`, cần đổi sang `Lịch sử AI đánh giá tư thế` để khớp nhãn vòng 8c.

### Phần chưa kiểm
- Không chạy `flutter analyze`, `flutter test` hay kiểm tra trình duyệt theo ràng buộc không chạy shell của vòng 8c.
