# Thiết kế v2: đại tu app hội viên Fit_Gym theo các app gym trên thị trường

Ngày: 30/11/2026. Trạng thái: chờ duyệt. Thay mục 7 và 8 (đợt 2, đợt 3) của `2026-11-30-app-redesign-design.md`. Đợt 1 (hệ giao diện, nhánh `redesign-wave1`) giữ nguyên làm nền.

## 1. Vì sao đại tu
So sánh ngày 30/11/2026 với app hội viên phòng gym (PushPress, Glofox, Virtuagym) và app ghi buổi tập (Strong, Hevy, Fitbod):
- Fit_Gym đã có phần "phòng gym": mã vào cửa QR, gói tập, gia hạn QR.
- Fit_Gym thiếu phần cốt lõi của app tập: **ghi kg và số lần từng hiệp, điền sẵn số lần trước, xem tiến bộ**. Hiện chỉ "đánh dấu hoàn thành" cả buổi, nên không có dữ liệu để phân tích.
- Kế hoạch đề xuất không giống thực tế: 7 bài một buổi, mọi bài 3 × 12, Plank tính bằng "lần", không xếp bài lớn trước.
- Điểm khác biệt của Fit_Gym so với thị trường: kiểm tra tư thế Squat bằng AI ngay trên điện thoại.

## 2. Phạm vi
**Làm:** vòng lặp "Hôm nay → Bắt đầu buổi → Ghi từng hiệp → Tóm tắt buổi → Tiến bộ"; kế hoạch thực tế hơn; bộ câu hỏi lần đầu; tiến bộ có số liệu; AI Squat.
**Không làm:** PT, đặt lịch lớp, mạng xã hội, đồng bộ đồng hồ thông minh, thực đơn, đổi bài giữa buổi (để sau).

## 3. Cấu trúc điều hướng mới (5 tab)
| Tab | Nội dung |
|---|---|
| Hôm nay | Thẻ gói tập + nút "Mã vào cửa"; thẻ buổi hôm nay (nhóm cơ, số bài, thời lượng, nút **Bắt đầu buổi tập**); tiến độ tuần bằng bánh tạ; thẻ mời bổ sung hồ sơ khi thiếu |
| Tập luyện | Lịch tuần (dải 7 ngày); buổi của ngày chọn với nút **Bắt đầu buổi tập** cho mọi ngày có buổi; xem trước và đề xuất lại kế hoạch |
| Tiến bộ | Số buổi tuần/tháng; tổng khối lượng (kg × lần) theo tuần; kỷ lục cá nhân theo bài; biểu đồ mức tạ một bài; cân nặng theo thời gian; sơ đồ hồi phục nhóm cơ |
| Thư viện | Danh sách bài tập, lọc theo nhóm cơ và dụng cụ; chi tiết bài: hình cơ lớn, cách thực hiện, lịch sử và kỷ lục của chính hội viên với bài đó, nút kiểm tra tư thế (bài có AI) |
| Tôi | Thông tin, gói tập, hồ sơ tập luyện (sửa từng dòng), lịch sử check-in và thanh toán, thông báo, đổi mật khẩu, đăng xuất |

## 4. Màn ghi buổi tập (trọng tâm)
- Danh sách bài của buổi; mỗi bài là bảng hiệp: **Hiệp | Lần trước | kg | Lần (hoặc Giây) | ✓**.
- Số "Lần trước" và ô kg, lần được điền sẵn từ lần tập gần nhất của chính bài đó.
- Bấm ✓ một hiệp: lưu ngay lên máy chủ, tự chạy đồng hồ nghỉ theo thời gian nghỉ của bài, báo khi hết giờ.
- Thêm hoặc bớt hiệp; bài không tạ chỉ có ô lần; bài tính giờ chỉ có ô giây.
- Đồng hồ tổng thời gian buổi ở đầu màn.
- "Kết thúc buổi tập" → màn **Tóm tắt**: thời lượng, số hiệp, tổng khối lượng, kỷ lục mới (nếu có), so với buổi trước cùng nhóm cơ.
- Bỏ nút "Đánh dấu hoàn thành" cũ. Buổi chỉ hoàn thành qua màn ghi.

## 5. Dữ liệu (một migration `OverhaulWorkoutLogging`)
- `BAI_TAP` thêm `LoaiDoLuong` (`SoLan` | `ThoiGian`), `CoTa` (bool), `DungCu` (mã, nullable), `LaBaiChinh` (bài nhiều khớp, xếp trước). `NhomCoChinh` chỉ nhận 10 nhóm cố định: Ngực, Lưng, Vai, Tay trước, Tay sau, Bụng, Mông, Đùi trước, Đùi sau, Bắp chân.
- `CHI_TIET_BUOI_TAP` (đã chốt 29/11): `MaChiTietBuoiTap` PK, `MaBuoiTap` FK, `MaBaiTap` FK, `HiepSo` > 0, `SoLan` ≥ 0 (null với bài tính giờ), `ThoiGianGiay` ≥ 0 (null với bài tính lần), `KhoiLuongKg` ≥ 0 (null với bài không tạ), `ThoiDiem`. UNIQUE (`MaBuoiTap`, `MaBaiTap`, `HiepSo`). CHECK: đúng một trong `SoLan`, `ThoiGianGiay` có giá trị.
- `CHI_SO_CO_THE`: `MaChiSo` PK, `MaHoiVien` FK, `NgayDo`, `ChieuCaoCm` (50–250), `CanNangKg` (20–300). UNIQUE (`MaHoiVien`, `NgayDo`).
- `HO_SO_TAP_LUYEN` thêm `NoiTap`, `DungCu`, `NhomCoUuTien`, `CanNangMucTieuKg`.
- `CHI_TIET_KE_HOACH` thêm `ThoiGianGiay` cho bài tính giờ.
- 10 bài mẫu được chuẩn hóa: tên tiếng Anh, nhóm cố định, loại đo, dụng cụ, bài chính (Squat, Romanian Deadlift, Dumbbell Bench Press, One-arm Dumbbell Row, Pull-up, Dumbbell Shoulder Press).

## 6. API mới (nhóm hội viên, mã hội viên từ token, người khác 404)
- `GET /api/member/training-sessions/{id}/log`: bài, hiệp đã ghi, số lần trước của mỗi bài.
- `PUT /api/member/training-sessions/{id}/sets`: ghi một hiệp (idempotent theo bài + số hiệp); `DELETE` một hiệp.
- `POST /api/member/training-sessions/{id}/finish`: hoàn thành, trả tóm tắt (thời lượng, số hiệp, khối lượng, kỷ lục mới).
- `GET /api/member/progress/summary?weeks=8`: số buổi, khối lượng theo tuần, kỷ lục theo bài.
- `GET /api/member/exercises/{id}/history`: các buổi và mức tạ của hội viên với bài đó.
- `GET /api/member/muscle-activity?days=7`: hiệp theo nhóm cơ, lần tập gần nhất (hồi phục: dưới 48 giờ vừa tập, 48–96 giờ đang hồi phục, trên 96 giờ sẵn sàng).
- `GET/PUT /api/member/onboarding`, `GET/POST /api/member/body-metrics` (TDEE Mifflin-St Jeor, ghi rõ là ước tính tham khảo).

## 7. Luật đề xuất kế hoạch mới (giá trị khởi đầu, chưa có huấn luyện viên xác nhận, đặt trong cấu hình)
- Số bài mỗi buổi theo thời lượng: 30 → 3, 45 → 4, 60 → 5, 90 → 6; tối đa 6.
- Bài chính xếp trước bài phụ; mỗi buổi tối đa 2 bài cùng nhóm cơ.
- Theo mục tiêu: Tăng cơ 3 × 8–12, nghỉ 90 giây; Giảm mỡ 3 × 12–15, nghỉ 45 giây; Tăng sức bền 2 × 15–20, nghỉ 30 giây; Duy trì thể lực 3 × 10–12, nghỉ 60 giây. Trình độ Mới bắt đầu bớt 1 hiệp.
- Bài tính giờ: 30 giây (Mới bắt đầu) đến 45 giây.
- Lọc bài theo dụng cụ hội viên có; ưu tiên nhóm cơ đã chọn. Cùng đầu vào cho cùng kế hoạch.

## 8. Thứ tự làm
| Đợt | Nội dung | Mốc |
|---|---|---|
| 2A | Migration, chuẩn hóa bài mẫu, form bài tập trên web | Tuần 8 |
| 2B | API ghi hiệp + màn ghi buổi tập + màn tóm tắt; bỏ "Đánh dấu hoàn thành"; tab Tập luyện mở buổi bất kỳ | Tuần 8 |
| 2C | Luật đề xuất mới | Tuần 8 |
| 2D | Tab Tiến bộ (khối lượng, kỷ lục, mức tạ theo bài, hồi phục); lịch sử bài trong Thư viện | Tuần 8–9 |
| 2E | Bộ câu hỏi lần đầu, chỉ số cơ thể, TDEE | Tuần 9 |
| 3 | AI Squat (theo `AI_FORM_CHECK.md`), người 3D | Tuần 9 |

## 9. Kiểm tra
- Test console: ghi hiệp đúng chủ, idempotent, CHECK loại đo; tóm tắt và kỷ lục tính đúng; luật mới (số bài theo thời lượng, bài chính trước, Plank ra giây).
- Widget test: ghi hiệp điền sẵn số lần trước, đồng hồ nghỉ tự chạy, màn tóm tắt, tab Tiến bộ với dữ liệu giả.
- Báo cáo: cập nhật ERD, 3NF, ràng buộc toàn vẹn cho 2 bảng và các cột mới; ghi phần so sánh thị trường kèm nguồn.
