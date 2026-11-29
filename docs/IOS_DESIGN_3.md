# Thiết kế giao diện app hội viên FitGym (iOS)

Đặc tả để dựng bằng Flutter, giao diện theo chuẩn iOS. Bản dựng HTML tương tác nằm ở `docs/design/member-app-prototype.html`; mọi thông số cần thiết có ở dưới. Tất cả số liệu trong màn hình dưới đây (tên, giá, số buổi, độ tin cậy 0,86…) là DỮ LIỆU MẪU, phải thay bằng dữ liệu từ API.

## 1. Hướng thiết kế
- Sản phẩm: app cho hội viên phòng gym xem gói tập, gia hạn, đặt mục tiêu, theo dõi lịch tập, thử phân tích động tác.
- Tính cách: tập trung, chính xác, hơi ấm. Tối, yên tĩnh; màu cam chỉ dùng cho điểm quan trọng.
- Dấu hiệu riêng (signature): hàng chấm đánh dấu số hiệp đã tập (chấm cam đặc = đã xong, chấm rỗng viền mờ = chưa).
- Khoảnh khắc nổi bật: thẻ hội viên ở Trang chủ, khung xương tư thế ở màn Phân tích, đồng hồ nghỉ ở màn Buổi tập, con số lớn ở Kết quả.
- Không dùng: emoji, gradient màu, đổ bóng phát sáng, chữ hoa toàn bộ, thanh trạng thái giả.

## 2. Token
Khung màn hình 393×852 (iPhone 15). Lưới 4 px.

| Token | Giá trị | Dùng cho |
|---|---|---|
| bg | #141415 | nền |
| card | #19191b | thẻ |
| raised | #232325 | bề mặt nâng, mục đang chọn |
| line | rgba(237,237,237,.08) | đường kẻ mảnh |
| t1 / t2 / t3 | #ededed / #a1a1a6 / #85858b | chữ chính / phụ / mờ |
| accent | #ff6a2b (chữ trên nền cam: #141415) | nút chính, mục chọn, số quan trọng |
| positive | #4cc38a | còn hiệu lực, thành công |
| negative | #e5484d | đăng xuất, lỗi |
| tab bar | nền #0f0f10, cao 83 (gồm vùng an toàn dưới 34) | |

- Chữ: SF Pro (mặc định iOS), dự phòng Inter. Cỡ: tiêu đề lớn 34/40 đậm 600, tiêu đề mục 17/22 đậm 600, thân 15/20, nhãn 13/18, tab 11/14. Chỉ dùng độ đậm 400, 500, 600. Số dùng chữ số đều (tabular figures).
- Lề ngang 20. Đỉnh trang đệm 59 (vùng an toàn trên). Khoảng cách giữa các khối 20; trong nhóm 8–12.
- Bo góc: thẻ 16, nút 14, ô chọn/chip 10–12, ô nhập 12. Nút cao 50. Hàng danh sách cao tối thiểu 56.
- Nút chính: nền cam, chữ #141415. Nút phụ: nền raised + viền mờ. Hover/nhấn: đổi màu nền nhẹ, nhấn thu nhỏ 0.98. Một đường cong chuyển động cubic-bezier(.22,1,.36,1), 150 ms.
- Chuyển trang kiểu iOS, nút quay lại ở góc trên trái (chevron, vùng chạm 44×44).
- Tab dưới 5 mục: Trang chủ, Lịch tập, Bài tập, Tiến độ, Tài khoản (icon nét 1.5, mục đang chọn icon cam, chữ sáng). Các màn con (Gói tập, Mục tiêu, Lịch sử, Thông báo, Đổi mật khẩu, Chi tiết bài tập, Phân tích, Kết quả, Thanh toán QR, Buổi tập) không hiện tab bar, có nút quay lại.

## 3. Sơ đồ điều hướng
```
Đăng nhập → Trang chủ
Tab: Trang chủ | Lịch tập | Bài tập | Tiến độ | Tài khoản

Trang chủ  → Gói tập (thẻ hội viên), Buổi tập ("Bắt đầu buổi tập"), Lịch tập ("Xem lịch")
Lịch tập   → Chi tiết bài tập (chạm một bài)
Bài tập    → Chi tiết bài tập; thẻ "Phân tích gần nhất" → Kết quả
Chi tiết bài tập → Phân tích động tác → Kết quả → (lưu) Tiến độ
Buổi tập   → (kết thúc) Tiến độ
Tài khoản  → Gói tập | Mục tiêu | Lịch sử | Thông báo | Đổi mật khẩu | Đăng xuất
Gói tập    → Thanh toán QR → Lịch sử
```

## 4. Từng màn hình
Cột "Dữ liệu" là API thật cung cấp dữ liệu cho màn đó (`src/FitGym.Api/Features/Member`).

1. **Đăng nhập.** Tên đơn vị (từ `/api/organization`), ô tài khoản/email, ô mật khẩu, nút "Đăng nhập". Lỗi: "Sai tài khoản hoặc mật khẩu". Dữ liệu: `POST /api/auth/login`.
2. **Trang chủ.** Tiêu đề; thẻ hội viên (tên gói, "còn N ngày", ngày kết thúc, mã hội viên, trạng thái hiệu lực), chạm mở Gói tập. Mục "Buổi tập hôm nay": tên buổi, thời lượng, từng bài với hàng chấm hiệp; nút "Bắt đầu buổi tập". Dữ liệu: `subscriptions/current`, `training-sessions`.
3. **Lịch tập.** Tiêu đề, dòng "Tuần dd/MM – dd/MM · Đã tập x/y buổi"; dải 7 ngày (T2..CN) có chấm ngày có buổi; danh sách bài của ngày chọn: tên, "4 hiệp × 8 lần · nghỉ 90 giây", chấm hiệp. Nút "Đánh dấu hoàn thành". Dữ liệu: `training-sessions`, `training-plans/current`.
4. **Bài tập.** Ô tìm kiếm, chip nhóm cơ, danh sách bài (tên, nhóm cơ, nhãn "Hỗ trợ AI" nếu `HoTroAI`), thẻ "Phân tích gần nhất". Dữ liệu: `exercises`.
5. **Chi tiết bài tập.** Tên, nhóm cơ, khung video hướng dẫn (`LinkVideo`), "Cách thực hiện" từng bước (`MoTa`), thẻ "Nghỉ ngơi" và "Dinh dưỡng, mục tiêu …" (nội dung tham khảo, kèm dòng "Hướng dẫn tham khảo, không thay thế tư vấn chuyên môn"). Nút "Phân tích động tác bằng AI" chỉ hiện khi `HoTroAI`. Lưu ý: hiện `BaiTap` chưa có trường nghỉ ngơi/dinh dưỡng; hiển thị theo nội dung chung hoặc ẩn nếu chưa có dữ liệu.
6. **Phân tích động tác.** Chip chọn bài (Squat, Hít đất), khung camera với điểm khớp nối bằng đường mảnh (điểm quan trọng màu cam, còn lại xám sáng), nhãn "Đang nhận diện", hai số "lần đếm được" và "độ tin cậy". Nút "Dừng và xem kết quả", "Tải video lên". Dòng chú thích: "Camera chỉ bật khi bạn bấm bắt đầu · Kết quả thử nghiệm, chỉ để tham khảo".
7. **Kết quả phân tích.** Số lần đếm được cỡ lớn màu cam; hàng "Độ tin cậy", "Ngày phân tích", "Phiên bản mô hình"; "Nhận xét" (một đoạn văn `NhanXet`); nút "Lưu vào buổi tập", "Phân tích lại". Dữ liệu: `KetQuaPhanTichAI` (chỉ có các trường này; không có biểu đồ từng lần).
8. **Buổi tập.** Tên buổi, "Buổi k trên N tuần này · M phút"; thẻ đồng hồ nghỉ giữa hiệp cỡ lớn màu cam, dòng "Theo kế hoạch: nghỉ 90 giây"; bài hiện tại với hàng chấm hiệp; danh sách "Hiệp 1 · 8 lần … Xong/Đang tập/Chưa tập" (KHÔNG có mức tạ); nút "Hoàn thành hiệp k", "Kết thúc buổi tập". Chỉ trạng thái hoàn thành buổi được gửi lên API.
9. **Tiến độ.** Tiêu đề; bộ chọn "Tuần | Tháng"; biểu đồ cột 6 tuần (tuần hiện tại màu cam, còn lại xám); số liệu "buổi đã tập", "đạt mục tiêu x/y"; danh sách buổi gần đây. Tính từ `BuoiTap`.
10. **Tài khoản.** Avatar chữ cái đầu, họ tên, mã hội viên, email; nhóm 1: Gói tập và gia hạn, Mục tiêu tập luyện, Lịch sử check-in và thanh toán; nhóm 2: Thông báo (số mới), Đổi mật khẩu, Đăng xuất (đỏ). Dữ liệu: `me`.
11. **Mục tiêu tập luyện.** Chip một lựa chọn: Mục tiêu (Giảm mỡ, Tăng cơ, Tăng sức bền, Duy trì thể lực); Trình độ (Mới bắt đầu, Trung bình, Nâng cao); Số ngày tập mỗi tuần 1–7; Thời lượng mỗi buổi (30, 45, 60, 90 phút); ô "Điều kiện tập luyện". Nút "Lưu mục tiêu"; dòng "Nhân viên sẽ xem và duyệt kế hoạch trước khi áp dụng". Khớp 5 cột của `HoSoTapLuyen`.
12. **Gói tập và gia hạn.** Thẻ gói hiện tại; danh sách gói để gia hạn (tên, giá) từ `packages`, mục chọn viền cam; thẻ báo giá (bắt đầu, kết thúc, tổng tiền) từ `renewals/quote`; nút "Gia hạn bằng mã QR"; dòng "Gói được kích hoạt sau khi nhân viên xác nhận đã nhận tiền".
13. **Thanh toán bằng QR.** Ảnh QR (từ `payments/{id}/qr`, nền sáng để quét), số tiền, hàng "Mã yêu cầu" (`MaYeuCau`), "Trạng thái: Chờ xác nhận"; nút "Tôi đã chuyển khoản" (chỉ chuyển sang Lịch sử), "Huỷ". App không tự xác nhận thanh toán; chỉ nhân viên xác nhận.
14. **Lịch sử.** Hai nhóm: "Thanh toán" (gói, số tiền, phương thức/ngày, trạng thái có chấm màu: Chờ xác nhận cam, Thành công xanh) và "Lượt vào phòng" (ngày giờ, tên gói, phương thức). Dữ liệu: `payments`, `check-ins`.
15. **Thông báo.** Nhóm "Mới" (chấm cam) và "Trước đó": gói sắp hết hạn, thanh toán chờ/đã xác nhận, kế hoạch được duyệt. Tính từ dữ liệu có sẵn.
16. **Đổi mật khẩu.** Ba ô: mật khẩu hiện tại, mật khẩu mới, nhập lại; quy tắc "Tối thiểu 8 ký tự, gồm chữ hoa, chữ thường, số và ký tự đặc biệt"; nút "Cập nhật mật khẩu".

(Bản thiết kế từng có 18 màn, gồm "Hồ sơ tập luyện" chiều cao/cân nặng và "Yêu cầu điều chỉnh kế hoạch". Hai màn này đã BỎ vì không có dữ liệu tương ứng. Còn 16 màn ở trên.)

## 5. Việc KHÔNG đưa vào app
- Check-in khuôn mặt, màn đồng ý sinh trắc học, quản lý dữ liệu khuôn mặt (do thiết bị đặt ở phòng gym xử lý).
- Màn dành cho chủ phòng gym (đã gộp vào Quản lý trên web).
- Ghi mức tạ từng hiệp, biểu đồ chi tiết từng lần tập.

## 6. Gợi ý dựng bằng Flutter
- `CupertinoApp`/`CupertinoPageScaffold` hoặc `MaterialApp` với theme tối tuỳ chỉnh; `CupertinoTabScaffold` cho 5 tab; `CupertinoNavigationBar` với tiêu đề lớn.
- Tách `lib/core/theme/app_theme.dart` chứa token ở mục 2; widget dùng chung: `PrimaryButton`, `SecondaryButton`, `InfoCard`, `SetDots`, `ListRow`, `ChoiceChips`.
- Một lớp `ApiClient` (đã có) xử lý token và 401 → về đăng nhập.

## 7. Bổ sung: luồng phân tích động tác (18 màn)
Thêm hai màn và đổi một màn so với mục 4. Chi tiết nghiệp vụ nằm ở `AI_FORM_CHECK.md`.
- **Đồng ý dùng camera** (mới): từ Chi tiết bài tập, nút "Phân tích động tác bằng AI" mở màn này trước khi vào Phân tích. Nút "Cho phép và bắt đầu" mở Phân tích, "Để sau" quay về Chi tiết bài tập.
- **Kết quả phân tích** (đổi): thêm nhóm "Cần sửa" với tối đa 2 thẻ (tên lỗi, số đo, cách sửa, lần bị lỗi) và dòng phần làm tốt. Nút chính "Xem lại bằng mô hình cơ bắp" mở màn Xem lại, nút phụ "Lưu vào buổi tập". Màn cao 960.
- **Xem lại động tác** (mới): mô hình cơ thể vẽ từ tọa độ khớp, cơ chính đậm, cơ phụ nhạt (cùng màu cam #ff6a2b, đổi độ đậm), nét đứt mức cần đạt, vòng đỏ ở khớp lỗi, thanh thời gian có dấu lỗi đỏ, tốc độ 0,5× và 1×, chuyển "Cơ bắp / Khung xương", chú giải nhóm cơ.
Luồng: Chi tiết bài tập → Đồng ý dùng camera → Phân tích động tác → Kết quả → Xem lại động tác → Kết quả.
