# Vòng 19C: gộp tab Tiến bộ về 4 khối, định dạng số, thẻ check-in

Người dùng đã đồng ý hướng của Claude (20/12/2026). Làm trong mobile/fit_gym_mobile.

## OWN (chỉ sửa)
- lib/features/member/progress_page.dart
- lib/features/member/progress_models.dart (chỉ hàm fmtNumber)
- lib/features/home/home_tab.dart (chỉ thẻ "Check-in mỗi ngày")
- test/progress_page_test.dart, test/home_tab_test.dart, test mới cho fmtNumber nếu cần

## NO-TOUCH
src/, database/, tests/ (.NET), lib/core/network/api_client.dart, mọi file khác trong lib/. Không đổi API, model, SQL.

## Việc
1. Tab Tiến bộ đúng 4 khối, theo thứ tự, mỗi khối 1 FitSectionTitle:
   1. "7 ngày gần nhất so với 7 ngày trước": giữ thẻ hiện có; đưa "Tập đều" và biểu đồ "8 tuần gần nhất" vào phần mở rộng trong khối này (nút "Xem 8 tuần", đóng mặc định). Lời nhắc check-in (nếu có) nằm trong khối này.
   2. "Bám kế hoạch": gộp thẻ tỉ lệ bám (adherence) và thẻ "Theo kế hoạch" thành 1 khối, tên kế hoạch chỉ hiện 1 lần. Giữ quy tắc: chỉ tính tuần đã xong, bỏ tuần bảo lưu, dưới 50% hai tuần liền thì chỉ gợi ý nút "Lập kế hoạch mới".
   3. "Hồi phục nhóm cơ": giữ MuscleRecoveryCard (BodyMapImage, 3 nhãn "Cần nghỉ ngơi (vừa chịu tải)", "Đang hồi phục", "Sẵn sàng tập"); đưa tóm tắt "Check-in nghỉ ngơi" và "Sets theo nhóm cơ" vào khối này (Sets theo nhóm cơ ở phần mở rộng).
   4. "Kỷ lục và lỗi động tác AI": giữ như hiện tại.
   Không bỏ dữ liệu nào, chỉ sắp xếp lại. Trạng thái lỗi/đang tải của từng phần giữ nguyên.
2. fmtNumber: có dấu chấm ngăn hàng nghìn, dấu phẩy thập phân, kiểu Việt Nam: 10880.3 → "10.880,3"; 920 → "920"; 1500 → "1.500"; 0.5 → "0,5"; số âm giữ dấu trừ. Sửa một chỗ trong hàm dùng chung, không sửa từng nơi gọi.
3. Thẻ "Check-in mỗi ngày" ở tab Hôm nay: mô tả tối đa 2 dòng (rút gọn chữ, maxLines 2, ellipsis), nút "Check-in ngay" không làm thẻ cao thêm khoảng trống.

## Skill (gọi theo từng bước)
1. ponytail:ponytail (lite): đọc code, chọn diff nhỏ nhất.
2. superpowers:test-driven-development: mỗi việc viết test trước, chạy thấy FAIL, rồi mới sửa. Test bắt buộc:
   - Tab Tiến bộ có đúng 4 FitSectionTitle cấp khối theo thứ tự trên (dựng màn cao để mọi khối đều được build).
   - fmtNumber với 5 ví dụ ở việc 2.
   - Thẻ check-in: Text mô tả có maxLines 2.
3. superpowers:systematic-debugging: test cũ vỡ thì tìm nguyên nhân gốc rồi mới sửa test hay code.
4. ui-ux-pro-max:design + unslop:unslop: xếp 4 khối gọn, ít chữ, không thêm hiệu ứng.
5. superpowers:verification-before-completion: chạy VERIFY thật, ghi đúng số.
6. playwright-cli: chụp lại BaoCao/MinhChung_Tuan9/lo9/03_home.png và 06_progress.png (API cổng 5202 do Claude bật, tài khoản 0909000369); ghi số lỗi console; tắt http.server của mình khi xong.

## Cấm
sqlcmd, dotnet ef, git commit, git push, sửa file ngoài OWN, hiện mật khẩu mặc định trong app, lệnh chờ người nhập.

## VERIFY (trong mobile/fit_gym_mobile)
- flutter analyze → "No issues found"
- flutter test --no-pub → "All tests passed" (ghi số test)

## Báo cáo
Ghi vào cuối docs/handoff/AGY_SWARM_19.md:

### Vòng 19C REPORT
- Skill đã dùng:
- File đã sửa (mỗi file 1 dòng, +thêm/-xóa):
- RED (tên test + thông báo FAIL thật):
- GREEN (flutter analyze | flutter test N/N):
- Ảnh + số lỗi console:
- unslop nhận xét (tối đa 3 ý):
- Rủi ro / chưa kiểm:

## TRẠNG THÁI
- Đã xong / Đang dở (file, dòng) / Bước kế tiếp
