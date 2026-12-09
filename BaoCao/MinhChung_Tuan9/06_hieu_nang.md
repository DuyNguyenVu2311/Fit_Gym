# Hiệu năng truy vấn báo cáo (bước 1.9)

Đo ngày 09/12/2026 trên máy phát triển, SQL Server Express, CSDL `FitGymDev`.

Quy mô dữ liệu (dữ liệu mẫu): `LICH_SU_CHECKIN` 2.343 dòng, `THANH_TOAN` 595 dòng, `DANG_KY_GOI_TAP` 319 dòng, `HOI_VIEN` 143 dòng. Các con số dưới đây chỉ đúng cho quy mô này; không dùng để suy ra hiệu năng ở quy mô vận hành thật.

## 1. Ba truy vấn nặng nhất của phần báo cáo

Chạy 4 lần để làm nóng bộ đệm, đo ở lần thứ 5 bằng `SET STATISTICS TIME, IO ON` (script: scratchpad `perf.sql`, nội dung chép ở cuối file).

| Truy vấn | Bảng đọc (số trang logic) | Thời gian CPU | Thời gian chạy |
|---|---|---|---|
| Q1. Đếm đăng ký theo tình trạng (`vw_TinhTrangDangKy`) | DANG_KY_GOI_TAP 7, HOI_VIEN 5, THANH_TOAN 16 | 0 ms | 6 ms |
| Q2. Doanh thu theo nguồn 01/08–09/12 (`vw_DoanhThuTheoNgay`) | THANH_TOAN 16, DANG_KY_GOI_TAP 4, GOI_TAP 3 | 16 ms | 7 ms |
| Q3. Lượt vào theo giờ 01/08–09/12 | LICH_SU_CHECKIN 26 | 0 ms | 3 ms |

`sys.dm_db_missing_index_details` không đề xuất chỉ mục nào sau khi chạy.

## 2. Toàn bộ hàm báo cáo

`ReportService.GetAsync` (hàm của trang `/Reports`), 20 lần liên tiếp sau 1 lần khởi động, mỗi lần một `DbContext` mới:

| Khoảng ngày | Trung vị | Nhỏ nhất | Lớn nhất |
|---|---|---|---|
| 01/08/2026 – 09/12/2026 | 37 ms | 33 ms | 81 ms |
| 01/11/2026 – 30/11/2026 | 29 ms | 24 ms | 72 ms |

## 3. Nhận xét từ kế hoạch thực thi và mã nguồn (chưa đo ở quy mô lớn)

| Điểm | Bằng chứng | Ảnh hưởng khi dữ liệu tăng | Đề xuất |
|---|---|---|---|
| `LICH_SU_CHECKIN` không có chỉ mục trên `ThoiGianVao`; Q3 quét toàn bảng (26 trang) | Danh sách chỉ mục: PK, MaDangKy, MaSuKien | Số trang đọc tăng theo tổng số lượt vào, không theo khoảng ngày được chọn | Chỉ mục `(ThoiGianVao) INCLUDE (TrangThai, PhuongThuc)` |
| `THANH_TOAN` không có chỉ mục trên `NgayThanhToan` | Danh sách chỉ mục: PK, MaDangKy, MaNhanVien, MaPhieuKho, MaYeuCau | Như trên với số khoản thu | Chỉ mục `(NgayThanhToan) INCLUDE (TrangThai, SoTien, PhuongThuc)` |
| `ReportService.cs:39-40` nạp mọi đăng ký của hội viên thật vào bộ nhớ, không lọc theo khoảng ngày | Mã nguồn | Thời gian và bộ nhớ tăng theo toàn bộ lịch sử đăng ký | Lọc theo khoảng ngày cần thiết khi số đăng ký lớn |

Ở quy mô dữ liệu mẫu, thời gian chạy đều dưới 100 ms nên chưa cần đổi. Đánh giá ở quy mô lớn hơn: [CHƯA CÓ SỐ LIỆU].

## Phụ lục: truy vấn đo

```sql
SET STATISTICS TIME ON; SET STATISTICS IO ON;
SELECT TinhTrang, COUNT(*) FROM vw_TinhTrangDangKy GROUP BY TinhTrang;
SELECT Nguon, SUM(DoanhThu) FROM vw_DoanhThuTheoNgay WHERE NgayVN BETWEEN '2026-08-01' AND '2026-12-09' GROUP BY Nguon;
SELECT DATEPART(hour, ThoiGianVao), COUNT(*) FROM LICH_SU_CHECKIN
WHERE TrangThai = N'ThanhCong' AND CAST(ThoiGianVao AS date) BETWEEN '2026-08-01' AND '2026-12-09' GROUP BY DATEPART(hour, ThoiGianVao);
```
