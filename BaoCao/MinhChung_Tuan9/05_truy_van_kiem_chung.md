# So sánh số liệu báo cáo với truy vấn SQL độc lập (bước 1.8)

Chạy ngày 09/12/2026 trên `FitGymDev` (dữ liệu mẫu). Bên ứng dụng: gọi trực tiếp `ReportService.GetAsync` (cùng hàm trang `/Reports` dùng, ngưỡng tồn thấp 5 như `Reports:LowStockThreshold` mặc định) bằng một chương trình console nhỏ tham chiếu `FitGym.Infrastructure`. Bên SQL: `database/truy_van_kiem_chung.sql` dùng 3 view trong `database/FitGym_views.sql` và bảng gốc, không dùng mã C#.

Các chỉ số phụ thuộc ngày hôm nay (ExpiringRegistrations, ExpiredRegistrations, RenewalBase) tính theo ngày 09/12/2026 giờ Việt Nam.

## Tháng 11/2026

Khoảng 2026-11-01 đến 2026-11-30 (dữ liệu mẫu, FitGymDev)
| Chỉ số | ReportService (C#) | SQL độc lập | Kết quả |
|---|---|---|---|
| PaidTransactions | 107 | 107 | Khớp |
| Revenue | 38860000.0 | 38860000.00 | Khớp |
| PendingQrRequests | 0 | 0 | Khớp |
| SuccessfulCheckIns | 1232 | 1232 | Khớp |
| FailedCheckIns | 40 | 40 | Khớp |
| NewRegistrations | 54 | 54 | Khớp |
| Renewals | 19 | 19 | Khớp |
| ExpiringRegistrations | 16 | 16 | Khớp |
| ExpiredRegistrations | 77 | 77 | Khớp |
| LowStockItems | 0 | 0 | Khớp |
| GoodsRevenue | 10274000.0 | 10274000.00 | Khớp |
| GoodsTransactions | 175 | 175 | Khớp |
| RenewalBase | 31 | 31 | Khớp |
| Renewed | 19 | 19 | Khớp |
| MaintenanceCost | 6165000.0 | 6165000.00 | Khớp |
| Sources[Bán hàng].Count | 175 | 175 | Khớp |
| Sources[Bán hàng].Amount | 10274000.0 | 10274000.00 | Khớp |
| Sources[Gói tập].Count | 75 | 75 | Khớp |
| Sources[Gói tập].Amount | 37900000.0 | 37900000.00 | Khớp |
| Sources[Vé ngày].Count | 32 | 32 | Khớp |
| Sources[Vé ngày].Amount | 960000.0 | 960000.00 | Khớp |
| Methods[QR].Count | 39 | 39 | Khớp |
| Methods[QR].Amount | 16690000.0 | 16690000.00 | Khớp |
| Methods[TienMat].Count | 68 | 68 | Khớp |
| Methods[TienMat].Amount | 22170000.0 | 22170000.00 | Khớp |
| CheckInMethods[KhuonMat] | 328 | 328 | Khớp |
| CheckInMethods[MaQR] | 708 | 708 | Khớp |
| CheckInMethods[ThuCong] | 196 | 196 | Khớp |
| CheckInHours[01] | 2 | 2 | Khớp |
| CheckInHours[02] | 1 | 1 | Khớp |
| CheckInHours[05] | 64 | 64 | Khớp |
| CheckInHours[06] | 133 | 133 | Khớp |
| CheckInHours[07] | 129 | 129 | Khớp |
| CheckInHours[08] | 68 | 68 | Khớp |
| CheckInHours[10] | 1 | 1 | Khớp |
| CheckInHours[11] | 42 | 42 | Khớp |
| CheckInHours[12] | 60 | 60 | Khớp |
| CheckInHours[13] | 39 | 39 | Khớp |
| CheckInHours[15] | 1 | 1 | Khớp |
| CheckInHours[16] | 61 | 61 | Khớp |
| CheckInHours[17] | 119 | 119 | Khớp |
| CheckInHours[18] | 158 | 158 | Khớp |
| CheckInHours[19] | 133 | 133 | Khớp |
| CheckInHours[20] | 159 | 159 | Khớp |
| CheckInHours[21] | 62 | 62 | Khớp |

Tổng: 45 chỉ số, 45 khớp, 0 lệch

## Toàn bộ dữ liệu mẫu (01/08/2026 đến 09/12/2026)

Khoảng 2026-08-01 đến 2026-12-09 (dữ liệu mẫu, FitGymDev)
| Chỉ số | ReportService (C#) | SQL độc lập | Kết quả |
|---|---|---|---|
| PaidTransactions | 254 | 254 | Khớp |
| Revenue | 98300000.0 | 98300000.00 | Khớp |
| PendingQrRequests | 3 | 3 | Khớp |
| SuccessfulCheckIns | 2282 | 2282 | Khớp |
| FailedCheckIns | 61 | 61 | Khớp |
| NewRegistrations | 142 | 142 | Khớp |
| Renewals | 43 | 43 | Khớp |
| ExpiringRegistrations | 16 | 16 | Khớp |
| ExpiredRegistrations | 77 | 77 | Khớp |
| LowStockItems | 0 | 0 | Khớp |
| GoodsRevenue | 21296000.0 | 21296000.00 | Khớp |
| GoodsTransactions | 336 | 336 | Khớp |
| RenewalBase | 64 | 64 | Khớp |
| Renewed | 42 | 42 | Khớp |
| MaintenanceCost | 8715000.0 | 8715000.00 | Khớp |
| Sources[Bán hàng].Count | 336 | 336 | Khớp |
| Sources[Bán hàng].Amount | 21296000.0 | 21296000.00 | Khớp |
| Sources[Gói tập].Count | 187 | 187 | Khớp |
| Sources[Gói tập].Amount | 96290000.0 | 96290000.00 | Khớp |
| Sources[Vé ngày].Count | 67 | 67 | Khớp |
| Sources[Vé ngày].Amount | 2010000.0 | 2010000.00 | Khớp |
| Methods[QR].Count | 90 | 90 | Khớp |
| Methods[QR].Amount | 40120000.0 | 40120000.00 | Khớp |
| Methods[TienMat].Count | 164 | 164 | Khớp |
| Methods[TienMat].Amount | 58180000.0 | 58180000.00 | Khớp |
| CheckInMethods[KhuonMat] | 623 | 623 | Khớp |
| CheckInMethods[MaQR] | 1287 | 1287 | Khớp |
| CheckInMethods[ThuCong] | 372 | 372 | Khớp |
| CheckInHours[01] | 2 | 2 | Khớp |
| CheckInHours[02] | 1 | 1 | Khớp |
| CheckInHours[05] | 122 | 122 | Khớp |
| CheckInHours[06] | 240 | 240 | Khớp |
| CheckInHours[07] | 219 | 219 | Khớp |
| CheckInHours[08] | 113 | 113 | Khớp |
| CheckInHours[10] | 1 | 1 | Khớp |
| CheckInHours[11] | 91 | 91 | Khớp |
| CheckInHours[12] | 109 | 109 | Khớp |
| CheckInHours[13] | 80 | 80 | Khớp |
| CheckInHours[15] | 1 | 1 | Khớp |
| CheckInHours[16] | 126 | 126 | Khớp |
| CheckInHours[17] | 232 | 232 | Khớp |
| CheckInHours[18] | 271 | 271 | Khớp |
| CheckInHours[19] | 267 | 267 | Khớp |
| CheckInHours[20] | 275 | 275 | Khớp |
| CheckInHours[21] | 130 | 130 | Khớp |
| CheckInHours[22] | 2 | 2 | Khớp |

Tổng: 46 chỉ số, 46 khớp, 0 lệch
