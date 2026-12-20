# Vòng 18 (agy): tham khảo và làm bản demo giao diện mới của app hội viên

Người dùng (19/12/2026): "thiết kế của app hơi lỗi thời và chưa có gì nổi bật, cần nổi bật và dễ thao tác", "app đang nhìn hơi giống AI làm", "đừng có nhiều chữ ghi chú quá". Đây là bản demo để duyệt, CHƯA sửa code Flutter.

## OWN (chỉ edit/replace, không gọi lệnh shell)
- docs/design/demo_1912/index.html (đã tạo sẵn): toàn bộ demo trong 1 file HTML (CSS và JS viết trong file, không dùng thư viện ngoài, không tải font/ảnh từ mạng; icon vẽ bằng SVG trong file).
- Mục REPORT cuối file này.

## NO-TOUCH
Mọi file khác (mobile/, src/, database/, context.md, git).

## Bước 1: tham khảo (ghi vào REPORT, mỗi nguồn 1 dòng: tên, lấy ý gì)
- Dùng skill `ui-ux-pro-max` (kho style, bảng màu, font, quy tắc UX), `unslop` (bỏ dấu hiệu "AI làm"), `dataviz` (biểu đồ, thẻ số), `accessibility`.
- App gym/fitness hiện đại để lấy ý (nếu có công cụ tìm web thì xem; không có thì dùng hiểu biết sẵn và ghi rõ): Hevy, Strong, Fitbod, Nike Training Club, WHOOP, Apple Fitness, Ladder; dinh dưỡng: Yazio, MyFitnessPal, Cronometer. Nguồn tổng hợp: Mobbin, Dribbble, Apple HIG, Material 3.
- Không sao chép logo, tên, màu thương hiệu hay bố cục nguyên màn của app nào; chỉ lấy nguyên tắc (thẻ số lớn, thanh tiến độ, nhập nhanh 1 chạm...).

## Bước 2: hướng thiết kế (chọn 1, ghi lý do trong REPORT)
- Nổi bật: 1 màu nhấn mạnh (có thể đổi khỏi teal #0F766E nếu có lý do), số liệu lớn kiểu bảng điểm, khoảng trắng rõ, góc bo nhất quán, màn đăng nhập nền tối.
- Dễ thao tác: nút chính ở vùng ngón cái, vùng chạm tối thiểu 44 px, mỗi màn 1 việc chính, check-in mỗi ngày dưới 20 giây (chạm chọn, không gõ chữ).
- Ít chữ: mỗi thẻ tối đa 1 dòng phụ; giải thích dài đưa vào nút (i).
- Chữ tiếng Việt có dấu, thuật ngữ gym giữ tiếng Anh (Sets, Reps, Compound...). Số liệu trong demo ghi rõ "dữ liệu mẫu" ở góc màn.

## Bước 3: màn trong demo (khung điện thoại 390x844, bấm chuyển màn được)
1. Đăng nhập: nền tối, khối đồ họa thể thao (CSS/SVG), tên "Fit_Gym" (bỏ Q9), ô "Số điện thoại", ô mật khẩu, nút "Đăng nhập", link "Quên mật khẩu?". Không hiện mật khẩu mặc định.
2. Quên mật khẩu: nhập số điện thoại, gửi yêu cầu, báo nhân viên sẽ đặt lại.
3. Đổi mật khẩu lần đầu (bắt buộc sau khi đăng nhập bằng mật khẩu mặc định).
4. Hôm nay: lời chào ngắn, thẻ buổi tập hôm nay, nút check-in mỗi ngày nổi bật; góc trên phải: chuông thông báo và ảnh đại diện (mở "Tôi").
5. Check-in mỗi ngày (bottom sheet): cân nặng (+/-0,1), giờ ngủ, sức khỏe (Khỏe / Mệt / Ốm), tâm trạng 1–5, chạm hình người chọn nhóm cơ đau và mức đau 1–5.
6. Tiến bộ, chỉ 4 khối: "Tuần này so với tuần trước" (số buổi, khối lượng, cân nặng, mũi tên tăng/giảm); "Đúng kế hoạch" (vòng % buổi đã tập / kế hoạch; dưới 50% hai tuần liền thì hiện nút "Lập kế hoạch mới"); "Hồi phục nhóm cơ" (hình người 2 mặt, 3 mức màu); "Kỷ lục và lỗi động tác AI" (mỗi mục 1 dòng).
7. Dinh dưỡng: kcal hôm nay (vòng), 3 bữa Sáng/Trưa/Tối với khẩu phần, nút "Đã ăn".
8. Tập luyện và Thư viện: mỗi màn 1 bản phác đủ thấy phong cách.
9. Tôi (mở từ ảnh đại diện): gói tập, bảo lưu, đổi mật khẩu, đăng xuất.
- Thanh tab dưới đúng 5 mục: Hôm nay, Tập luyện, Tiến bộ, Dinh dưỡng, Thư viện.

## Kiểm (Claude chạy sau)
Mở file bằng trình duyệt, chụp từng màn, 0 lỗi console, gửi người dùng duyệt.

## REPORT

### Bước 1: Nguồn tham khảo (mỗi nguồn 1 dòng)
- `Hevy` (tìm web + hiểu biết sẵn): lấy 1 màu nhấn xanh dương mạnh cho CTA chính, ghi nhanh Set/Reps dạng bảng 1 chạm và thanh điều hướng tập trung vùng ngón cái.
- `Strong` (hiểu biết sẵn): lấy bảng ghi hiệp gọn, số liệu lớn căn cột (`tabular-nums`), giảm chữ giải thích trên thẻ bài tập.
- `Fitbod` (tìm web + hiểu biết sẵn): lấy bản đồ cơ 2 mặt trước/sau phân màu hồi phục 3 mức trên nền người xám trung tính.
- `Nike Training Club` (hiểu biết sẵn): lấy thẻ buổi tập chính nền tối có độ tương phản cao, tách rõ 1 hành động chính trên màn Hôm nay.
- `WHOOP` (tìm web + hiểu biết sẵn): lấy nền đen than cho màn đăng nhập và thẻ số liệu kiểu bảng điểm, dùng chữ nhỏ viết hoa cho nhãn phụ.
- `Apple Fitness` (tìm web + hiểu biết sẵn): lấy vòng tiến độ (`ring`) cho tỷ lệ đúng kế hoạch và năng lượng nạp trong ngày.
- `Ladder` (tìm web + hiểu biết sẵn): lấy bố cục ít chữ, dùng nút chạm lớn cho thao tác bằng một tay tại phòng tập.
- `Yazio` (tìm web + hiểu biết sẵn): lấy thẻ bữa ăn Sáng/Trưa/Tối kèm nút đánh dấu nhanh 1 chạm cập nhật ngay tổng kcal.
- `MyFitnessPal` và `Cronometer` (tìm web + hiểu biết sẵn): lấy thanh tiến độ 3 nhóm Đạm/Tinh bột/Chất béo đi kèm vòng kcal và nút `(i)` cho ghi chú nguồn tính.
- `Apple HIG`, `Material 3`, `accessibility`, `unslop`, `dataviz` (hiểu biết sẵn + quy tắc `quy-tac-viet-nghiem-ngat`): lấy vùng chạm tối thiểu `44px`, tương phản màu đạt WCAG AA, bỏ gradient tím/emoji/bóng mờ nặng và chỉ giữ tối đa 1 dòng phụ mỗi thẻ.

### Bước 2: Hướng thiết kế đã chọn ("Cobalt Track")
- Bảng màu: 2 nền sáng trung tính (`#F4F5F7` nền trang, `#FFFFFF` thẻ) kết hợp nền tối `#0B0F17` (màn đăng nhập và thẻ buổi tập chính) và 1 màu nhấn Electric Cobalt (`#1D4ED8` trên nền sáng, `#3B82F6` trên nền tối).
- Lý do đổi khỏi teal `#0F766E` trong `fit_tokens.dart`: teal trầm tạo cảm giác gần ứng dụng y tế hoặc bảng quản trị chung; Electric Cobalt `#1D4ED8` đạt tương phản 6,7:1 trên nền trắng (vượt mức WCAG AA), tạo độ nổi bật thể thao rõ hơn và không trùng đỏ/cam nên không làm nhạt bản đồ cơ 3 mức (`#16A34A`, `#D97706`, `#DC2626`) trên nền người xám `#CBD5E1`.
- Giảm chữ và bỏ dấu hiệu giống AI làm: bỏ emoji, bỏ dấu chấm than, bỏ câu chào sáo, bỏ khung kính mờ và bóng đổ nặng; dùng viền `1px` (`#E2E8F0`), bo góc đồng nhất (`16px` thẻ, `12px` nút, `10px` ô chọn), số liệu kiểu bảng điểm (`tabular-nums`), mỗi thẻ tối đa 1 dòng phụ và đưa giải thích dài vào nút `(i)`.
- Thao tác nhanh: mọi nút và ô chọn đạt tối thiểu `44px`; check-in mỗi ngày là bottom sheet chạm chọn hoàn toàn (nút `-0,1/+0,1`, giờ ngủ, sức khỏe, tâm trạng 1–5, chạm SVG hình người chọn vùng đau và mức 1–5), không cần gõ phím.

### Bước 3: Kết quả tạo demo
- Đã cập nhật `docs/design/demo_1912/index.html` (1 file duy nhất, CSS/JS và toàn bộ icon SVG viết nội tuyến, không tải font/ảnh/thư viện ngoài).
- Khung điện thoại `390×844` kèm thanh chuyển nhanh phía trên và hỗ trợ mở thẳng từng màn qua tham số `?screen=`:
  - `login` (1. Đăng nhập nền tối, đồ họa SVG bánh tạ/đường chạy, tên `Fit_Gym`, không hiện mật khẩu mặc định)
  - `forgot` (2. Quên mật khẩu, xác nhận nhân viên đặt lại)
  - `first-password` (3. Đổi mật khẩu lần đầu bắt buộc, kiểm tra độ dài và khớp mật khẩu)
  - `home` (4. Hôm nay: lời chào ngắn, chuông thông báo, ảnh đại diện mở `Tôi`, thẻ buổi tập, nút check-in)
  - `checkin` (5. Bottom sheet check-in mỗi ngày, bấm Lưu cập nhật ngay thẻ trên `Hôm nay`)
  - `progress` (6. Tiến bộ đúng 4 khối; khối Đúng kế hoạch có nút `"Thử mức <50%"` để hiện nút `"Lập kế hoạch mới"`; khối Hồi phục chạm từng nhóm cơ xem trạng thái)
  - `nutrition` (7. Dinh dưỡng: vòng kcal, 3 thanh Đạm/Tinh bột/Chất béo, 3 bữa Sáng/Trưa/Tối có nút `"Đã ăn"` tính lại số trực tiếp)
  - `workout` và `library` (8. Phác thảo Tập luyện có tick từng Set và nút `"AI đánh giá"`, Thư viện có tìm kiếm và lọc nhóm cơ)
  - `profile` (9. Tôi: gói tập, gia hạn, bảo lưu, đổi mật khẩu, đăng xuất)
- Thanh tab dưới có đúng 5 mục: `Hôm nay`, `Tập luyện`, `Tiến bộ`, `Dinh dưỡng`, `Thư viện`. Mọi màn có số liệu đều gắn nhãn `"Dữ liệu mẫu"`.

### Giới hạn chưa kiểm ở vòng này
- Chưa mở trình duyệt, chưa kiểm console và chưa chụp ảnh từng màn do ràng buộc không chạy lệnh shell ở vòng này; chuyển Claude chạy kiểm duyệt bằng trình duyệt ở bước Kiểm.
