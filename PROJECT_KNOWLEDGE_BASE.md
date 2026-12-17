# TÀI LIỆU DỰ ÁN TOÀN DIỆN FIT_GYM (DÀNH CHO AI & NHÀ PHÁT TRIỂN)
> **Phiên bản tài liệu:** 1.0.0  
> **Ngày cập nhật:** 23/11/2026  
> **Mục đích:** Cung cấp toàn bộ bức tranh kiến trúc, cấu trúc source code, lược đồ cơ sở dữ liệu (schema & data), quy tắc nghiệp vụ cốt lõi (business rules), tiến độ thực tế (đã làm tới đâu, còn thiếu gì) để AI hoặc lập trình viên mới có thể đọc hiểu và tiếp tục phát triển dự án ngay lập tức mà không cần hỏi lại.

---

## MỤC LỤC
1. [Tổng quan dự án & Định vị sản phẩm](#1-tổng-quan-dự-án--định-vị-sản-phẩm)
2. [Ngăn xếp công nghệ & Môi trường triển khai](#2-ngăn-xếp-công-nghệ--môi-trường-triển-khai)
3. [Cấu trúc thư mục & Giải pháp (Solution Architecture)](#3-cấu-trúc-thư-mục--giải-pháp-solution-architecture)
4. [Lược đồ Cơ sở Dữ liệu Toàn diện (Database Schema & Real Data)](#4-lược-đồ-cơ-sở-dữ-liệu-toàn-diện-database-schema--real-data)
5. [Toàn bộ Quy tắc Nghiệp vụ & Ràng buộc Cốt lõi (Business Rules)](#5-toàn-bộ-quy-tắc-nghiệp-vụ--ràng-buộc-cốt-lõi-business-rules)
6. [Chi tiết từng Phân hệ Nghiệp vụ (Module Details)](#6-chi-tiết-từng-phân-hệ-nghiệp-vụ-module-details)
7. [Tiến độ Dự án: Đã làm gì, Đang ở đâu, Còn thiếu gì](#7-tiến-độ-dự-án-đã-làm-gì-đang-ở-đâu-còn-thiếu-gì)
8. [Hướng dẫn Khởi chạy & Kiểm thử (Run & Verification)](#8-hướng-dẫn-khởi-chạy--kiểm-thử-run--verification)

---

## 1. TỔNG QUAN DỰ ÁN & ĐỊNH VỊ SẢN PHẨM

### 1.1. Mục tiêu & Định vị
* **Tên sản phẩm:** `Fit_Gym` (hoặc tên đơn vị gym cụ thể khi được cấu hình, ví dụ: `Fit_Gym Q9`).
* **Đối tượng phục vụ:** Đơn vị phòng tập gym quy mô vừa và nhỏ tại Việt Nam.
* **Mô hình triển khai:** **Single-tenant / Isolated Installation**. Mỗi phòng gym khách hàng được cài đặt một phiên bản ứng dụng và một cơ sở dữ liệu SQL Server riêng biệt (không dùng chung cơ sở dữ liệu đa khách hàng SaaS).
* **Mô hình cơ sở:** Bắt đầu với **chính xác 1 cơ sở đầu tiên** cho mỗi đơn vị. Hệ thống hiện tại có cấu trúc bảng sẵn sàng nhưng **chưa hỗ trợ vận hành đa cơ sở** (chưa có phân quyền cơ sở 2, các bảng vận hành chưa gắn khóa ngoại đa cơ sở).

### 1.2. Hai kênh tương tác chính
1. **Kênh Quản trị & Vận hành (FitGym.Web):** Web app ASP.NET Core MVC dành cho Chủ phòng tập / Quản lý (`QuanLy`) và Nhân viên quầy lễ tân / kỹ thuật (`NhanVien`).
2. **Kênh Hội viên (fit_gym_mobile & FitGym.Api):** Ứng dụng di động Flutter dành riêng cho hội viên (`HoiVien`) kết nối qua RESTful Web API (ASP.NET Core Minimal API) để xem hồ sơ, gói tập, lịch sử check-in, gia hạn gói trực tuyến và lấy mã QR thanh toán.

---

## 2. NGĂN XẾP CÔNG NGHỆ & MÔI TRƯỜNG TRIỂN KHAI

* **Nền tảng Backend:** .NET 9.0 (C# 13).
  * Web MVC: ASP.NET Core 9 MVC, Razor Views, Bootstrap 5, Custom CSS/JS.
  * Web API: ASP.NET Core 9 Minimal API, Bearer Token Authentication (IdentityConstants.BearerScheme), CORS middleware.
  * ORM: Entity Framework Core 9.0 (`Microsoft.EntityFrameworkCore.SqlServer`).
  * Authentication & Authorization: ASP.NET Core Identity với Primary Key kiểu `int` (`IdentityUser<int>`, `IdentityRole<int>`).
  * Mã hóa QR: Thư viện `QRCoder` sinh ảnh QR PNG trực tiếp từ memory stream.
* **Cơ sở dữ liệu:** Microsoft SQL Server Express (`localhost\SQLEXPRESS`), tên database: `FitGymDev`. Chuỗi kết nối Windows Authentication (`Trusted_Connection=True;TrustServerCertificate=True`).
* **Nền tảng Mobile:** Flutter SDK 3.x (Dart 3.x).
  * Hỗ trợ nền tảng: Android, Web (Chrome), Windows Desktop.
  * State & Network: StatefulWidgets, `http` client, JSON serialization thuần không phụ thuộc bloc/provider phức tạp.
* **Hệ thống Test:** 
  * C# Functional/Rule Tests: `xUnit` / `NUnit` / Console Functional test suites (`FitGym.FunctionalTests`, `FitGym.ApiFunctionalTests`, `FitGym.EquipmentFunctionalTests`, `FitGym.OrganizationTests`, `FitGym.RegistrationRulesTests`, `FitGym.TrainingFunctionalTests`, `FitGym.WarehouseFunctionalTests`, `FitGym.WebWorkflowTests`).
  * PowerShell Integration/Contract Scripts: Bộ 15 script kiểm thử hợp đồng và smoke test không dùng giao diện (`tests/*.ps1`).
  * Node.js / Playwright / CJS Scripts: Browser automation / event smoke tests (`tests/*.cjs`, `tests/prototype/*.mjs`).

---

## 3. CẤU TRÚC THƯ MỤC & GIẢI PHÁP (SOLUTION ARCHITECTURE)

```
Fit_Gym/
├── FitGym.sln                          # Solution chính chứa 4 dự án backend + test projects
├── README.md                           # Tài liệu hướng dẫn chuẩn dự án
├── .config/
│   └── dotnet-tools.json               # Cấu hình dotnet-ef tool (v9.0.0)
│
├── src/                                # Mã nguồn Backend
│   ├── FitGym.Application/             # Lớp Ứng dụng & Nghiệp vụ thuần túy (Domain Entities & Interfaces)
│   │   ├── Common/                     # OperationResult<T> chuẩn hóa kết quả xử lý
│   │   ├── Features/                   # Hợp đồng nghiệp vụ (Interfaces & Records)
│   │   │   ├── CheckIns/               # ICheckInService, CheckInCandidate, CheckInResult
│   │   │   ├── Equipment/              # IEquipmentService, EquipmentSummary
│   │   │   ├── Members/                # IMemberService, MemberDetail
│   │   │   ├── Organization/           # IOrganizationService, OrganizationProfile
│   │   │   ├── Packages/               # IPackageService, PackageDetail
│   │   │   ├── Payments/               # IMembershipPaymentConfirmation, PaymentQrPayload
│   │   │   ├── Registrations/          # IRegistrationService, RegistrationTerms, RegistrationValidity
│   │   │   ├── Training/               # ITrainingFoundationService, MemberTrainingProfile
│   │   │   └── Warehouse/              # IWarehouseService, GoodsSummary, WarehouseStockItem
│   │   ├── Models/                     # 19 Entity POCO (GymEntities.cs) + 2 Entity Tổ chức (OrganizationEntities.cs)
│   │   └── Security/                   # FitGymRoles (QuanLy, NhanVien)
│   │
│   ├── FitGym.Infrastructure/          # Triển khai truy xuất dữ liệu & dịch vụ hạ tầng
│   │   ├── CustomerInstallation.cs     # Xác định Installation ID & Data Protection
│   │   ├── DependencyInjection.cs      # Đăng ký IoC Container cho DbContext & Services
│   │   ├── Features/                   # Triển khai cụ thể các Service truy vấn SQL Server
│   │   ├── Identity/                   # FitGymIdentityInitializer (tạo role & admin bootstrapper), AccountSession
│   │   └── Persistence/                # FitGymDbContext, Factory, Migrations
│   │
│   ├── FitGym.Api/                     # Web API cho Mobile và Cổng Check-in tự động (Port: 5202)
│   │   ├── Features/
│   │   │   ├── Gate/                   # Endpoint nhận diện khuôn mặt / mở cửa (/api/gate)
│   │   │   ├── Member/                 # Endpoint hội viên di động (/api/member, /api/auth)
│   │   │   └── Organization/           # Endpoint thông tin thương hiệu (/api/organization)
│   │   ├── appsettings.json
│   │   └── Program.cs                  # Cấu hình DI, Bearer Token, CORS, Route mapping
│   │
│   └── FitGym.Web/                     # Giao diện Web MVC cho Vận hành & Quản lý (Port: 5057 / 7295)
│       ├── Controllers/                # HomeController, AccountController
│       ├── Features/                   # Controller theo từng tính năng (Feature Folder)
│       │   ├── Accounts/               # Quản lý tài khoản nội bộ (Chỉ Quản lý)
│       │   ├── CheckIns/               # Check-in tại quầy, quét mã QR từ app, nhật ký lượt vào
│       │   ├── Equipment/              # Quản lý thiết bị & ghi nhận bảo trì
│       │   ├── Members/                # Hồ sơ hội viên & cấp tài khoản app
│       │   ├── Organization/           # Thiết lập đơn vị & cơ sở, tải Logo
│       │   ├── Packages/               # Danh mục gói tập
│       │   ├── Registrations/          # Đăng ký gói mới & Gia hạn gói
│       │   ├── Reports/                # Báo cáo doanh thu & vận hành (Chỉ Quản lý)
│       │   ├── Shared/                 # CurrentEmployeeService, VndMoney format
│       │   ├── Training/               # Hồ sơ thể lực & danh mục bài tập
│       │   └── Warehouse/              # Danh mục hàng hóa & Phiếu nhập/xuất kho
│       ├── Views/                      # Razor Views tương ứng với từng Feature
│       ├── wwwroot/                    # File tĩnh CSS, JavaScript, Vendor libraries
│       └── Program.cs                  # Cookie Auth, SecurityStamp Validator, Routing
│
├── mobile/fit_gym_mobile/              # Ứng dụng di động Flutter cho Hội viên
│   ├── lib/
│   │   ├── main.dart                   # Điểm khởi chạy Flutter
│   │   ├── app.dart                    # Cấu hình MaterialApp, Theme & Router
│   │   ├── core/
│   │   │   ├── network/api_client.dart # HTTP Client gọi FitGym.Api, xử lý Bearer Token
│   │   │   └── theme/app_theme.dart    # Màu sắc, Typography, Shape chuẩn FitGym
│   │   └── features/
│   │       ├── auth/                   # Màn hình đăng nhập hội viên
│   │       ├── home/                   # Dashboard: Gói tập hiện tại, Thanh toán, Lượt vào, Hồ sơ
│   │       ├── member/                 # Models, Màn hình gia hạn gói (RenewalPage)
│   │       └── organization/           # Thương hiệu phòng tập (OrganizationBrand)
│   └── pubspec.yaml
│
└── tests/                              # Bộ kiểm thử hợp đồng và kiểm thử chức năng
    ├── *.ps1                           # 15 Script PowerShell kiểm tra mọi khía cạnh hệ thống
    ├── FitGym.*FunctionalTests/        # Các dự án kiểm thử .NET C#
    └── prototype/                      # Các kịch bản kiểm thử giao diện bằng Node.js / Puppeteer
```

---

## 4. LƯỢC ĐỒ CƠ SỞ DỮ LIỆU TOÀN DIỆN (DATABASE SCHEMA & REAL DATA)

Database gồm **21 bảng dữ liệu nghiệp vụ** và **các bảng chuẩn của ASP.NET Core Identity**.

### 4.1. Lược đồ các Bảng (Table Schema & Constraints)

```mermaid
erDiagram
    DON_VI_SU_DUNG ||--o{ CO_SO : "thuoc"
    AspNetUsers ||--o| NHAN_VIEN : "la"
    AspNetUsers ||--o| HOI_VIEN : "la"
    HOI_VIEN ||--o{ DANG_KY_GOI_TAP : "dang ky"
    GOI_TAP ||--o{ DANG_KY_GOI_TAP : "ap dung"
    NHAN_VIEN ||--o{ DANG_KY_GOI_TAP : "lap boi"
    DANG_KY_GOI_TAP ||--o{ DANG_KY_GOI_TAP : "gia han tu (MaDangKyGoc)"
    DANG_KY_GOI_TAP ||--o{ THANH_TOAN : "thu tien"
    DANG_KY_GOI_TAP ||--o{ LICH_SU_CHECKIN : "check-in"
    HOI_VIEN ||--o| DU_LIEU_KHUON_MAT : "co"
    HOI_VIEN ||--o{ DONG_Y_SINH_TRAC_HOC : "ky dong y"
    HOI_VIEN ||--o| HO_SO_TAP_LUYEN : "lap ho so"
    HOI_VIEN ||--o{ KE_HOACH_TAP_LUYEN : "theo ke hoach"
    KE_HOACH_TAP_LUYEN ||--o{ CHI_TIET_KE_HOACH : "gom"
    BAI_TAP ||--o{ CHI_TIET_KE_HOACH : "tap bai"
    KE_HOACH_TAP_LUYEN ||--o{ BUOI_TAP : "dien ra"
    BUOI_TAP ||--o{ KET_QUA_PHAN_TICH_AI : "danh gia"
    BAI_TAP ||--o{ KET_QUA_PHAN_TICH_AI : "cua bai"
    THIET_BI ||--o{ LICH_SU_BAO_TRI : "bao tri"
    NHAN_VIEN ||--o{ LICH_SU_BAO_TRI : "thuc hien"
    NHAN_VIEN ||--o{ PHIEU_NHAP_XUAT_KHO : "lap phieu"
    NHAN_VIEN ||--o{ PHIEU_NHAP_XUAT_KHO : "xac nhan"
    PHIEU_NHAP_XUAT_KHO ||--o{ CHI_TIET_PHIEU_KHO : "gom"
    HANG_HOA ||--o{ CHI_TIET_PHIEU_KHO : "xuat nhap"
    PHIEU_NHAP_XUAT_KHO ||--o{ THANH_TOAN : "thanh toan hang"
```

#### Chi tiết từng Bảng:
1. **`DON_VI_SU_DUNG`**: Thông tin đơn vị gym cài đặt hệ thống.
   * Cột: `MaDonVi` (PK, int, value=1), `TenDonVi` (nvarchar 200), `SoDienThoai` (nvarchar 30), `Email` (nvarchar 256), `Logo` (varbinary(max)), `LogoContentType` (nvarchar 32).
   * Ràng buộc: `CK_DON_VI_SINGLE_INSTALL`: `[MaDonVi] = 1` (Bảo đảm chỉ 1 bản ghi duy nhất cho mỗi instance).
2. **`CO_SO`**: Cơ sở vật chất đầu tiên của phòng gym.
   * Cột: `MaCoSo` (PK, Identity int), `MaDonVi` (FK -> `DON_VI_SU_DUNG`, int=1), `TenCoSo` (nvarchar 200), `DiaChi` (nvarchar 500).
   * Unique Index: `(MaDonVi, TenCoSo)`.
3. **`AspNetUsers` / `AspNetRoles` / `AspNetUserRoles`**: Bảng chuẩn ASP.NET Core Identity.
   * Bổ sung cột: `TrangThai` (nvarchar 256, giá trị: `HoatDong`, `Khoa`).
4. **`NHAN_VIEN`**: Hồ sơ nhân viên vận hành.
   * Cột: `MaNhanVien` (PK, int), `MaTaiKhoan` (FK -> `AspNetUsers.Id`, Unique 1-1), `HoTen`, `ChucVu`, `NgayVaoLam` (datetime2), `TrangThai` (`HoatDong`, `Khoa`).
5. **`HOI_VIEN`**: Hồ sơ khách hàng / hội viên gym.
   * Cột: `MaHoiVien` (PK, int), `MaTaiKhoan` (FK -> `AspNetUsers.Id`, Nullable 1-1), `HoTen`, `NgaySinh`, `GioiTinh`, `DiaChi`, `SoDienThoai` (bắt buộc), `NgayThamGia`, `TrangThai` (`HoatDong`, `Khoa`).
6. **`GOI_TAP`**: Danh mục các gói tập luyện.
   * Cột: `MaGoiTap` (PK, int), `TenGoi`, `ThoiHanThang` (int), `GiaTien` (decimal 18,2), `MoTa` (nvarchar 2000), `TrangThai` (`HoatDong`, `NgungHoatDong`).
   * Ràng buộc: `CK_GOI_TAP_ThoiHan`: `[ThoiHanThang] > 0`, `CK_GOI_TAP_Gia`: `[GiaTien] >= 0`.
7. **`DANG_KY_GOI_TAP`**: Đăng ký gói tập hoặc gia hạn.
   * Cột: `MaDangKy` (PK, int), `MaDangKyGoc` (FK tự tham chiếu -> `DANG_KY_GOI_TAP`, lưu gói trước khi gia hạn), `MaHoiVien` (FK), `MaGoiTap` (FK), `MaNhanVien` (FK, null nếu gia hạn online), `NgayBatDau`, `NgayKetThuc`, `TongTien`, `TrangThai` (`HieuLuc`, `ChoThanhToan`, `DaHuy`).
   * Ràng buộc: `CK_DANG_KY_ThoiHan`: `[NgayKetThuc] > [NgayBatDau]`, `CK_DANG_KY_TongTien`: `[TongTien] >= 0`.
8. **`THANH_TOAN`**: Hóa đơn giao dịch thanh toán.
   * Cột: `MaThanhToan` (PK, int), `MaDangKy` (FK, Nullable), `MaPhieuKho` (FK, Nullable), `MaNhanVien` (FK, Nullable), `SoTien`, `NgayThanhToan` (UTC), `PhuongThuc` (`TienMat`, `QR`), `TrangThai` (`ThanhCong`, `ChoThanhToan`, `ThatBai`), `MaYeuCau` (nvarchar 64, Unique Index chống submit trùng).
   * Ràng buộc: `CK_THANH_TOAN_Nguon`: Chỉ được gắn với `MaDangKy` HOẶC `MaPhieuKho`, không đồng thời cả hai hoặc trống cả hai.
9. **`LICH_SU_CHECKIN`**: Lịch sử ra vào phòng gym.
   * Cột: `MaCheckIn` (PK, int), `MaSuKien` (nvarchar 64, Unique Filtered Index chống replay), `MaDangKy` (FK), `ThoiGianVao` (datetime2), `PhuongThuc` (`ThuCong`, `KhuonMat`), `TrangThai` (`ThanhCong`, `NhanDienThatBai`).
10. **`DONG_Y_SINH_TRAC_HOC`**: Bản ghi đồng thuận thu thập dữ liệu sinh trắc học.
    * Cột: `MaDongY` (PK, int), `MaHoiVien` (FK), `NgayDongY` (UTC), `NgayRutLai` (UTC, null nếu đang có hiệu lực), `PhienBanNoiDung`.
    * Unique Index: `MaHoiVien` với điều kiện `[NgayRutLai] IS NULL`.
11. **`DU_LIEU_KHUON_MAT`**: Vector đặc trưng khuôn mặt (1-1 với Hội viên).
    * Cột: `MaDuLieuMat` (PK, int), `MaHoiVien` (FK, Unique), `VectorKhuonMat` (varbinary(max)), `PhienBanMoHinh`, `NgayTao`, `DangHoatDong` (bit). *Quy định bảo mật: DTO của API không bao giờ được trả về vector này*.
12. **`HANG_HOA`**: Sản phẩm bán kèm tại quầy (nước uống, thực phẩm chức năng).
    * Cột: `MaHangHoa` (PK, int), `TenHang`, `DonViTinh`, `GiaBan`, `TrangThai` (`HoatDong`, `NgungHoatDong`).
13. **`PHIEU_NHAP_XUAT_KHO`**: Quản lý xuất nhập vật tư/hàng hóa.
    * Cột: `MaPhieu` (PK, int), `MaNhanVien` (FK), `LoaiPhieu` (`Nhap`, `Xuat`), `NgayLap`, `TrangThai` (`Nhap`, `DangXacNhan`, `DaXacNhan`), `NgayXacNhan`, `MaNguoiXacNhan` (FK), `GhiChu`.
14. **`CHI_TIET_PHIEU_KHO`**: Dòng hàng trong phiếu kho.
    * Cột: `MaChiTiet` (PK, int), `MaPhieu` (FK), `MaHangHoa` (FK), `SoLuong` (> 0), `DonGia` (>= 0).
15. **`THIET_BI`**: Máy móc, dụng cụ tập luyện.
    * Cột: `MaThietBi` (PK, int), `TenThietBi`, `PhanLoai`, `NgayMua`, `TrangThai` (`HoatDong`, `BaoTri`, `Hong`).
16. **`LICH_SU_BAO_TRI`**: Lịch sử sửa chữa, bảo dưỡng thiết bị.
    * Cột: `MaBaoTri` (PK, int), `MaThietBi` (FK), `MaNhanVien` (FK), `NgayBaoTri`, `MoTa`, `ChiPhi` (>= 0).
17. **`HO_SO_TAP_LUYEN`**: Hồ sơ thể trạng, mục tiêu của hội viên.
    * Cột: `MaHoSo` (PK, int), `MaHoiVien` (FK, Unique 1-1), `MucTieu`, `TrinhDo`, `SoNgayTuan` (1-7), `SoPhutBuoi` (> 0), `DieuKienTap`, `NoiTap`, `DungCu` (mã dụng cụ cách nhau dấu phẩy; chuỗi rỗng = chỉ tập tay không; null = không lọc), `NhomCoUuTien` (nhóm cơ cách nhau dấu phẩy), `CanNangMucTieuKg` (decimal 5,1).
18. **`BAI_TAP`**: Thư viện bài tập gym.
    * Cột: `MaBaiTap` (PK, int), `TenBaiTap`, `NhomCoChinh` (1 trong 10 nhóm cố định `MuscleGroups.All`), `MoTa`, `LinkVideo`, `HoTroAI` (bit), `LoaiDoLuong` (`SoLan` | `ThoiGian`, CHECK), `CoTa` (bit), `DungCu` (mã: Dumbbell, Barbell, Machine, Cable, PullUpBar; null = tay không), `LaBaiChinh` (bit, bài nhiều khớp xếp trước).
19. **`KE_HOACH_TAP_LUYEN`**: Giáo án tập luyện theo giai đoạn.
    * Cột: `MaKeHoach` (PK, int), `MaHoiVien` (FK), `TenKeHoach`, `NgayBatDau`, `NgayKetThuc`, `TrangThai`.
20. **`CHI_TIET_KE_HOACH`**: Lịch tập từng ngày trong tuần.
    * Cột: `MaChiTietKeHoach` (PK, int), `MaKeHoach` (FK), `MaBaiTap` (FK), `ThuTrongTuan` (1-7), `ThuTu`, `SoHiep`, `SoLan`, `NghiGiay`, `ThoiGianGiay` (null; bài tính giờ giữ `SoLan = 1` và ghi số giây ở đây).
21. **`BUOI_TAP`**: Lịch sử thực hiện buổi tập.
    * Cột: `MaBuoiTap` (PK, int), `MaKeHoach` (FK), `NgayTap`, `ThoiLuongPhut`, `TrangThai`, `GhiChu`.
22. **`KET_QUA_PHAN_TICH_AI`**: Dữ liệu chấm điểm động tác tập bằng AI.
    * Cột: `MaPhanTich` (PK, int), `MaBuoiTap` (FK), `MaBaiTap` (FK), `SoLanDemDuoc` (>= 0), `NhanXet`, `DoTinCay` (decimal 5,4 từ 0 đến 1), `NgayPhanTich`, `PhienBanMoHinh`.
23. **`CHI_TIET_BUOI_TAP`** (migration `OverhaulWorkoutLogging`): Từng hiệp hội viên ghi trong buổi tập.
    * Cột: `MaChiTietBuoiTap` (PK), `MaBuoiTap` (FK), `MaBaiTap` (FK), `HiepSo` (> 0), `SoLan` (null), `ThoiGianGiay` (null), `KhoiLuongKg` (decimal 6,2, null), `ThoiDiem` (UTC).
    * CHECK: đúng một trong `SoLan`, `ThoiGianGiay` có giá trị; các số không âm. UNIQUE (`MaBuoiTap`, `MaBaiTap`, `HiepSo`).
24. **`CHI_SO_CO_THE`** (migration `OverhaulWorkoutLogging`, chưa có màn hình): Chiều cao, cân nặng theo ngày đo.
    * Cột: `MaChiSo` (PK), `MaHoiVien` (FK), `NgayDo`, `ChieuCaoCm` (50–250), `CanNangKg` (20–300). UNIQUE (`MaHoiVien`, `NgayDo`).

---

### 4.2. Dữ liệu Thực tế Hiện có trong Database (`FitGymDev`)

| Bảng | Số bản ghi | Nội dung mẫu tiêu biểu |
| :--- | :--- | :--- |
| `DON_VI_SU_DUNG` | 1 | `MaDonVi: 1`, `TenDonVi: Fit_Gym Q9`, `SDT` và `Email` liên hệ của đơn vị (không ghi vào tài liệu) |
| `CO_SO` | 1 | `MaCoSo: 5`, `TenCoSo: Fit_Gym Q9`, `DiaChi: 129 Tây Hòa` |
| `AspNetUsers` | 4 | `admin` (Id 26, QuanLy), `Fit_Gym1` (Id 195, NhanVien), `Fit_Gym2` (Id 196, NhanVien), `Duy` (Id 262, HoiVien) |
| `NHAN_VIEN` | 3 | `MaNV 80`: Nguyễn Vũ Duy (Quản lý), `MaNV 120`: Nguyen Van A, `MaNV 121`: Nguyễn Văn B |
| `HOI_VIEN` | 21 | `MaHV 93`: Nguyễn Vũ Duy (Đã có tài khoản app `Duy`), `MaHV 161`, `162`, `207`... (nhập từ mẫu tuần 6) |
| `GOI_TAP` | 2 | `Gói 1 tháng` (300.000 VNĐ, 1 tháng), `Gói 3 tháng` (850.000 VNĐ, 3 tháng) |
| `DANG_KY_GOI_TAP`| 22 | 21 gói trạng thái `HieuLuc` (đã thanh toán), 1 gói trạng thái `ChoThanhToan` (MaDangKy 106) |
| `THANH_TOAN` | 22 | 21 giao dịch `TienMat`/`ThanhCong`, 1 giao dịch `QR`/`ChoThanhToan` (MaTT 106, 300.000 VNĐ) |
| `THIET_BI` | 2 | `Chest Press Machine` (Ngực & vai), `Shoulder Press Machine` (Ngực & vai) |
| `LICH_SU_BAO_TRI`| 3 | Sửa ghế ngồi (10.000đ), Sửa tạ (5.000đ), Sửa dây cáp (5.000.000đ) |
| `HANG_HOA` | 10 | Trứng luộc (5.000đ), Nước suối 500ml (10.000đ), Sữa protein (28.000đ), Chuối chín, Yến mạch... |
| `PHIEU_NHAP_XUAT_KHO` | 1 | Phiếu Nhập kho số 4 (`LoaiPhieu: Nhap`, `TrangThai: DaXacNhan`, nội dung: "Nhập 10 vỉ trứng gà") |
| `CHI_TIET_PHIEU_KHO` | 1 | Mã hàng 2 (Trứng luộc), Số lượng: 100 quả, Đơn giá: 5.000đ |
| `DONG_Y_SINH_TRAC_HOC` | 19 | 19 bản ghi đồng ý thu thập dữ liệu khuôn mặt |
| `DU_LIEU_KHUON_MAT` | 17 | 17 bản ghi vector khuôn mặt giả lập (chưa kết nối camera thật) |
| `LICH_SU_CHECKIN`| 0 | Đã có sẵn cấu trúc, chờ thao tác check-in thực tế |
| `HO_SO_TAP_LUYEN` ... | 0 | Đã hoàn thành bảng & code logic cơ bản (Foundation), chưa nhập dữ liệu bài tập / kế hoạch |

---

## 5. TOÀN BỘ QUY TẮC NGHIỆP VỤ & RÀNG BUỘC CỐT LÕI (BUSINESS RULES)

### 5.1. Phân quyền & Quản lý Tài khoản (Security & Role Rules)
1. **Phân định rõ ranh giới Web và Mobile:**
   * Cổng Web (`/Account/Login`): Chỉ chấp nhận tài khoản có vai trò `QuanLy` hoặc `NhanVien`. Tài khoản `HoiVien` cố tình đăng nhập Web sẽ bị từ chối với thông báo: *"Cổng Web chỉ dành cho nhân viên và quản lý. Hội viên vui lòng sử dụng ứng dụng"*.
   * Cổng Mobile (`/api/auth/login`): Dành cho `HoiVien`. User phải liên kết với một bản ghi `HOI_VIEN` trong DB (`MaTaiKhoan` khớp `AspNetUsers.Id`).
2. **Khớp vai trò tại trang Đăng nhập Web:**
   * Giao diện đăng nhập bắt buộc người dùng chọn Tab vai trò (**Nhân viên** hoặc **Quản lý**). Backend đối chiếu vai trò thật trong DB với tab được chọn. Nếu sai vai trò, đăng nhập bị từ chối.
3. **Hiệu lực phiên làm việc & SecurityStamp:**
   * Cả Web Cookie và Bearer Token API đều kiểm tra `SecurityStampValidator` và trạng thái `TrangThai == "HoatDong"`. Nếu tài khoản bị Khóa, hoặc bị Quản lý đổi quyền / đổi mật khẩu, phiên đăng nhập hiện tại lập tức bị hủy bỏ (Unauthorized).
4. **Cấp tài khoản App cho Hội viên:**
   * Chỉ được cấp tài khoản cho hội viên đang hoạt động (`TrangThai == "HoatDong"`).
   * Mỗi hội viên chỉ có tối đa 1 tài khoản app (`MaTaiKhoan` duy nhất).
   * Tên đăng nhập từ 3 đến 100 ký tự, chỉ gồm chữ cái không dấu, chữ số, dấu chấm `.`, gạch dưới `_`, gạch ngang `-`.
   * Tài khoản hội viên **tuyệt đối không được gán bất kỳ vai trò nội bộ nào** (`Roles` rỗng). Chỉ Quản lý mới có quyền đặt lại mật khẩu cho tài khoản hội viên.

5. **Menu theo vai trò:** Nhân viên vào thẳng trang Check-in và chỉ thấy việc quầy (check-in, đăng ký, bán hàng, chốt ca, hội viên, sổ thu, thiết bị). Quản lý vào trang Tổng quan và thấy thêm danh mục, kho, bảo lưu, báo cáo, tài khoản, nhật ký. Controller kiểm tra quyền tương ứng, không chỉ ẩn menu.

### 5.2. Đơn vị & Cơ sở (Organization Rules)
1. **Mỗi instance chỉ có 1 Đơn vị duy nhất:** Ràng buộc DB khóa chặt `MaDonVi = 1`.
2. **Cơ sở đầu tiên:** Phải được Quản lý thiết lập tại màn hình `/Organization`. Không tự động tạo cơ sở giả, không cho phép mở cơ sở thứ 2 khi chưa có bản nâng cấp tính năng đa chi nhánh.
3. **Logo đơn vị:** File ảnh định dạng JPEG/PNG, dung lượng tối đa **512 KiB**. Logo được lưu dạng `varbinary` trong DB để đảm bảo tính độc lập khi triển khai instance. Cả Web và Mobile cùng tải Logo từ endpoint chung.

### 5.3. Gói tập, Đăng ký & Gia hạn (Package & Registration Rules)
1. **Tính ngày kết thúc (`RegistrationTerms`):**
   * Ngày kết thúc (tính cả ngày đó) = **ngày trước ngày cùng số của tháng sau** (`start.AddMonths(n) - 1 ngày`). Nếu tháng đích không có ngày đó thì kết thúc vào ngày cuối tháng đích.
   * Ví dụ: Bắt đầu `20/11/2026`, gói 1 tháng -> Kết thúc `19/12/2026`; bắt đầu `31/01`, gói 1 tháng -> kết thúc `28/02` (hoặc `29/02`).
   * **Hồ sơ chỉ có khi đã trả tiền gói.** Không còn trang "Thêm hội viên" riêng: khách mới được nhập ngay trong "Đăng ký tại quầy" (lựa chọn "Khách mới"). Trả tiền mặt thì hồ sơ thành hội viên ngay. Trả QR thì hồ sơ là **hồ sơ tạm**, ẩn khỏi danh sách/tìm kiếm Hội viên, ô check-in và cấp tài khoản app, cho tới khi xác nhận đã nhận tiền. Hủy yêu cầu QR của khách mới (nhân viên hoặc quản lý) xóa luôn hồ sơ tạm; yêu cầu QR từ trước hôm nay (giờ Việt Nam) mà chưa trả thì hồ sơ tạm tự bị xóa khi mở trang Hội viên, Đăng ký hoặc Check-in. Hủy yêu cầu chờ của hội viên cũ vẫn chỉ quản lý làm được.
   * Chỉ có 4 gói cố định: **1, 3, 12 tháng** và **Vé ngày** (`ThoiHanNgay = 1`, 30.000đ, không cần hồ sơ hội viên, ghi vào hội viên hệ thống "Khách vãng lai" `LaHeThong = 1`). Quản lý chỉ sửa được giá; thời hạn của gói đã bán bị khóa.
   * **Khuyến mãi** (`KHUYEN_MAI`): giảm theo %, áp cho gói trong khoảng ngày hiệu lực; nhiều khuyến mãi cùng lúc thì lấy mức cao nhất, làm tròn đến đồng. Đăng ký lưu `GiaGoc` và `MaKhuyenMai`.
   * **Bảo lưu** (`BAO_LUU`): nhân viên gửi yêu cầu, quản lý duyệt/từ chối. Gói 3 tháng tối đa 7 ngày, gói 12 tháng tối đa 30 ngày, gói 1 tháng và vé ngày không được bảo lưu. Khi duyệt, ngày kết thúc lùi thêm số ngày bảo lưu; trong thời gian bảo lưu hội viên không check-in được.
2. **Quy tắc ngày bắt đầu khi Đăng ký mới:** Ngày bắt đầu không thể ở quá khứ (`>= Today`).
3. **Quy tắc Gia hạn gói (`Renewal`):**
   * Chỉ được gia hạn từ gói tập đã thanh toán thành công (`PaymentStatuses.Succeeded`) và đang có hiệu lực.
   * **Nối tiếp thời hạn:** Nếu gói cũ còn hạn (ngày kết thúc `>= Today`), ngày bắt đầu của gói gia hạn sẽ là **`Ngày kết thúc của gói cũ + 1 ngày`**. Nếu gói cũ đã hết hạn, ngày bắt đầu tính từ hôm nay (`Today`).
   * Không cho phép gia hạn nếu hội viên đang có một giao dịch khác ở trạng thái `ChoThanhToan` (tránh chồng chéo đơn hàng).
4. **Chống trùng lặp giao dịch (Idempotency Key):**
   * Khi gửi yêu cầu đăng ký/gia hạn, client gửi kèm một mã `SubmissionKey` (Web: 64 hex characters) hoặc `RequestKey` (Mobile: 32 hex characters).
   * Backend dùng transaction cô lập mức `Serializable` và lock dòng `WITH (UPDLOCK, HOLDLOCK)` trên cột `MaYeuCau` của bảng `THANH_TOAN`. Nếu bấm đúp hoặc gửi đồng thời, hệ thống trả về kết quả của giao dịch đã ghi nhận mà không tạo thêm dòng mới.

### 5.4. Thanh toán (Payment Rules)
1. **Phương thức Tiền mặt (`TienMat`):**
   * Được lập tại quầy bởi Nhân viên.
   * Khi lập xong, giao dịch chuyển ngay sang `ThanhCong` (`Succeeded`), và đăng ký gói lập tức chuyển sang `HieuLuc` (`Active`).
2. **Phương thức QR Code (`QR`):**
   * Khi lập tại quầy hoặc tạo gia hạn từ app Mobile, giao dịch có trạng thái ban đầu là `ChoThanhToan` (`Pending`). Gói tập ở trạng thái `ChoThanhToan` (`PendingPayment`).
   * Nội dung chuỗi payload QR: `PaymentQrPayload.Format(paymentId, amount, requestCode)` sinh ra chuỗi định dạng:  
     `FIT_GYM|TT-{paymentId:D6}|{amount:F2}|{requestCode}`
   * **Xác nhận thanh toán QR:** Hiện tại hệ thống **chưa tích hợp webhook tự động thu tiền của ngân hàng**. Nhân viên/Quản lý mở đăng ký đang chờ (`/Registrations?status=ChoThanhToan`) và bấm **"Xác nhận đã nhận tiền"** để hoàn tất giao dịch. Khi đó trạng thái mới chuyển sang `ThanhCong`, gói tập mới kích hoạt thành `HieuLuc`.
3. **Báo cáo Doanh thu (`/Reports`):**
   * Chỉ tính các giao dịch có trạng thái `ThanhCong` (`Succeeded`). Các yêu cầu QR đang chờ (`ChoThanhToan`) được đếm riêng, không cộng vào tổng doanh thu.
   * Doanh thu tách theo nguồn: Gói tập, Vé ngày, Bán hàng. Có thêm lượt vào theo giờ (24 khung) và **tỉ lệ gia hạn**: trong các gói tháng đã thanh toán hết hạn trong kỳ, bao nhiêu gói có đăng ký mới bắt đầu không quá 7 ngày sau ngày hết hạn.
   * Xuất CSV: ô bắt đầu bằng `= + - @`, tab hoặc CR được thêm dấu `'` để Excel không chạy như công thức.
4. **Xác nhận QR:** không còn trang Sổ thu riêng. QR của gói tập và vé ngày được xác nhận ngay trên trang chi tiết đăng ký (`/Registrations/Details/{id}`: mã QR, tick "đã thấy tiền về", nút xác nhận); tab "Chờ thanh toán" ở `/Registrations` liệt kê các khoản đang chờ. QR của đơn bán hàng xác nhận ở `/Sales/Details/{id}`. Lịch sử tiền: nhân viên xem ở Chốt ca, quản lý xem ở Báo cáo.
5. **Chốt ca (`/Shifts`):** mỗi nhân viên chốt phần tiền mình thu từ lần chốt trước (hoặc từ 00:00 giờ Việt Nam). Nhập tiền mặt đếm được, hệ thống ghi chênh lệch. Không có bước "mở ca".
6. **Nhật ký thao tác (`/AuditLog`, chỉ Quản lý):** ghi mỗi thao tác tiền và tài khoản (bán hàng, xác nhận/hủy, đăng ký, gia hạn, sửa giá, khuyến mãi, phiếu kho, tài khoản, đặt lại mật khẩu, chốt ca, bảo lưu).
7. **Đổi mật khẩu bắt buộc:** khi Quản lý đặt lại mật khẩu, tài khoản bị đánh dấu `PhaiDoiMatKhau`; mọi trang chuyển về màn đổi mật khẩu đến khi đổi sang mật khẩu khác mật khẩu tạm.
   * Chuyển đổi múi giờ: Báo cáo hiển thị theo ngày dân dụng Việt Nam (UTC+7), trong khi DB lưu chuẩn UTC.

### 5.5. Check-in & Kiểm soát Lượt vào (Check-in Rules)
1. **Điều kiện Check-in thành công:**
   * Hội viên phải đang hoạt động (`HOI_VIEN.TrangThai == "HoatDong"`).
   * Gói tập phải đang có hiệu lực (`DANG_KY_GOI_TAP.TrangThai == "HieuLuc"`).
   * Gói tập đã được thanh toán thành công.
   * Ngày check-in phải nằm trong khoảng: `NgayBatDau <= Today <= NgayKetThuc`.
   * Không đang trong thời gian bảo lưu đã duyệt; đăng ký vé ngày của "Khách vãng lai" không dùng để check-in theo hội viên.
   * Vé ngày chỉ bán ở trang Check-in (không còn ở trang Bán hàng).
   * Ô check-in duy nhất nhận số điện thoại, tên hoặc mã QR; nếu hội viên có nhiều gói thì chọn gói đầu tiên dùng được và không bị bảo lưu.
2. **Check-in Thủ công tại Quầy (`ThuCong`):** Nhân viên chọn hội viên đủ điều kiện và bắt buộc phải chọn lý do hỗ trợ (ví dụ: quên thẻ, nhận diện khuôn mặt lỗi...).
3. **Quy tắc Nhận diện Khuôn mặt & Khóa 3 lần (`KhuonMat`):**
   * Yêu cầu bắt buộc: Hội viên phải có bản ghi đồng ý sinh trắc học còn hiệu lực (`DONG_Y_SINH_TRAC_HOC.NgayRutLai IS NULL`) và có dữ liệu khuôn mặt đang hoạt động (`DU_LIEU_KHUON_MAT.DangHoatDong == 1`).
   * **Quy tắc 3 lần thất bại trong 5 phút:** Nếu nhận diện thất bại 3 lần liên tiếp trong cửa sổ 5 phút, hệ thống sẽ chặn nhận diện tiếp và yêu cầu: *"Đã thử nhận diện 3 lần. Vui lòng liên hệ nhân viên để được hỗ trợ; người tiếp theo có thể sử dụng máy check-in"*.
4. **Cổng kiểm soát mở cửa (Gate API):**
   * Endpoint `/api/gate/access` và `/api/gate/entry` yêu cầu Header bí mật `X-FitGym-Gate-Key` dài tối thiểu 32 ký tự.
   * Quy trình 2 bước an toàn:
     * Bước 1 (`/access`): Đánh giá điều kiện, nếu hợp lệ cấp một vé điện tử mã hóa `EntryPermit` có thời hạn 2 phút (bằng `IDataProtectionProvider`).
     * Bước 2 (`/entry`): Thiết bị mở cửa giải mã `EntryPermit`, đối chiếu `RegistrationId` và ghi nhận lịch sử vào phòng kèm mã `EventId` duy nhất (chống mở cửa lặp lại).

### 5.5b. Tổng quan (Dashboard, chỉ Quản lý)
* Chọn **Tuần** (thứ 2 → chủ nhật) hoặc **Tháng** (tháng dương lịch), lùi/tiến từng kỳ bằng ‹ ›.
* Biểu đồ đặt từng ngày kỳ này (màu nhấn) cạnh ngày tương ứng kỳ trước (xám), chuyển giữa **Lượt vào** và **Doanh thu** (gói, vé ngày và bán hàng).
* Thẻ Lượt vào / Doanh thu / Đăng ký mới là tổng của kỳ, kèm % so với cùng số ngày đã qua của kỳ trước; thẻ "QR chờ xác nhận" là số hiện tại.
* Các trang không còn dòng chú thích nhỏ dưới tiêu đề.

### 5.6. Quản lý Kho & Vật tư (Warehouse Rules)
1. **Tính tồn kho động:** Không lưu cột tồn kho cứng trên bảng `HANG_HOA`. Tồn kho được tính toán thời gian thực theo công thức:  
   $$\text{Tồn kho} = \sum(\text{Số lượng Phiếu Nhập Đã xác nhận}) - \sum(\text{Số lượng Phiếu Xuất Đã xác nhận})$$
2. **Loại phiếu:** `Nhap` (nhập hàng), `Xuat` (xuất có lý do bắt buộc: hư hỏng, dùng nội bộ, kiểm kê...), `Ban` (đơn bán tại quầy). Tồn kho = nhập trừ mọi phiếu khác, chỉ tính phiếu `DaXacNhan`.
3. **Bán hàng tại quầy (`/Sales`):** tiền mặt thì xác nhận và trừ kho ngay; QR thì đơn ở `ChoThanhToan`, chỉ trừ kho khi nhân viên tick "đã nhận tiền". Chỉ Quản lý được hủy đơn đang chờ (`DaHuy`).
4. **Chặn Xuất âm & tranh chấp:** mọi ghi kho chạy trong giao dịch Serializable có khóa `sp_getapplock`; thiếu hàng thì từ chối với thông báo rõ ràng. Mã yêu cầu `MaYeuCau` chống bấm đúp; dùng lại mã với giỏ hàng khác bị từ chối.

### 5.7. Thiết bị & Bảo trì (Equipment Rules)
* Thiết bị có 3 trạng thái: `HoatDong` (Đang dùng), `DangBaoTri` (Bảo trì), `NgungSuDung` (Ngừng sử dụng).
* **Báo hỏng:** nhân viên quầy bấm "Báo hỏng" ở trang chi tiết thiết bị đang hoạt động: hệ thống ghi một dòng bảo trì "Báo hỏng: …" chi phí 0 và chuyển thiết bị sang `DangBaoTri`. Quản lý ghi tiếp chi phí sửa và đổi trạng thái.
* Ghi nhận lịch sử bảo trì yêu cầu: Ngày bảo trì không được ở tương lai (`<= Today`), chi phí `>= 0`, bắt buộc có mô tả lỗi/sửa chữa và nhân viên thực hiện.

### 5.8. Nền tảng Tập luyện & AI (Training & AI Rules)
* **Hồ sơ thể lực:** Mỗi hội viên có tối đa 1 hồ sơ thể lực (`HO_SO_TAP_LUYEN`). Số ngày tập mỗi tuần từ 1 đến 7 ngày, thời lượng mỗi buổi `> 0` phút.
* **Thư viện bài tập:** Tên bài tập duy nhất, nhóm cơ chính, cờ đánh dấu `HoTroAI` (bài tập có thể chấm điểm tư thế qua camera), link video chuẩn định dạng HTTP/HTTPS.
* **Đề xuất kế hoạch (cập nhật 17/12/2026, `PlanSuggestionRules.Build`):** lịch mẫu lưu trong SQL (`MAU_LICH_TAP`, `MAU_BUOI_TAP`, `MAU_BAI_TAP`, nạp bằng `database/FitGym_danh_muc.sql`, xem bằng `vw_LichMau`): 6 buổi Push/Pull/Legs ×2 (T2–T7), 5 buổi Push/Pull/Legs + Upper/Lower (T2, T3, T4, T6, T7), 4 buổi Upper A/Lower A/Upper B/Lower B (T2, T3, T5, T6), 3 buổi Push/Pull/Legs (T2, T4, T6), 2 buổi Toàn thân A/B (T2, T5), 1 buổi Toàn thân A (T4), 7 buổi tính như 6. Quy tắc theo mục tiêu lưu trong `MUC_TIEU_TAP` (khóa ngoại từ `HO_SO_TAP_LUYEN.MucTieu`): Tăng cơ Compound 6–8 / Isolation 10–12 rep, nghỉ 120/60 giây, 3 set, tối đa 8 bài, không cardio; Giảm mỡ 12–15 rep, nghỉ 45 giây, 3 set, tối đa 4 bài, cardio 40% buổi (ít nhất 20 phút); Duy trì sức khỏe 8–12 rep, nghỉ 90/60 giây, 2 set, tối đa 5 bài, cardio 30% (ít nhất 15 phút). Thời gian buổi ước tính = 5 phút khởi động + cardio + Σ set × (45 giây + nghỉ) (giả định, `PlanRuleSettings`). Một buổi bất kỳ vượt số phút thì cả tuần dùng 2 set; vẫn vượt thì bỏ bài Isolation cuối, rồi bài cuối. Compound xếp trước Isolation, nhóm cơ ưu tiên của hội viên (`NhomCoUuTien`) xếp trước và được giữ lại khi cắt bài. Kế hoạch thứ k (đếm kế hoạch đã áp dụng) đổi mỗi bài sang bài thứ k cùng nhóm cơ, cùng loại, không trùng trong buổi. Thiếu dụng cụ thì lấy bài cùng nhóm có dụng cụ, không có thì bỏ. Tên kế hoạch: "Kế hoạch {mục tiêu} · {TenLich}"; `KE_HOACH_TAP_LUYEN.MaMau` (khóa ngoại tới `MAU_LICH_TAP`, NULL với kế hoạch cũ) cho mỗi ngày tên buổi lấy từ `MAU_BUOI_TAP` (API `tenBuoi`, app hiện "Push · Ngực, Vai" ở đề xuất và "Thứ Hai, 21/12 · Push" ở Tập luyện). Lưu `CHI_TIET_KE_HOACH.SoLanToiDa` (khoảng rep) và `KE_HOACH_TAP_LUYEN.PhutCardioMoiBuoi`. API chi tiết bài tập trả `goiYMucTieu` (số hiệp, khoảng rep, nghỉ của 3 mục tiêu cho bài đó, lấy từ `MUC_TIEU_TAP`). API kế hoạch trả `soLanToiDa`, `phutCardioMoiBuoi`, `giamCanAnToan` (chỉ mục tiêu Giảm mỡ: 0,5–1 kg/tuần theo CDC, NHS; số tuần tới cân nặng mục tiêu từ cân nặng đo gần nhất). Căn cứ: WHO 2020 (150–300 phút cardio vừa/tuần, tập sức mạnh ≥ 2 ngày/tuần), ACSM 2009 giảm cân (> 250 phút/tuần), ACSM 2026 tập sức mạnh (≥ 10 set/nhóm cơ/tuần), CDC/NHS/NICE (0,5–1 kg/tuần). Chưa có huấn luyện viên xác nhận.
* **Dữ liệu mẫu 1 tháng:** `tools/FitGym.SampleData` (chỉ DB dev) tạo hội viên `hoivien_mau` với 2 kế hoạch 4 tuần, buổi đã tập, check-in, cân nặng; tạ tăng theo quy tắc 2-for-2. `WebSample.cs` trong cùng tool sinh thêm dữ liệu vận hành 62 ngày cho web quản lý (hội viên SĐT 0988..., thanh toán MAUWEB-, check-in, vé ngày, bán hàng, ca làm, bảo lưu, thiết bị) và xóa/tạo lại theo các dấu đó. Danh mục 17 bài thêm bằng migration `ExerciseCatalogData`; hướng dẫn có trích nguồn của 16 bài trong số đó ở migration `ExerciseGuideMore` (sinh bằng `build_migration.py --except`, Leg Extension có hướng dẫn riêng ở migration `ExerciseGuideLegExtension`, nguồn Motra). Hình 3D: `poseAt` nội suy bằng `blendPoses` theo đường minimum jerk (slerp hướng từng đoạn xương, tay/chân cố định giữ chỗ, không có khoảng đứng yên); `Pose.scapula` dịch vai theo bả vai; thân vẽ bằng bụng cơ (`bellyPoints`, `muscleBellyRadius`), cơ được tập màu đỏ và phồng theo mức co; `figure_real.dart` hiện người 3D thật (gói `three_js`, mô hình human-muscle-rig 1.0.0 bản nhẹ `assets/models/human-muscle-rig.lite.glb`, CC BY 4.0, cơ tô qua bảng màu `muscle_rig_cells.dart`) điều khiển xương theo cùng `Skeleton`, tay cầm dụng cụ khép ngón và xoay cẳng tay theo `Motion.supination`, tay chống sàn hoặc ghế (`plantedFingers`) úp lòng bàn tay xuống, dụng cụ đặt tại điểm lòng bàn tay của mô hình (Hammer Curl có chuyển động `hammerCurl` riêng, migration `ExerciseGuideHammerCurlGrip`), nút chuyển về sơ đồ cơ; chất lượng chuyển động do `test/exercise_motion_quality_test.dart` giữ.
* **Ghi buổi tập (`WorkoutLogService`):** hội viên chỉ ghi vào buổi của kế hoạch mình đang áp dụng hoặc đã kết thúc (không mở lại kế hoạch). Ghi lại cùng hiệp thì cập nhật, không tạo dòng mới. Chỉ ghi, xóa hiệp, kết thúc hoặc đánh dấu xong buổi có ngày trong 7 ngày gần nhất, tính theo giờ UTC+7, gồm hôm nay (`SessionWindow` trong `IWorkoutLogService.cs`). Buổi ngày tới hoặc đã quá 7 ngày → 400 với câu báo của `SessionWindow.ClosedMessage`. Bài `ThoiGian` phải ghi 1–3600 giây, bài `SoLan` phải ghi 1–500 lần, ghi sai → 400. Bài có tạ (`CoTa`) phải nhập kg (0 nếu không thêm tạ); bài không dùng tạ bỏ qua kg. Kết thúc buổi khi chưa ghi hiệp nào → 400 "Chưa ghi hiệp nào."; kết thúc lại buổi đã `HoanThanh` → 400 "Buổi tập này đã kết thúc." (giữ nguyên thời lượng; sửa hiệp sau đó vẫn lưu). Nếu hợp lệ thì buổi thành `HoanThanh`, `ThoiLuongPhut` = từ thời điểm sớm hơn giữa hiệp đầu tiên và lúc mở màn ghi đến lúc kết thúc (1–300 phút). Danh sách buổi trả `loggedSets` (số hiệp đã ghi); app coi buổi chưa xong mà `loggedSets > 0` là "đang dở". Tổng khối lượng = Σ kg × lần. Kỷ lục mới: mức tốt nhất của buổi (1RM ước tính theo Epley nếu có kg, số lần nếu tay không, số giây nếu tính giờ) vượt mọi hiệp trước đó của bài; lần đầu tập bài không tính kỷ lục. "Lần trước" = các hiệp của bài trong buổi gần nhất khác buổi hiện tại.
* **Bộ câu hỏi lần đầu (`OnboardingService`):** 12 câu; hội viên chưa có `HO_SO_TAP_LUYEN` phải làm sau khi đăng nhập. Giá trị cố định: giới tính Nam/Nữ/Khác; kinh nghiệm Mới bắt đầu/Trung bình/Nâng cao; mục tiêu Giảm mỡ/Tăng cơ/Duy trì sức khỏe (bảng `MUC_TIEU_TAP`; "Tăng sức bền" và "Duy trì thể lực" gộp vào "Duy trì sức khỏe" ngày 17/12/2026); nơi tập `PhongGym`/`TaiNha`; dụng cụ là mã trong `EquipmentCodes`; tối đa 3 nhóm cơ ưu tiên; tuổi 14–90.
* **TDEE (`Tdee.Estimate`):** Mifflin-St Jeor (nam: 10 × kg + 6,25 × cm − 5 × tuổi + 5; nữ: … − 161) nhân hệ số vận động theo số buổi/tuần: 1–2 → 1,375; 3–5 → 1,55; 6–7 → 1,725. Giới tính "Khác" hoặc thiếu dữ liệu thì không tính. Chỉ là ước tính tham khảo.
* **Check-in khuôn mặt (02/12/2026):** đồng ý sinh trắc học ghi khi hội viên đăng ký khuôn mặt trong app, quầy không hỏi nữa. Chỉ lưu vector 128 chiều, không lưu ảnh; xóa dữ liệu thì xóa vector và ghi `NgayRutLai`. Nhận dạng 1:N, ngưỡng cosine 0,363 trong `appsettings` (`Face:MatchThreshold`). Mô hình tải bằng `scripts/get-face-models.ps1`.
* **AI Squat (thử nghiệm, chạy trên máy hội viên):** đếm lần bằng ngưỡng trễ 160°/110°, 5 luật SQ-DEPTH, SQ-TORSO, SQ-HEEL, SQ-TEMPO, SQ-FATIGUE với ngưỡng trong `assets/ai/squat_rules.json` (chưa được huấn luyện viên xác nhận). Không gửi hình; máy chủ chỉ nhận bản tóm tắt. Đồng ý dùng camera chỉ lưu trên máy. Chi tiết: `docs/AI_FORM_CHECK.md`.
* **Giáo án, Buổi tập & AI:** Đã định nghĩa đầy đủ Entity và bảng DB cho kế hoạch tuần (`CHI_TIET_KE_HOACH`), buổi tập thực tế (`BUOI_TAP`) và bảng điểm chấm động tác AI (`KET_QUA_PHAN_TICH_AI` với độ tin cậy từ 0.0000 đến 1.0000).

---

## 6. CHI TIẾT TỪNG PHÂN HỆ NGHIỆP VỤ (MODULE DETAILS)

### 6.1. Phân hệ Web Quản trị (FitGym.Web)
*Giao diện W1–W2 (03/12/2026, nhánh `web-ui-v3`):* mặc định nền tối, vẫn có nút chuyển sáng/tối (`_ThemeBoot.cshtml`). Màu, cỡ chữ và bo góc lấy theo `docs/design/web/Web nhân viên và quản lý/FitGym Web Token.dc.html`, khai báo ở đầu `wwwroot/css/fitgym.css`. Menu chia 5 nhóm Ca làm / Hội viên / Bán hàng / Kinh doanh / Hệ thống (nhân viên thấy 3 nhóm đầu và Cơ sở vật chất); đường dẫn trên thanh trên cùng ghi tên nhóm. Ở 1024px menu rộng 224px, dưới 1024px ẩn sau nút ☰. Đăng nhập là một thẻ ở giữa (đã bỏ `_AuthScene.cshtml`). Check-in chia hai cột (tìm bên trái, nhật ký bên phải). Danh sách hội viên lọc tình trạng gói bằng chip (`?plan=`). Chỉ đổi giao diện, không đổi controller hay luật nghiệp vụ.
* **`HomeController`:**
  * Route: `/` hoặc `/Home/Index`
  * Chức năng: Dashboard trực quan thời gian thực. Thống kê số lượt check-in hôm nay (thành công vs thất bại), biểu đồ 24 giờ, số gói tập sắp hết hạn trong 3 ngày tới, danh sách lượt check-in gần nhất.
  * Tự động làm mới: JavaScript gọi API lấy PartialView `_OperationsSnapshot` mỗi 60 giây mà không cần reload trang.
* **`AccountController`:**
  * Route: `/Account/Login`, `/Account/Logout`, `/Account/AccessDenied`
  * Giao diện đăng nhập hiện đại với 2 tab tách biệt: Nhân viên / Quản lý.
* **`AccountsController` (Chỉ Quản lý):**
  * Route: `/Accounts`, `/Accounts/Create`, `/Accounts/Edit/{id}`, `/Accounts/ResetPassword/{id}`
  * Quản lý tài khoản nội bộ: Tạo nhân viên mới, phân vai trò, khóa tài khoản, đổi mật khẩu.
* **`OrganizationController` (Chỉ Quản lý):**
  * Route: `/Organization`
  * Thiết lập tên phòng gym, tên cơ sở, địa chỉ, số điện thoại, email liên hệ, tải lên/xóa logo thương hiệu.
* **`MembersController` & `MemberAccountsController`:**
  * Route: `/Members`, `/Members/Create`, `/Members/Details/{id}`, `/Members/Edit/{id}`
  * Xem danh sách hội viên, tìm kiếm theo tên/SĐT, xem lịch sử gói tập và lượt vào.
  * Cấp tài khoản app di động trực tiếp từ trang chi tiết hội viên; Quản lý có thể đặt lại mật khẩu app tại đây.
* **`PackagesController`:**
  * Route: `/Packages`, `/Packages/Create`, `/Packages/Edit/{id}`
  * Quản lý danh mục gói: Tên gói, số tháng hiệu lực, giá tiền VND, mô tả.
* **`RegistrationsController`:**
  * Route: `/Registrations`, `/Registrations/Create`, `/Registrations/Details/{id}`, `/Registrations/Renew`
  * Đăng ký một trang: chọn hội viên cũ hoặc "Khách mới" (nhập họ tên, SĐT) -> gói tập -> đồng ý sinh trắc học -> thanh toán (Tiền mặt / QR).
  * Gia hạn gói nối tiếp thời hạn.
  * `POST /Registrations/Confirm/{id}` xác nhận QR đã nhận tiền; `GET /Registrations/QrCode/{id}` trả mã QR (SVG) của khoản đang chờ. (Trang `/Payments` cũ đã bỏ.)
* **`CheckInsController`:**
  * Route: `/CheckIns`
  * Chưa có cổng tự động nên đây là nơi lễ tân cho hội viên vào. Ba cách check-in:
    * **Quét mã QR** (`POST /CheckIns/Scan`): app hội viên hiện mã `FG1.…` ký số, hạn 60 giây, dùng một lần (lưu nonce vào `MaSuKien`). Máy quét mã vạch USB gõ mã vào ô quét. Phương thức `MaQR`.
    * **Tại quầy** (`POST /CheckIns/Counter`): tìm theo tên/SĐT, hội viên không đủ điều kiện hiện kèm lý do (hết hạn, chờ thanh toán, hồ sơ ngừng) và nút Gia hạn. Lý do mặc định "Check-in tại quầy". Phương thức `ThuCong`.
    * **Khuôn mặt** qua Gate API: giữ nguyên, chưa có máy quét. Trạng thái thiết bị hiển thị ở `/Organization`.
* **`RegistrationsController` — Hủy yêu cầu chưa thanh toán** (`POST /Registrations/Cancel/{id}`, chỉ Quản lý): đăng ký `ChoThanhToan` → `DaHuy`, thanh toán QR chờ → `ThatBai`. Không hủy được đăng ký đã thu tiền. Gỡ kẹt cho hội viên có QR treo để gia hạn lại.
* **`WarehouseController` & `GoodsController`:**
  * Route: `/Goods`, `/WarehouseDocuments`
  * Quản lý hàng hóa, lập phiếu nhập xuất kho, xác nhận trừ kho.
* **`EquipmentController`:**
  * Route: `/Equipment`, `/Equipment/Details/{id}`, `/Equipment/AddMaintenance`
  * Quản lý máy móc, lịch sử bảo trì và chi phí sửa chữa.
* **`TrainingController`:**
  * Route: `/Training/Exercises` — chỉ còn Danh mục bài tập (nội dung cho app). Hồ sơ mục tiêu, đề xuất/duyệt giáo án và AI phân tích động tác **đã gỡ khỏi web**, sẽ làm trong app hội viên; service `IPlanSuggestionService` và các API `/api/member/training-*` vẫn giữ. Hội viên tự đề xuất và áp dụng giáo án trong app (`POST /api/member/training-plans/suggest`, `/{id}/apply`), không cần nhân viên duyệt.
  * Cập nhật hồ sơ thể lực hội viên và danh mục bài tập.
* **`ReportsController` (Chỉ Quản lý):**
  * Route: `/Reports`
  * Báo cáo doanh thu tài chính theo khoảng thời gian tùy chọn. Doanh thu theo từng gói, số lượng giao dịch thành công, lượt check-in.

---

### 6.2. Phân hệ Web API (FitGym.Api)
* **Auth Endpoint:**
  * `POST /api/auth/login`: Nhận `{ userNameOrEmail, password }`. Trả về `accessToken` dạng Bearer Token cho ứng dụng mobile.
* **Member Endpoints:**
  * `GET /api/member/me`: Lấy thông tin cá nhân của hội viên đang đăng nhập.
  * `GET /api/member/subscriptions/current`: Lấy thông tin gói tập đang có hiệu lực sử dụng hôm nay.
  * `GET /api/member/subscriptions`: Lấy toàn bộ lịch sử các gói đã và đang đăng ký.
  * `GET /api/member/packages`: Danh sách gói tập đang mở bán để gia hạn.
  * `GET /api/member/renewals/quote`: Tính toán trước ngày bắt đầu, ngày kết thúc và số tiền khi gia hạn.
  * `POST /api/member/renewals`: Tạo yêu cầu gia hạn trực tuyến kèm `requestKey` chống trùng.
  * `GET /api/member/payments`: Lịch sử các khoản thanh toán của hội viên.
  * `GET /api/member/payments/{paymentId}/qr`: Trả về ảnh PNG mã QR thanh toán của giao dịch.
  * `GET /api/member/check-ins`: Lịch sử các lần check-in vào phòng tập.
  * `GET /api/member/gym`: tên đơn vị, tên và địa chỉ cơ sở, số điện thoại, email để hội viên liên hệ quầy. Chỉ trả cho hội viên đã đăng nhập; chưa cấu hình đơn vị → 204. `GET /api/organization` công khai vẫn chỉ trả tên và logo.
  * `GET /api/member/check-in-code`: Cấp mã check-in `{ code, expiresAtUtc, registrationId }` cho gói dùng được hôm nay (hạn 60 giây, dùng một lần). App tự vẽ QR từ `code`. Web và API phải dùng chung key ring Data Protection (cùng máy và `ApplicationName` khi dev; `PersistKeysToFileSystem` chung thư mục khi triển khai tách máy).
  * `GET /api/member/training-sessions/{id}/log`: Bài của buổi (theo thứ trong kế hoạch, cộng bài đã ghi), số hiệp/lần/giây dự kiến, các hiệp đã ghi và hiệp lần trước.
  * `PUT /api/member/training-sessions/{id}/sets`: Ghi hoặc sửa một hiệp `{ exerciseId, setNumber, reps, seconds, weightKg }` → 204.
  * `DELETE /api/member/training-sessions/{id}/sets/{exerciseId}/{setNumber}`: Xóa hiệp → 204.
  * `POST /api/member/training-sessions/{id}/finish`: `{ startedAtUtc }` → `{ sets, volumeKg, minutes, newRecords }`. Buổi của hội viên khác → 404.
  * `GET/POST/DELETE /api/member/face`: trạng thái, đăng ký (3 ảnh base64 + `consentVersion` = `FITGYM-FACE-CONSENT-001`), xóa dữ liệu khuôn mặt (rút đồng ý). Chi tiết: `docs/FACE_CHECK_IN.md`.
  * `GET /api/member/onboarding`: câu trả lời bộ câu hỏi (giới tính, năm sinh, chiều cao/cân nặng mới nhất, kinh nghiệm, nơi tập, dụng cụ, mục tiêu, nhóm cơ ưu tiên, lịch tập, lưu ý sức khỏe, cân nặng mục tiêu), `tdee` và `missing` (các câu bắt buộc chưa trả lời).
  * `PUT /api/member/onboarding`: cập nhật từng phần (trường null giữ nguyên; `equipment: []` = chỉ tập tay không; `conditions: ""` = xóa). Lần đầu phải có mục tiêu, kinh nghiệm, số ngày và thời lượng. Ghi `HO_SO_TAP_LUYEN`, `HOI_VIEN.GioiTinh`/`NgaySinh` (năm sinh lưu ngày 01/01 nếu chưa có ngày sinh đầy đủ), `CHI_SO_CO_THE` của hôm nay.
  * `GET/POST /api/member/body-metrics`: chiều cao 50–250 cm, cân nặng 20–300 kg, một dòng mỗi ngày.
  * `GET /api/member/progress/summary?weeks=8` (1–52): khối lượng (Σ kg × lần) và số buổi hoàn thành theo tuần (tuần cuối là tuần hiện tại, giờ UTC+7), mỗi tuần có thêm `reps` (số lần của hiệp không tạ) và `seconds` (số giây giữ); kỷ lục mọi thời điểm theo bài, mới nhất lên đầu (bài có tạ: hiệp có 1RM ước tính cao nhất, trả kèm `estimated1RmKg`; bài tay không: số lần nhiều nhất; bài tính giờ: số giây dài nhất). 1RM ước tính theo công thức Epley kg × (1 + số lần/30), làm tròn 0,1 kg, chỉ tính cho hiệp 1–10 lần; hiệp trên 10 lần lấy kg. Nguồn: công thức Epley (B. Epley, *Poundage Chart*, Boyd Epley Workout, Lincoln, NE: Body Enterprises, 1985; em chưa đọc được bản gốc, chỉ dẫn lại qua bài "One-repetition maximum" trên Wikipedia); độ chính xác của các công thức ước tính 1RM: J. A. LeSuer, J. H. McCormick, J. L. Mayhew, R. L. Wasserstein, M. D. Arnold, "The accuracy of prediction equations for estimating 1-RM performance in the bench press, squat, and deadlift," *J. Strength Cond. Res.*, vol. 11, no. 4, pp. 211–213, 1997 (67 sinh viên; tương quan r > 0,95 với 1RM đo thật nhưng mọi công thức đều ước tính thấp ở deadlift). Mức chặn 10 lần là lựa chọn thận trọng của đồ án, không lấy từ nghiên cứu này.
  * `GET /api/member/analyses`: tối đa 50 kết quả kiểm tra tư thế AI đã lưu của chính hội viên, mới nhất trước (bài, ngày buổi tập, số lần đếm, độ tin cậy, nhận xét).
  * `GET /api/member/exercises/{id}/history`: mỗi buổi đã ghi bài này: số hiệp, mức tốt nhất, khối lượng. Bài không tồn tại → 404; chỉ thấy dữ liệu của chính mình.
  * `GET /api/member/muscle-activity?days=7` (1–90): 10 nhóm cơ, số hiệp trong N ngày, lần tập gần nhất, trạng thái `VuaTap` (< 48 giờ), `DangHoiPhuc` (48–96 giờ), `SanSang`, `ChuaTap` (chưa có hiệp nào). Bài có `HuongDan` tính cả cơ chính và cơ phụ (`MuscleGroups.GuideMuscles`), nhóm chỉ tập ở vai trò cơ phụ có `secondaryOnly = true`; bài không có hoặc có `HuongDan` hỏng thì dùng `NhomCoChinh`. Chỉ tính theo thời gian, không đo độ mỏi.
  * `POST /api/member/training-sessions/{id}/analyses`: `{ exerciseId, reps, confidence, note, modelVersion }` → 201, ghi `KET_QUA_PHAN_TICH_AI`. Bài phải thuộc buổi (theo kế hoạch hoặc đã ghi hiệp) và có `HoTroAI`; `confidence` trong [0, 1]; buổi người khác → 404.
* **Gate Endpoints (Kiểm soát mở cửa & nhận diện):**
  * `POST /api/gate/face`: thiết bị ở cửa gửi `{ image, eventId }` kèm `X-FitGym-Gate-Key`; server nhận dạng khuôn mặt (OpenCV YuNet + SFace), kiểm tra gói, ghi lượt vào `KhuonMat`. Trả `{ allowOpen, memberName, checkInId }` hoặc `{ allowOpen: false, message }`.
  * `POST /api/gate/access`: Kiểm tra điều kiện vào phòng và sinh vé mở cửa `entryPermit`.
  * `POST /api/gate/entry`: Ghi nhận hoàn tất mở cửa và lưu lượt check-in.
* **Organization Endpoint:**
  * `GET /api/organization`: Cung cấp thông tin tên phòng gym, tên cơ sở, logo cho app di động.
* **Health Check:**
  * `GET /api/health`: Trả về trạng thái kết nối SQL Server `{ service: "FitGym.Api", database: "connected" }`.

---

### 6.3. Phân hệ Ứng dụng Di động Hội viên (fit_gym_mobile)
*Cập nhật 04/12/2026 theo mã nguồn (`lib/features/`). Giao diện v3, 5 tab trong `home/member_home_page.dart`.*
* **Đăng nhập (`auth/login_page.dart`):** tài khoản/mật khẩu do quầy cấp. Màn này cũng mở được Máy quét cửa (`face/door_scanner_page.dart`) và màn thử camera pose (`pose/pose_camera_test_page.dart`).
* **Lần đầu đăng nhập:** bộ câu hỏi hồ sơ tập luyện (`onboarding/onboarding_page.dart`) rồi đồng ý và đăng ký khuôn mặt (`face/face_enroll_page.dart`); hội viên có thể từ chối và vào cửa bằng mã QR.
* **Tab Hôm nay (`home/home_tab.dart`):** dải tên phòng tập, thẻ gói (lượt vào, số ngày còn lại, ngày hết hạn), hàng tiện ích Mã vào cửa (`home/check_in_sheet.dart`, QR ký số đổi mỗi 60 giây) / Khuôn mặt / Gia hạn, buổi tập hôm nay, các gói đang bán, lối vào Thông báo.
* **Tab Tập luyện (`member/schedule_page.dart`):** lịch tháng, ngày hoàn thành buổi tập, ngày đang dở (viền) và ngày chỉ vào phòng; bánh tạ mỗi bài theo số hiệp đã ghi, nút Bắt đầu / Tiếp tục / Xem lại, ngày ngoài 7 ngày chỉ xem; mở đề xuất kế hoạch (`member/plan_preview_page.dart`) và ghi buổi tập (`workout/workout_log_page.dart`, tổng kết ở `workout_summary_page.dart`). Từ buổi tập mở được AI kiểm tra squat (`ai/squat_check.dart`, xem lại 3D ở `squat_replay_page.dart`).
* **Tab Tiến bộ (`member/progress_page.dart`):** khối lượng và số buổi theo tuần, kỷ lục theo bài, cân nặng, mức hoạt động nhóm cơ.
* **Tab Thư viện (`member/exercises_page.dart`):** danh mục bài tập; tìm kiếm có nút xóa; chip xuống dòng gồm "Trong kế hoạch" (bài của kế hoạch đang áp dụng), nhóm cơ, dụng cụ; dòng đếm số bài và nút "Bỏ lọc"; bộ lọc giữ khi đổi tab (`PageStorage`). Mỗi dòng ghi nhóm cơ · dụng cụ · tính giờ và nhãn "AI". Màn chi tiết: mở video bằng `url_launcher` (lỗi thì sao chép liên kết), nút "Kiểm tra tư thế (tập thử)" chạy AI Squat không gắn buổi tập (kết quả chỉ lưu trên máy), mục "Nguồn tham khảo" cuối trang.
* **Tab Tôi (`_AccountTab`):** Gói tập & hợp đồng (`member/subscriptions_page.dart`, từ đây vào Gia hạn `member/renewal_page.dart`), Khuôn mặt vào cửa (`face/face_settings_page.dart`, xóa dữ liệu khuôn mặt), Hồ sơ tập luyện (`onboarding/training_profile_page.dart`), Lịch sử vào phòng & thanh toán (`member/history_page.dart`), Thông báo (`member/notifications_page.dart`), Đổi mật khẩu (`member/change_password_page.dart`), Lịch sử kiểm tra tư thế (`ai/ai_history_page.dart`), nhóm Phòng tập (địa chỉ, gọi quầy, gửi email), Đăng xuất. Thẻ đầu ghi mã `HV-` 5 chữ số · tên gói; gói còn ≤ 7 ngày đổi màu cảnh báo; kéo để làm mới.
* **Gia hạn (`member/renewal_page.dart`):** chọn gói, xem ngày bắt đầu nối tiếp và số tiền, gửi yêu cầu và hiện mã QR thanh toán.

---

## 7. TIẾN ĐỘ DỰ ÁN: ĐÃ LÀM GÌ, ĐANG Ở ĐÂU, CÒN THIẾU GÌ

### 7.1. Các Phân hệ ĐÃ HOÀN THÀNH 100% (Production Ready)
1. **Kiến trúc & Cơ sở dữ liệu:**
   - Hoàn thành toàn bộ Migration EF Core trên SQL Server với 21 bảng nghiệp vụ và các ràng buộc toàn vẹn dữ liệu chặt chẽ.
   - Cơ chế Multi-instance độc lập (Single-tenant).
2. **Xác thực, Phân quyền & Quản lý Tài khoản:**
   - Phân quyền nghiêm ngặt 2 vai trò `QuanLy` và `NhanVien` trên Web, `HoiVien` trên Mobile.
   - Quản lý tài khoản nội bộ (tạo mới, đổi quyền, khóa tài khoản, reset password).
   - Quy trình cấp tài khoản ứng dụng di động cho hội viên tại quầy.
   - Cơ chế thu hồi phiên tức thì qua SecurityStamp.
3. **Quản lý Thông tin Đơn vị & Cơ sở (Organization):**
   - Thiết lập đơn vị, 1 cơ sở đầu tiên, tải Logo chuẩn 512KB, đồng bộ nhận diện thương hiệu giữa Web và Mobile.
4. **Hồ sơ Hội viên & Danh mục Gói tập:**
   - Quản lý thông tin hội viên, gói tập đầy đủ CRUD.
5. **Đăng ký & Gia hạn Gói tập (Registrations & Renewals):**
   - Quy trình đăng ký gói tại quầy (Wizard các bước, tính ngày, tiền mặt/QR, chống submit lặp).
   - Quy trình gia hạn gói nối tiếp thời hạn chuẩn xác cả trên Web và qua App Mobile.
6. **Thanh toán & Báo cáo Doanh thu (Payments & Reports):**
   - Tra cứu giao dịch, sinh payload QR, xác nhận thanh toán QR thủ công.
   - Báo cáo doanh thu, số giao dịch, check-in theo khoảng thời gian thực tế từ DB.
7. **Check-in (chưa có cổng tự động):**
   - Tại quầy: tìm theo tên/SĐT, kiểm tra điều kiện gói, ghi lượt vào kèm lý do (mặc định "Check-in tại quầy").
   - Quét mã QR trong app bằng máy quét USB: mã ký số 60 giây, dùng một lần, phương thức `MaQR`.
   - Quy tắc chặn sau 3 lần nhận diện thất bại trong 5 phút.
8. **Quản lý Kho & Hàng hóa (Warehouse):**
   - Hàng hóa, đơn vị tính, giá bán.
   - Phiếu nhập kho, xuất kho với tính toán tồn kho động và chặn xuất âm.
9. **Quản lý Thiết bị & Bảo trì (Equipment):**
   - Danh mục máy móc, phân loại, ghi nhận lịch sử bảo trì và chi phí.
10. **Ứng dụng Hội viên Mobile (Flutter):**
   - *Giao diện (30/11/2026, đợt 1):* nền sáng; token, theme, widget dùng chung và hình cơ thể tự vẽ ở `mobile/fit_gym_mobile/lib/core/ui/`; Trang chủ có thẻ buổi hôm nay và nút "Mã vào cửa" (QR từ `GET /api/member/check-in-code`, đổi mỗi 60 giây). Thiết kế: `docs/superpowers/specs/2026-11-30-app-redesign-design.md`.
   - *Giao diện v3 (03/12/2026, nhánh `app-ui-v3`):* thanh tab nổi; Hôm nay có dải tên phòng tập, thẻ gói (lượt vào, ngày còn lại, ngày hết hạn), hàng tiện ích (Mã vào cửa, Khuôn mặt, Gia hạn, AI Squat, Lịch sử) và các gói đang bán; Tập luyện có lịch tháng đánh dấu ngày tập và ngày chỉ vào phòng; Thông báo chia 2 chủ đề, nhóm theo ngày, trạng thái đã đọc lưu trên máy (`notice_store.dart`, khóa `fitgym.notices.read`, API không lưu); Tôi chia nhóm Tập luyện / Hội viên / Tài khoản; màn mới "Gói tập & hợp đồng" (`subscriptions_page.dart`) lọc theo hiệu lực, mở lại QR chờ thanh toán. Nhãn gói ở màn gia hạn lấy theo `RegistrationValidity` của server (sửa lỗi gói chưa bắt đầu bị ghi "Hết hạn"). Widget dùng chung mới: `FitStatusChip`, `FitStatTile`, `FitUtilityTile`, `FitMonthCalendar`. Màn mẫu `docs/design/v3-mockups.html`, ảnh `docs/design/v3/`.
    - Đăng nhập, xem gói tập đang dùng, xem lịch sử thanh toán, xem mã QR thanh toán, xem lịch sử vào phòng, giao diện gia hạn gói trực tuyến.
11. **Hệ thống Kiểm thử:**
    - 15 script PowerShell kiểm thử hợp đồng tự động và các suite xUnit/Functional test hoàn chỉnh.

---

### 7.2. Các Phân hệ ĐANG Ở MỨC NỀN TẢNG (Foundation / Mock / Scaffolded)
1. **Dữ liệu Sinh trắc học & Khuôn mặt:**
   - Đã có bảng `DONG_Y_SINH_TRAC_HOC` và `DU_LIEU_KHUON_MAT`.
   - Đã có logic quy tắc kiểm tra đồng thuận trước khi nhận diện.
   - *Hiện trạng:* Dữ liệu vector khuôn mặt hiện là dữ liệu mẫu mô phỏng (byte array), chưa có module trích xuất đặc trưng AI từ webcam/camera thực tế.
2. **Cổng kiểm soát mở cửa (Gate API):**
   - Đã có trọn vẹn API endpoint `/api/gate/access` và `/api/gate/entry`, xác thực API key và vé mở cửa điện tử 2 phút `EntryPermit`.
   - *Hiện trạng:* Chưa kết nối với bộ điều khiển relay phần cứng cửa từ (chưa có driver đóng mở cửa relay qua TCP/IP hoặc COM port).
3. **Nền tảng Tập luyện (Training Foundation):**
   - Đã hoàn thành bảng DB và màn hình Web quản lý: Hồ sơ thể lực (`HO_SO_TAP_LUYEN`) và Danh mục bài tập (`BAI_TAP`).
   - *Hiện trạng (30/11/2026):* Hội viên tự đề xuất và áp dụng kế hoạch trong app, ghi từng hiệp (kg, lần hoặc giây) ở `WorkoutLogPage` và xem tổng kết ở `WorkoutSummaryPage`. Nút "Đánh dấu hoàn thành" đã bỏ; buổi chỉ hoàn thành khi có ít nhất một hiệp. Chưa có: màn Tiến bộ theo bài, chỉ số cơ thể, bộ câu hỏi mở đầu (đợt 2D–2E).

---

### 7.3. Các Tính năng CHƯA TRIỂN KHAI (Future Backlog / Chưa làm)
1. **Tự động gạch nợ thanh toán QR (Payment Gateway Webhook):**
   - Chưa tích hợp webhook tự động từ ngân hàng / trung gian thanh toán (như VietQR, PayOS, MoMo, VNPay). Hiện tại nhân viên phải đối chiếu biến động số dư và bấm nút xác nhận bằng tay trên trang chi tiết đăng ký.
2. **Phần cứng Cửa từ & Camera AI nhận diện:**
   - Chưa viết service giao tiếp socket/MQTT với đầu đọc nhận diện khuôn mặt (ví dụ: Hikvision, ZKTeco).
   - Hệ thống chưa có quyền điều khiển khóa chốt điện tử.
3. **AI Phân tích Động tác Tập luyện:**
   - Bảng `KET_QUA_PHAN_TICH_AI` đã sẵn sàng, nhưng mô hình AI (như MediaPipe Pose / YOLO-Pose) để đếm số lần squat/push-up qua camera điện thoại chưa được tích hợp vào app Flutter.
4. **Mở rộng Đa Cơ sở (Multi-branch / Multi-site):**
   - Chưa hỗ trợ đơn vị có từ 2 cơ sở trở lên. Cần bổ sung phân quyền theo chi nhánh và gán khóa ngoại `MaCoSo` vào các bảng `DANG_KY_GOI_TAP`, `LICH_SU_CHECKIN`, `PHIEU_NHAP_XUAT_KHO`... khi nâng cấp.
5. **Cơ chế Refresh Token trên Mobile:**
   - Mobile hiện tại dùng Access Token có thời hạn; chưa triển khai cơ chế cấp phát Refresh Token lâu dài.

---

## 8. HƯỚNG DẪN KHỞI CHẠY & KIỂM THỬ (RUN & VERIFICATION)

### 8.1. Cấu hình Môi trường Phát triển
* SQL Server Express: `localhost\SQLEXPRESS`
* Tên database: `FitGymDev`
* Chuỗi kết nối nằm trong: `src/FitGym.Api/appsettings.Development.json` và `src/FitGym.Web/appsettings.Development.json`.

Cập nhật database bằng lệnh EF Core:
```powershell
dotnet tool restore
dotnet tool run dotnet-ef database update --project src/FitGym.Infrastructure/FitGym.Infrastructure.csproj --startup-project src/FitGym.Api/FitGym.Api.csproj --context FitGymDbContext
```

### 8.2. Khởi chạy Ứng dụng Web MVC (Vận hành)
```powershell
dotnet run --project src/FitGym.Web --launch-profile http
```
* **URL:** `http://localhost:5057/Account/Login`
* Tài khoản Quản lý: `admin` / (Mật khẩu theo môi trường thiết lập ban đầu)
* Tài khoản Nhân viên: `Fit_Gym1` hoặc `Fit_Gym2`

### 8.3. Khởi chạy Web API (Cổng vào & Mobile)
```powershell
dotnet run --project src/FitGym.Api --launch-profile http
```
* **URL API Health:** `http://localhost:5202/api/health`
* Kết quả chuẩn: `{"service":"FitGym.Api","database":"connected"}`

### 8.4. Khởi chạy Ứng dụng Mobile Flutter
Di chuyển vào thư mục `mobile/fit_gym_mobile`:
```powershell
cd mobile/fit_gym_mobile
flutter pub get
```

* **Chạy trên trình duyệt Chrome:**
  ```powershell
  flutter run -d chrome --dart-define=FITGYM_API_URL=http://localhost:5202
  ```
* **Chạy trên Windows Desktop:**
  *(Yêu cầu máy có cài đặt Visual Studio C++ build tools)*
  ```powershell
  flutter run -d windows --dart-define=FITGYM_API_URL=http://localhost:5202
  ```
* Tài khoản đăng nhập mobile mẫu: `Duy` (Hội viên Nguyễn Vũ Duy).

### 8.5. Chạy Kiểm thử Toàn bộ Hệ thống (Automated Verification)
Chạy bộ kiểm tra hợp đồng từ thư mục gốc dự án:
```powershell
powershell -ExecutionPolicy Bypass -File tests/account-administration-contract.ps1
powershell -ExecutionPolicy Bypass -File tests/authentication-contract.ps1
powershell -ExecutionPolicy Bypass -File tests/checkin-contract.ps1
powershell -ExecutionPolicy Bypass -File tests/equipment-contract.ps1
powershell -ExecutionPolicy Bypass -File tests/member-package-contract.ps1
powershell -ExecutionPolicy Bypass -File tests/mobile-api-contract.ps1
powershell -ExecutionPolicy Bypass -File tests/registration-payment-contract.ps1
powershell -ExecutionPolicy Bypass -File tests/warehouse-contract.ps1
powershell -ExecutionPolicy Bypass -File tests/training-foundation-contract.ps1
```
Tất cả các bài test trên đều trả về kết quả `PASS` nếu hệ thống đạt chuẩn.

---
*Tài liệu được trích xuất và đồng bộ tự động từ toàn bộ mã nguồn, cấu hình và cơ sở dữ liệu thực tế của giải pháp Fit_Gym.*
