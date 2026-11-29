# Kế hoạch: Bán hàng tại quầy + đơn giản hóa kho (Đợt D1)

## Context
Fit_Gym là đồ án 1 người, còn 2–4 tuần. Quyết định đã chốt (29/11/2026): làm theo thứ tự **Bán hàng → Khuyến mãi → Bảo lưu**. Kế hoạch này chỉ cho bước 1. Phòng tập bán nước, khăn, đồ ăn nhẹ; tủ đồ và dụng cụ miễn phí (không quản lý thuê). Yêu cầu:
- Bán nhanh nhiều món như POS, tự trừ kho.
- Thu **tiền mặt** (ghi nhận ngay) hoặc **QR** (chờ xác nhận tay, giống gói tập).
- Doanh thu bán hàng **tách riêng** doanh thu gói.
- **Đơn giản hóa kho**: bỏ trạng thái Nháp/Đang xác nhận; nhập kho cộng tồn ngay; giữ **phiếu xuất thủ công kèm lý do** (hỏng, hết hạn, dùng nội bộ).
- Giữ nguyên Thiết bị & bảo trì.

Hiện trạng: kho có phiếu Nhập/Xuất 3 trạng thái, nhưng không có luồng bán; `THANH_TOAN.MaPhieuKho` có sẵn mà chưa dùng, nên tiền bán hàng không vào doanh thu.

## Hướng tiếp cận (không cần migration)
Dùng lại schema có sẵn:
- **Đơn bán = `PHIEU_NHAP_XUAT_KHO` với `LoaiPhieu = "Ban"`** (cột không có check constraint). Dòng hàng nằm ở `CHI_TIET_PHIEU_KHO` với `DonGia` = giá bán lúc bán.
- **Tiền = `THANH_TOAN` gắn `MaPhieuKho`** (constraint `CK_THANH_TOAN_Nguon` đã cho phép).
- **Tồn kho = Nhập − (Xuất + Bán)**, chỉ tính phiếu `DaXacNhan`. Sửa `CalculateStockAsync` cho đúng công thức này.
- **Trạng thái phiếu sau khi đơn giản hóa:**
  - Nhập, Xuất: tạo là `DaXacNhan` ngay.
  - Bán tiền mặt: `DaXacNhan` + thanh toán `ThanhCong`.
  - Bán QR: phiếu `ChoThanhToan` (không trừ kho) + thanh toán `ChoThanhToan`. Khi xác nhận tiền: kiểm tồn lại, phiếu chuyển `DaXacNhan`, thanh toán chuyển `ThanhCong`. Hủy: phiếu `DaHuy`, thanh toán `ThatBai`.
  - Phiếu `BanNhap` cũ trong DB vẫn hiển thị nhưng không tính tồn. Không xóa dữ liệu cũ.
- Mọi thao tác ghi kho dùng transaction `Serializable` + kiểm tồn từng dòng như `WarehouseService.ConfirmAsync` hiện có.

## Thay đổi theo file

### Application
- `src/FitGym.Application/Features/Warehouse/IWarehouseService.cs`
  - `DocumentTypes.Sale = "Ban"`; `DocumentStatuses.PendingPayment = "ChoThanhToan"`, `Cancelled = "DaHuy"` (giữ `Draft` và `Confirming` để đọc dữ liệu cũ).
  - `IssueReasons` = ["Hàng hỏng", "Hết hạn", "Dùng nội bộ", "Khác"].
  - Record mới: `StockMoveRequest(int MaNhanVien, string LoaiPhieu, string? GhiChu, IReadOnlyList<SaleLine> Lines)`, `SaleLine(int MaHangHoa, int SoLuong)`, `SaleRequest(int MaNhanVien, IReadOnlyList<SaleLine> Lines, string PhuongThuc, string RequestKey)`, `SaleSummary`, `SaleDetail`.
  - Interface: thay `CreateDocumentAsync` / `AddOrUpdateLineAsync` / `RemoveLineAsync` / `ConfirmAsync` bằng:
    - `RecordStockMoveAsync(StockMoveRequest)`: Nhập/Xuất ghi nhận ngay, Xuất bắt buộc lý do và kiểm tồn.
    - `CreateSaleAsync(SaleRequest)` → `OperationResult<int>` (mã phiếu).
    - `ConfirmSalePaymentAsync(int saleId, int employeeId)`, `CancelSaleAsync(int saleId)`.
    - `ListSalesAsync(DateTime? from, DateTime? to, string? status)`, `GetSaleAsync(int id)`.

### Infrastructure
- `src/FitGym.Infrastructure/Features/Warehouse/WarehouseService.cs`
  - `CalculateStockAsync`: tính chung cho nhiều mặt hàng trong 1 truy vấn (dùng cho cả bán nhiều món); Bán tính như Xuất.
  - `CreateSaleAsync`:
    - Gộp dòng trùng mặt hàng; số lượng 1–999; hàng phải `HoatDong`; giá lấy `GiaBan` hiện tại.
    - Kiểm tồn; tạo phiếu + dòng + `THANH_TOAN`, tất cả trong 1 transaction `Serializable`.
    - Chống bấm trùng bằng `RequestKey` → `THANH_TOAN.MaYeuCau` (unique index sẵn có), cùng mẫu với `RegistrationService`.
  - `ConfirmSalePaymentAsync`: kiểm tồn lại trước khi trừ, vì giữa lúc tạo QR và lúc khách trả, hàng có thể đã bán hết.
  - `RecordStockMoveAsync`: Nhập/Xuất ghi nhận ngay; xuất âm thì báo lỗi.
- `src/FitGym.Infrastructure/Features/Reports/ReportService.cs` + `IReportService.cs`
  - Thêm `GoodsRevenue`, `GoodsTransactions`, `TopGoods` (top 5 mặt hàng theo số lượng và tiền). Doanh thu gói giữ nguyên, nhờ đó `data-revenue` của test cũ không đổi.

### Web
- **Màn mới `/Sales` (POS tại quầy)**: `src/FitGym.Web/Features/Sales/SalesController.cs`, `Views/Sales/Index.cshtml`, `Views/Sales/Details.cshtml`.
  - Trái: lưới mặt hàng đang bán (tên, giá, tồn; hết hàng thì mờ đi), bấm để thêm vào đơn.
  - Phải: giỏ (tăng giảm số lượng), tổng tiền, chọn Tiền mặt / QR, nút **Thu tiền**. Phần giỏ do JS nhỏ `wwwroot/js/sales.js` xử lý; khi gửi chỉ đăng `MaHangHoa[]` và `SoLuong[]`, server tự tính lại giá.
  - Dưới: đơn bán hôm nay (giờ, số món, tổng, phương thức, trạng thái).
  - Chi tiết đơn QR: hiện QR qua `PaymentQrPayload` + QRCoder, giống `PaymentsController.QrCode`; nút "Xác nhận đã nhận tiền" (tick xác nhận) và "Hủy đơn".
  - Form có `data-submit-once` (đã có trong `operations.js`).
- **Kho đơn giản**: `Views/WarehouseDocuments/*` + `WarehouseDocumentsController`.
  - Bỏ luồng nháp, thêm dòng, xác nhận. Thay bằng 1 form "Nhập kho" / "Xuất kho" có nhiều dòng (cùng component giỏ của POS) + ô lý do (bắt buộc khi xuất), lưu là xong.
  - Danh sách phiếu thêm cột Loại (Nhập / Xuất / Bán) và lý do.
- `Views/Goods/Index.cshtml`: cột Tồn kho có cảnh báo sắp hết (≤ 5), nút "Nhập thêm".
- `Views/Shared/_Layout.cshtml`: menu "Quầy lễ tân" thêm **"Bán hàng"** (icon `cash`).
- `Views/Home/_OperationsSnapshot.cshtml` + `HomeController`: thẻ doanh thu thành "Doanh thu hôm nay" = gói + hàng, ghi phụ "Gói X · Hàng Y".
- `Views/Reports/Index.cshtml`: thẻ "Doanh thu bán hàng" và danh sách "Mặt hàng bán chạy" (dạng `bar-list` sẵn có).
- `Payments`: giữ nguyên, chỉ cho gói tập. Đơn bán QR được xác nhận ở `/Sales/Details`.

### Tests
- `tests/FitGym.WarehouseFunctionalTests/Program.cs`: viết lại theo luồng mới.
  - Nhập cộng tồn ngay; xuất vượt tồn bị từ chối; xuất bắt buộc lý do.
  - Bán tiền mặt trừ tồn và tạo thanh toán `ThanhCong`.
  - Bán QR không trừ tồn cho tới khi xác nhận; xác nhận khi hết hàng bị từ chối; hủy QR thì thanh toán `ThatBai`.
  - Gửi lại cùng `RequestKey` chỉ tạo 1 đơn.
- `tests/warehouse-contract.ps1`: thay các assert về Draft/Confirm bằng: có `CreateSaleAsync` + `Serializable` + `MaPhieuKho` + anti-forgery.
- `tests/FitGym.WebWorkflowTests/Program.cs`: POST `/Sales` tiền mặt ghi đúng doanh thu; nhân viên thường bán được; trang `/Sales` render.
- `tests/FitGym.ReportsFunctionalTests`: doanh thu hàng tách riêng, doanh thu gói không đổi.

### Tài liệu
- `PROJECT_KNOWLEDGE_BASE.md`: mục Kho và Bán hàng mới, công thức tồn kho, trạng thái phiếu.
- Chép file kế hoạch này vào `.claude/plans/fitgym-sales.plan.md` trong repo để đối chiếu khi làm.

## Thứ tự làm
1. Application: hằng số, record, interface.
2. `WarehouseService` (bán, nhập/xuất, tồn kho) + `WarehouseFunctionalTests` (viết test trước).
3. `/Sales`: controller, view, `sales.js`.
4. Kho đơn giản: controller và view phiếu kho.
5. Báo cáo + Tổng quan + menu.
6. Contract test, `WebWorkflowTests`, tài liệu.

## Verification
```powershell
dotnet build FitGym.sln -p:RestoreFallbackFolders=""
dotnet run --project tests/FitGym.WarehouseFunctionalTests -p:RestoreFallbackFolders=""
dotnet run --project tests/FitGym.ReportsFunctionalTests -p:RestoreFallbackFolders=""
dotnet run --project tests/FitGym.WebWorkflowTests -p:RestoreFallbackFolders=""
Get-ChildItem tests\*-contract.ps1 | % { powershell -NoProfile -ExecutionPolicy Bypass -File $_.FullName }
```
Kiểm thử tay bằng playwright-cli (tài khoản `qa.manager`):
- Nhập 10 chai nước, tồn = 10.
- Bán 3 chai tiền mặt: tồn = 7, Tổng quan cộng doanh thu hàng.
- Bán 2 chai QR: tồn vẫn 7; xác nhận thì tồn = 5; thử bán QR rồi hủy, tồn không đổi.
- Xuất 1 chai "Hàng hỏng": tồn = 4; xuất 10 thì bị chặn.
- Báo cáo hiện doanh thu hàng và mặt hàng bán chạy.
- Bấm đúp "Thu tiền" chỉ ra 1 đơn.

## Ngoài phạm vi (bước sau)
Khuyến mãi (D2), bảo lưu (D3), tỷ lệ gia hạn trong báo cáo, in hóa đơn bán hàng, gắn đơn bán với hội viên.
