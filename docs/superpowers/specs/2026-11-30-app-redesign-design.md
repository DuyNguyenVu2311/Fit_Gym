# Thiết kế: làm lại app hội viên Fit_Gym và phân tích động tác Squat

Ngày: 30/11/2026. Trạng thái: chờ duyệt. Thay phần giao diện của `docs/IOS_DESIGN_3.md`; phần AI bổ sung cho `docs/AI_FORM_CHECK.md`.

## 1. Ý định
App hội viên hiện tại (Flutter, `mobile/fit_gym_mobile`) đủ chức năng nhưng trông sơ sài: nền tối, chỉ có chữ và danh sách, không màn nào có điểm nhấn. Chủ dự án muốn làm lại toàn bộ giao diện từ đầu cho tươi sáng, năng động, lấy cảm hứng bố cục từ app Gymwork (ảnh tham khảo #1–#34), và sau đó hoàn thành phân tích động tác Squat bằng AI.

App phục vụ hội viên một phòng gym vừa và nhỏ. Tài khoản do nhân viên cấp tại quầy, hội viên không tự đăng ký.

## 2. Thứ tự và mốc
| Đợt | Thời gian | Nội dung |
|---|---|---|
| 1 | Tuần 8, đầu tuần | Bộ màu, chữ, widget dùng chung; làm lại 11 màn đang có dữ liệu (mục 6) |
| 2 | Tuần 8, cuối tuần | Migration, API mới; bộ câu hỏi; màn Phân tích; ô mức tạ ở màn Buổi tập |
| 3 | Tuần 9 | AI Squat: lõi, màn đồng ý, phân tích, kết quả, người 3D, lưu kết quả; công cụ đánh giá trên video |

Chủ dự án chọn giao diện trước AI. Phiếu tuần 8 có "đánh giá kết quả thử nghiệm AI", nên báo cáo tuần 8 ghi phần AI chuyển sang tuần 9 kèm lý do. Nếu đợt 2 trễ, phần còn lại chuyển sang đầu tuần 9, trước AI.

## 3. Không làm
- Hình, tên, nhận diện của Gymwork.
- Tự đăng ký tài khoản, đăng nhập mạng xã hội.
- Thực đơn, tư thế làm việc, "biết app từ đâu", tỉ lệ mỡ ước lượng bằng mắt, thành tích 1RM (Gymwork #5, #17–#20, #23, #25).
- Mô hình giải phẫu 3D (file nặng, giấy phép CC BY-SA, không chạy trên Windows).
- Chế độ tối cho toàn app (có thể thêm ở tuần 9–10 nếu còn thời gian).
- Ảnh chụp hoặc GIF bài tập, tải ảnh lên web.
- Push-up và Bicep curl.

## 4. Thất bại dù chạy được nếu
- Màn hình đầy gradient, quầng sáng, emoji hoặc chữ hoa toàn bộ.
- Có số liệu AI, FPS hay khảo sát không đo thật.
- Bộ câu hỏi hỏi những thứ app không dùng tới.
- Hội viên phải bấm nhiều bước mới mở được mã vào cửa.
- Clip xem lại chứa hình người thật, hoặc ảnh và video bị lưu hay gửi đi.

## 5. Hướng thiết kế (đã duyệt)
- **Tính cách:** khỏe khoắn, rõ ràng, có nhịp. **Thế giới:** sàn phòng tập, bánh tạ cao su có màu, bột phấn, thép.
- **Chỉ nền sáng.** Riêng màn camera AI và màn xem lại người 3D dùng nền tối vì là nội dung hình ảnh.
- **Màu:** nền phấn #F7F5F0, thẻ #FFFFFF, bề mặt nâng #EFECE5, chữ #1A1A17 / #55524B / #78746B, viền là chữ chính ở 8%. Một màu nhấn đỏ cam #D63B12 (chữ trắng trên nút đạt 4,8:1). Bốn màu bánh tạ chỉ dùng trong dữ liệu: đỏ #D63B12, xanh dương #2563EB, vàng #F2B200, xanh lá #16A34A; ô chưa có dữ liệu #E4E0D7.
- **Chữ:** Be Vietnam Pro cho giao diện (400, 500, 600). Barlow Condensed chỉ cho con số lớn. Số dùng chữ số đều.
- **Dấu hiệu riêng:** hàng bánh tạ nhỏ thể hiện số hiệp và số buổi (đặc là xong, nhạt là chưa, đỏ là lần có lỗi).
- **Hình cơ thể:** một bộ hình cơ thể trước và sau tự vẽ (SVG trong mã nguồn, không dùng hình bên ngoài), chia theo danh sách nhóm cơ cố định ở mục 7.5. Dùng ở thẻ Buổi hôm nay, ảnh đại diện mỗi bài tập và màn Phân tích.
- **Icon:** lucide, 18 px, nét 1.5. **Chuyển động:** một đường cong `cubic-bezier(.22,1,.36,1)`; nhấn 120–180 ms, vào màn 300–500 ms; nhấn nút thu 0.98.
- Màn mẫu đã duyệt: `docs/design/redesign-mockups.html` (6 màn, Trang chủ là bản mới; thẻ gói tập có nút mã vào cửa sẽ thêm khi dựng thật).

## 6. Đợt 1: 11 màn đang có
| Màn | Thay đổi chính |
|---|---|
| Đăng nhập | Nền phấn, tên và logo đơn vị, nút đỏ cam |
| Trang chủ | Thẻ gói tập (tên gói, số ngày còn, nút "Mã vào cửa" mở QR lớn có đếm ngược 60 giây); dải 7 ngày; thẻ "Buổi hôm nay" có sơ đồ cơ, số bài, số hiệp, thời lượng, bài đầu tiên, nút bắt đầu; tiến độ tuần bằng bánh tạ; mục "Sắp tới". Thẻ mời bổ sung hồ sơ cần API của đợt 2 nên thêm ở đợt 2 |
| Lịch tập | Dải tuần, danh sách bài của ngày chọn kèm hình cơ nhỏ, nút đề xuất kế hoạch |
| Buổi tập | Bài hiện tại, đồng hồ nghỉ cỡ lớn, hàng bánh tạ cho hiệp (đợt 2 thêm ô kg và số lần) |
| Bài tập, Chi tiết bài tập | Lọc theo nhóm cơ, mỗi bài có hình cơ nhỏ; chi tiết có hình cơ lớn, mô tả, link video |
| Gói tập và gia hạn, QR thanh toán, Lịch sử | Giữ luồng hiện có, làm lại giao diện |
| Thông báo, Đổi mật khẩu | Làm lại giao diện |
| Tài khoản | Thông tin hội viên, gói tập, mục "Hồ sơ tập luyện" (đợt 2), lịch sử, thông báo, đổi mật khẩu, đăng xuất |

Tab dưới: Trang chủ, Lịch tập, Phân tích, Bài tập, Tài khoản. Màn Tiến độ cũ gộp vào Phân tích (đợt 2); trong đợt 1 tab Phân tích hiện nội dung Tiến độ hiện có theo giao diện mới.

## 7. Đợt 2: dữ liệu và màn mới

### 7.1 Migration `AddOnboardingBodyMetricsAndSetLogs`
- Bảng `CHI_SO_CO_THE`: `MaChiSo` PK, `MaHoiVien` FK, `NgayDo`, `ChieuCaoCm` (CHECK 50–250), `CanNangKg` (CHECK 20–300). UNIQUE (`MaHoiVien`, `NgayDo`).
- Bảng `CHI_TIET_BUOI_TAP` (đã chốt 29/11, `context.md` mục 8.2.5): `MaChiTietBuoiTap` PK, `MaBuoiTap` FK, `MaBaiTap` FK, `HiepSo` (> 0), `SoLan` (≥ 0), `KhoiLuongKg` (decimal ≥ 0, null với bài không dùng tạ). UNIQUE (`MaBuoiTap`, `MaBaiTap`, `HiepSo`).
- `HO_SO_TAP_LUYEN` thêm `NoiTap`, `DungCu` (danh sách mã), `NhomCoUuTien` (danh sách mã), `CanNangMucTieuKg` (nullable).
- `BAI_TAP` thêm `DungCu` (mã, nullable = không cần dụng cụ). `NhomCoChinh` từ nay chỉ nhận giá trị trong danh sách mục 7.5.
- `HOI_VIEN.GioiTinh`, `HOI_VIEN.NgaySinh` đã có, bộ câu hỏi ghi vào đó.

### 7.2 API mới (nhóm hội viên, mã hội viên lấy từ token, người khác 404)
- `GET/PUT /api/member/onboarding`: đọc và lưu câu trả lời; `GET` cho biết hồ sơ đã đủ chưa.
- `GET/POST /api/member/body-metrics`: lịch sử chiều cao, cân nặng; TDEE ước tính (Mifflin-St Jeor nhân hệ số theo số ngày tập, ghi nguồn, ghi rõ là ước tính tham khảo).
- `GET/PUT /api/member/training-sessions/{id}/sets`: đọc và ghi kg, số lần từng hiệp; chỉ chủ buổi tập ghi được.
- `GET /api/member/muscle-activity?days=7`: theo nhóm cơ, lần tập gần nhất và số hiệp đã ghi. Hồi phục: dưới 48 giờ vừa tập, 48–96 giờ đang hồi phục, trên 96 giờ sẵn sàng.

### 7.3 Bộ câu hỏi
- 11 bước, mỗi câu một màn: giới tính → năm sinh → chiều cao → cân nặng → kinh nghiệm → nơi tập → dụng cụ → mục tiêu (Giảm mỡ, Tăng cơ, Tăng sức bền, Duy trì thể lực) → nhóm cơ muốn cải thiện → số ngày/tuần và thời lượng → cân nặng mục tiêu → "Kế hoạch của bạn đã sẵn sàng" (xem trước, áp dụng).
- Có thanh tiến độ, nút quay lại, "Bỏ qua" cho câu không bắt buộc.
- **Hội viên chưa có hồ sơ:** bắt buộc làm sau khi đăng nhập. **Hội viên đã có hồ sơ cũ:** vào thẳng Trang chủ, kế hoạch giữ nguyên, có thẻ mời bổ sung (câu cũ điền sẵn), đóng được.
- **Sửa sau này:** Tài khoản → "Hồ sơ tập luyện" liệt kê từng dòng; bấm một dòng mở đúng màn câu hỏi đó. Đổi thông tin ảnh hưởng kế hoạch thì hỏi "Đề xuất kế hoạch mới?".

### 7.4 Luật đề xuất kế hoạch
- Lọc bài theo dụng cụ hội viên có; ưu tiên nhóm cơ đã chọn khi xếp ngày.
- Số lần và nghỉ theo đúng 4 mục tiêu của app (sửa lỗi "sức mạnh" ghi trong báo cáo tuần 7).
- Cùng đầu vào cho cùng kế hoạch.

### 7.5 Danh sách nhóm cơ cố định
Ngực, Lưng, Vai, Tay trước, Tay sau, Bụng, Mông, Đùi trước, Đùi sau, Bắp chân. Mỗi nhóm ứng với một hoặc nhiều vùng trên hình cơ thể. Form danh mục bài tập trên web (`/Training/Exercises`) đổi ô nhóm cơ thành danh sách chọn và thêm ô dụng cụ. Bài mẫu hiện có được chuyển sang tên nhóm mới.

### 7.6 Màn Phân tích
Ba phần: Hồi phục (hình cơ thể trước và sau tô màu theo mục 7.2), Số hiệp theo nhóm cơ trong tuần, Cân nặng theo thời gian (từ `CHI_SO_CO_THE`). Gộp số buổi hoàn thành của màn Tiến độ cũ.

### 7.7 Màn Buổi tập
Mỗi hiệp có ô kg và số lần, điền sẵn số của lần tập trước cùng bài (nếu có), bấm "Xong hiệp" thì lưu và chạy đồng hồ nghỉ. Bài không dùng tạ chỉ có ô số lần.

## 8. Đợt 3: AI Squat (tuần 9)
Theo `docs/AI_FORM_CHECK.md` mục 3–8 và 12, cụ thể thêm:
- Lõi Dart thuần tách khỏi camera: tính góc, lọc nhiễu, máy trạng thái đếm lần, 5 luật đọc từ `assets/ai/squat_rules.json`.
- Màn xem lại: hình người 3D dựng từ `poseWorldLandmarks` (x, y, z) của MediaPipe, tự chiếu phối cảnh bằng `CustomPainter`, kéo ngang để xoay; cơ đùi trước và mông tô màu; thanh thời gian đánh dấu lần lỗi; tốc độ 0,5× và 1×; chuyển "Cơ bắp / Khung xương".
- Điểm vào: nút "Kiểm tra tư thế" ở Chi tiết bài tập (bài có `HoTroAI`) và ở bài Squat trong màn Buổi tập. Kết quả lưu vào buổi tập đang mở; mở từ Chi tiết bài tập thì lưu vào buổi hôm nay nếu có, không có thì chỉ xem.
- `POST /api/member/training-sessions/{id}/analyses` theo `AI_FORM_CHECK.md` mục 7.
- Công cụ chạy bộ luật trên file video để chủ dự án tự đánh giá; chưa đo ghi `[CHƯA CÓ SỐ LIỆU]`.

## 9. Ràng buộc
- Chạy và kiểm tra trên Windows desktop. Mã vẫn nhắm Android.
- Giữ kiến trúc và quy ước hiện có: Web và Api dùng chung Application và Infrastructure; DTO `MemberXxxDto`; lỗi 400 `{ message }` tiếng Việt; test backend là console app (`Ensure`); test Flutter là widget test với `MockClient`.
- Bảng mới cần cập nhật ERD, 3NF, ràng buộc toàn vẹn trong báo cáo.

## 10. Để người làm tự quyết
- Tổ chức thư mục và widget dùng chung trong Flutter.
- Hệ số vận động cho TDEE (ghi nguồn).
- Mã dụng cụ, ánh xạ nhóm cơ của 10 bài mẫu, hình khối của hình cơ thể.

## 11. Kiểm tra
- `dotnet build`; test console thêm kịch bản cho API mới, luật mới, quyền truy cập (401, 404), ràng buộc bảng mới.
- `flutter analyze`; widget test cho Trang chủ (có mã vào cửa), bộ câu hỏi, Buổi tập (ghi hiệp), Phân tích; sửa các test cũ theo giao diện mới.
- Chạy app trên Windows với máy chủ thật, chụp màn hình.
- Cập nhật `context.md` mục 7–8, `PROJECT_KNOWLEDGE_BASE.md`; liệt kê phần báo cáo phải sửa.
