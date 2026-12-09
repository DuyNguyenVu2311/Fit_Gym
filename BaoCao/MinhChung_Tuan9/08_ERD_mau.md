# 08. ERD mẫu để vẽ lại bằng StarUML (bước 1.10)

Sinh bằng `database/sinh_erd.py` từ metadata thật của `FitGymDev` (đọc qua `database/metadata.sql`). Đây là bản nháp: bố cục, nhóm bảng và ký hiệu do người vẽ điều chỉnh trong StarUML.

Phạm vi: 28 bảng (27 bảng nghiệp vụ + `AspNetUsers`), 35 quan hệ khóa ngoại. Không vẽ 6 bảng Identity phụ: AspNetRoleClaims, AspNetRoles, AspNetUserClaims, AspNetUserLogins, AspNetUserRoles, AspNetUserTokens (đều chỉ trỏ về `AspNetUsers`/`AspNetRoles`, xóa CASCADE).

Quy ước bản số: khóa ngoại NOT NULL thì phía cha là `||` (đúng 1), cho phép NULL thì `|o` (0..1). Khóa ngoại có UNIQUE trên đúng cột đó (không lọc, hoặc chỉ lọc `IS NOT NULL`) thì phía con là `o|` (0..1), còn lại `o{` (0..n).

## 1. Sơ đồ (Mermaid)

Xem trực tiếp trong VS Code (extension Markdown Preview Mermaid) hoặc dán vào https://mermaid.live.

```mermaid
erDiagram
  AspNetUsers |o--o| HOI_VIEN : "MaTaiKhoan"
  AspNetUsers ||--o| NHAN_VIEN : "MaTaiKhoan"
  BAI_TAP ||--o{ CHI_TIET_BUOI_TAP : "MaBaiTap"
  BAI_TAP ||--o{ CHI_TIET_KE_HOACH : "MaBaiTap"
  BAI_TAP ||--o{ KET_QUA_PHAN_TICH_AI : "MaBaiTap"
  BUOI_TAP ||--o{ CHI_TIET_BUOI_TAP : "MaBuoiTap"
  BUOI_TAP ||--o{ KET_QUA_PHAN_TICH_AI : "MaBuoiTap"
  DANG_KY_GOI_TAP ||--o{ BAO_LUU : "MaDangKy"
  DANG_KY_GOI_TAP |o--o{ DANG_KY_GOI_TAP : "MaDangKyGoc"
  DANG_KY_GOI_TAP ||--o{ LICH_SU_CHECKIN : "MaDangKy"
  DANG_KY_GOI_TAP |o--o{ THANH_TOAN : "MaDangKy"
  DON_VI_SU_DUNG ||--o{ CO_SO : "MaDonVi"
  GOI_TAP ||--o{ DANG_KY_GOI_TAP : "MaGoiTap"
  GOI_TAP ||--o{ KHUYEN_MAI : "MaGoiTap"
  HANG_HOA ||--o{ CHI_TIET_PHIEU_KHO : "MaHangHoa"
  HOI_VIEN ||--o{ CHI_SO_CO_THE : "MaHoiVien"
  HOI_VIEN ||--o{ DANG_KY_GOI_TAP : "MaHoiVien"
  HOI_VIEN ||--o{ DONG_Y_SINH_TRAC_HOC : "MaHoiVien"
  HOI_VIEN ||--o| DU_LIEU_KHUON_MAT : "MaHoiVien"
  HOI_VIEN ||--o| HO_SO_TAP_LUYEN : "MaHoiVien"
  HOI_VIEN ||--o{ KE_HOACH_TAP_LUYEN : "MaHoiVien"
  KE_HOACH_TAP_LUYEN ||--o{ BUOI_TAP : "MaKeHoach"
  KE_HOACH_TAP_LUYEN ||--o{ CHI_TIET_KE_HOACH : "MaKeHoach"
  KHUYEN_MAI |o--o{ DANG_KY_GOI_TAP : "MaKhuyenMai"
  NHAN_VIEN |o--o{ BAO_LUU : "MaNguoiDuyet"
  NHAN_VIEN ||--o{ BAO_LUU : "MaNguoiTao"
  NHAN_VIEN ||--o{ CA_LAM : "MaNhanVien"
  NHAN_VIEN |o--o{ DANG_KY_GOI_TAP : "MaNhanVien"
  NHAN_VIEN ||--o{ LICH_SU_BAO_TRI : "MaNhanVien"
  NHAN_VIEN |o--o{ PHIEU_NHAP_XUAT_KHO : "MaNguoiXacNhan"
  NHAN_VIEN ||--o{ PHIEU_NHAP_XUAT_KHO : "MaNhanVien"
  NHAN_VIEN |o--o{ THANH_TOAN : "MaNhanVien"
  PHIEU_NHAP_XUAT_KHO ||--o{ CHI_TIET_PHIEU_KHO : "MaPhieu"
  PHIEU_NHAP_XUAT_KHO |o--o{ THANH_TOAN : "MaPhieuKho"
  THIET_BI ||--o{ LICH_SU_BAO_TRI : "MaThietBi"
  AspNetUsers {
    int Id PK
    nvarchar TrangThai
    nvarchar UserName
    nvarchar NormalizedUserName
    nvarchar Email
    nvarchar NormalizedEmail
    bit EmailConfirmed
    nvarchar PasswordHash
    nvarchar SecurityStamp
    nvarchar ConcurrencyStamp
    nvarchar PhoneNumber
    bit PhoneNumberConfirmed
    bit TwoFactorEnabled
    datetimeoffset LockoutEnd
    bit LockoutEnabled
    int AccessFailedCount
    bit PhaiDoiMatKhau
  }
  BAI_TAP {
    int MaBaiTap PK
    nvarchar TenBaiTap
    nvarchar NhomCoChinh
    nvarchar MoTa
    nvarchar LinkVideo
    bit HoTroAI
    bit CoTa
    nvarchar DungCu
    bit LaBaiChinh
    nvarchar LoaiDoLuong
    nvarchar HuongDan
  }
  BAO_LUU {
    int MaBaoLuu PK
    int MaDangKy FK
    datetime2 NgayBatDau
    int SoNgay
    nvarchar LyDo
    nvarchar TrangThai
    int MaNguoiTao FK
    datetime2 NgayTao
    int MaNguoiDuyet FK
    datetime2 NgayDuyet
  }
  BUOI_TAP {
    int MaBuoiTap PK
    int MaKeHoach FK
    datetime2 NgayTap
    int ThoiLuongPhut
    nvarchar TrangThai
    nvarchar GhiChu
  }
  CA_LAM {
    int MaCa PK
    int MaNhanVien FK
    datetime2 TuLuc
    datetime2 DenLuc
    decimal TienMatHeThong
    decimal TienMatThucDem
    decimal ChenhLech
    decimal QrHeThong
    nvarchar GhiChu
  }
  CHI_SO_CO_THE {
    int MaChiSo PK
    int MaHoiVien FK
    datetime2 NgayDo
    decimal ChieuCaoCm
    decimal CanNangKg
  }
  CHI_TIET_BUOI_TAP {
    int MaChiTietBuoiTap PK
    int MaBuoiTap FK
    int MaBaiTap FK
    int HiepSo
    int SoLan
    int ThoiGianGiay
    decimal KhoiLuongKg
    datetime2 ThoiDiem
  }
  CHI_TIET_KE_HOACH {
    int MaChiTietKeHoach PK
    int MaKeHoach FK
    int MaBaiTap FK
    int ThuTrongTuan
    int ThuTu
    int SoHiep
    int SoLan
    int NghiGiay
    int ThoiGianGiay
  }
  CHI_TIET_PHIEU_KHO {
    int MaChiTiet PK
    int MaPhieu FK
    int MaHangHoa FK
    int SoLuong
    decimal DonGia
  }
  CO_SO {
    int MaCoSo PK
    int MaDonVi FK
    nvarchar TenCoSo
    nvarchar DiaChi
  }
  DANG_KY_GOI_TAP {
    int MaDangKy PK
    int MaHoiVien FK
    int MaGoiTap FK
    int MaNhanVien FK
    datetime2 NgayBatDau
    datetime2 NgayKetThuc
    decimal TongTien
    nvarchar TrangThai
    int MaDangKyGoc FK
    decimal GiaGoc
    int MaKhuyenMai FK
  }
  DONG_Y_SINH_TRAC_HOC {
    int MaDongY PK
    int MaHoiVien FK
    datetime2 NgayDongY
    datetime2 NgayRutLai
    nvarchar PhienBanNoiDung
  }
  DON_VI_SU_DUNG {
    int MaDonVi PK
    nvarchar TenDonVi
    nvarchar SoDienThoai
    nvarchar Email
    varbinary Logo
    nvarchar LogoContentType
  }
  DU_LIEU_KHUON_MAT {
    int MaDuLieuMat PK
    int MaHoiVien FK
    varbinary VectorKhuonMat
    nvarchar PhienBanMoHinh
    datetime2 NgayTao
    bit DangHoatDong
  }
  GOI_TAP {
    int MaGoiTap PK
    nvarchar TenGoi
    int ThoiHanThang
    decimal GiaTien
    nvarchar MoTa
    nvarchar TrangThai
    int ThoiHanNgay
  }
  HANG_HOA {
    int MaHangHoa PK
    nvarchar TenHang
    nvarchar DonViTinh
    decimal GiaBan
    nvarchar TrangThai
  }
  HOI_VIEN {
    int MaHoiVien PK
    int MaTaiKhoan FK
    nvarchar HoTen
    datetime2 NgaySinh
    nvarchar GioiTinh
    nvarchar DiaChi
    nvarchar SoDienThoai
    datetime2 NgayThamGia
    nvarchar TrangThai
    bit LaHeThong
  }
  HO_SO_TAP_LUYEN {
    int MaHoSo PK
    int MaHoiVien FK
    nvarchar MucTieu
    nvarchar TrinhDo
    int SoNgayTuan
    int SoPhutBuoi
    nvarchar DieuKienTap
    decimal CanNangMucTieuKg
    nvarchar DungCu
    nvarchar NhomCoUuTien
    nvarchar NoiTap
  }
  KET_QUA_PHAN_TICH_AI {
    int MaPhanTich PK
    int MaBuoiTap FK
    int MaBaiTap FK
    int SoLanDemDuoc
    nvarchar NhanXet
    decimal DoTinCay
    datetime2 NgayPhanTich
    nvarchar PhienBanMoHinh
  }
  KE_HOACH_TAP_LUYEN {
    int MaKeHoach PK
    int MaHoiVien FK
    nvarchar TenKeHoach
    datetime2 NgayBatDau
    datetime2 NgayKetThuc
    nvarchar TrangThai
    datetime2 NgayDuyet
  }
  KHUYEN_MAI {
    int MaKhuyenMai PK
    nvarchar TenKhuyenMai
    int MaGoiTap FK
    int PhanTramGiam
    datetime2 NgayBatDau
    datetime2 NgayKetThuc
    nvarchar TrangThai
  }
  LICH_SU_BAO_TRI {
    int MaBaoTri PK
    int MaThietBi FK
    int MaNhanVien FK
    datetime2 NgayBaoTri
    nvarchar MoTa
    decimal ChiPhi
  }
  LICH_SU_CHECKIN {
    int MaCheckIn PK
    int MaDangKy FK
    datetime2 ThoiGianVao
    nvarchar PhuongThuc
    nvarchar TrangThai
    nvarchar MaSuKien
  }
  NHAN_VIEN {
    int MaNhanVien PK
    int MaTaiKhoan FK
    nvarchar HoTen
    nvarchar ChucVu
    datetime2 NgayVaoLam
    nvarchar TrangThai
  }
  NHAT_KY_THAO_TAC {
    int MaNhatKy PK
    int MaTaiKhoan
    nvarchar TenDangNhap
    datetime2 ThoiGian
    nvarchar HanhDong
    nvarchar DoiTuong
    int MaDoiTuong
    nvarchar ChiTiet
  }
  PHIEU_NHAP_XUAT_KHO {
    int MaPhieu PK
    int MaNhanVien FK
    nvarchar LoaiPhieu
    datetime2 NgayLap
    nvarchar TrangThai
    datetime2 NgayXacNhan
    int MaNguoiXacNhan FK
    nvarchar GhiChu
  }
  THANH_TOAN {
    int MaThanhToan PK
    int MaDangKy FK
    int MaPhieuKho FK
    int MaNhanVien FK
    decimal SoTien
    datetime2 NgayThanhToan
    nvarchar PhuongThuc
    nvarchar TrangThai
    nvarchar MaYeuCau
  }
  THIET_BI {
    int MaThietBi PK
    nvarchar TenThietBi
    nvarchar PhanLoai
    datetime2 NgayMua
    nvarchar TrangThai
  }
```

## 2. Danh sách quan hệ (dùng khi nối Relationship trong StarUML)

| # | Bảng cha (1) | Bảng con (nhiều) | Cột khóa ngoại | Bắt buộc | Bản số | Xóa cha |
|---|---|---|---|---|---|---|
| 1 | AspNetUsers | HOI_VIEN | MaTaiKhoan | không | 0..1 – 0..1 | NO_ACTION |
| 2 | AspNetUsers | NHAN_VIEN | MaTaiKhoan | có | 1 – 0..1 | NO_ACTION |
| 3 | BAI_TAP | CHI_TIET_BUOI_TAP | MaBaiTap | có | 1 – 0..n | NO_ACTION |
| 4 | BAI_TAP | CHI_TIET_KE_HOACH | MaBaiTap | có | 1 – 0..n | NO_ACTION |
| 5 | BAI_TAP | KET_QUA_PHAN_TICH_AI | MaBaiTap | có | 1 – 0..n | NO_ACTION |
| 6 | BUOI_TAP | CHI_TIET_BUOI_TAP | MaBuoiTap | có | 1 – 0..n | NO_ACTION |
| 7 | BUOI_TAP | KET_QUA_PHAN_TICH_AI | MaBuoiTap | có | 1 – 0..n | NO_ACTION |
| 8 | DANG_KY_GOI_TAP | BAO_LUU | MaDangKy | có | 1 – 0..n | NO_ACTION |
| 9 | DANG_KY_GOI_TAP | DANG_KY_GOI_TAP | MaDangKyGoc | không | 0..1 – 0..n | NO_ACTION |
| 10 | DANG_KY_GOI_TAP | LICH_SU_CHECKIN | MaDangKy | có | 1 – 0..n | NO_ACTION |
| 11 | DANG_KY_GOI_TAP | THANH_TOAN | MaDangKy | không | 0..1 – 0..n | NO_ACTION |
| 12 | DON_VI_SU_DUNG | CO_SO | MaDonVi | có | 1 – 0..n | NO_ACTION |
| 13 | GOI_TAP | DANG_KY_GOI_TAP | MaGoiTap | có | 1 – 0..n | NO_ACTION |
| 14 | GOI_TAP | KHUYEN_MAI | MaGoiTap | có | 1 – 0..n | NO_ACTION |
| 15 | HANG_HOA | CHI_TIET_PHIEU_KHO | MaHangHoa | có | 1 – 0..n | NO_ACTION |
| 16 | HOI_VIEN | CHI_SO_CO_THE | MaHoiVien | có | 1 – 0..n | NO_ACTION |
| 17 | HOI_VIEN | DANG_KY_GOI_TAP | MaHoiVien | có | 1 – 0..n | NO_ACTION |
| 18 | HOI_VIEN | DONG_Y_SINH_TRAC_HOC | MaHoiVien | có | 1 – 0..n | NO_ACTION |
| 19 | HOI_VIEN | DU_LIEU_KHUON_MAT | MaHoiVien | có | 1 – 0..1 | NO_ACTION |
| 20 | HOI_VIEN | HO_SO_TAP_LUYEN | MaHoiVien | có | 1 – 0..1 | NO_ACTION |
| 21 | HOI_VIEN | KE_HOACH_TAP_LUYEN | MaHoiVien | có | 1 – 0..n | NO_ACTION |
| 22 | KE_HOACH_TAP_LUYEN | BUOI_TAP | MaKeHoach | có | 1 – 0..n | NO_ACTION |
| 23 | KE_HOACH_TAP_LUYEN | CHI_TIET_KE_HOACH | MaKeHoach | có | 1 – 0..n | NO_ACTION |
| 24 | KHUYEN_MAI | DANG_KY_GOI_TAP | MaKhuyenMai | không | 0..1 – 0..n | NO_ACTION |
| 25 | NHAN_VIEN | BAO_LUU | MaNguoiDuyet | không | 0..1 – 0..n | NO_ACTION |
| 26 | NHAN_VIEN | BAO_LUU | MaNguoiTao | có | 1 – 0..n | NO_ACTION |
| 27 | NHAN_VIEN | CA_LAM | MaNhanVien | có | 1 – 0..n | NO_ACTION |
| 28 | NHAN_VIEN | DANG_KY_GOI_TAP | MaNhanVien | không | 0..1 – 0..n | NO_ACTION |
| 29 | NHAN_VIEN | LICH_SU_BAO_TRI | MaNhanVien | có | 1 – 0..n | NO_ACTION |
| 30 | NHAN_VIEN | PHIEU_NHAP_XUAT_KHO | MaNguoiXacNhan | không | 0..1 – 0..n | NO_ACTION |
| 31 | NHAN_VIEN | PHIEU_NHAP_XUAT_KHO | MaNhanVien | có | 1 – 0..n | NO_ACTION |
| 32 | NHAN_VIEN | THANH_TOAN | MaNhanVien | không | 0..1 – 0..n | NO_ACTION |
| 33 | PHIEU_NHAP_XUAT_KHO | CHI_TIET_PHIEU_KHO | MaPhieu | có | 1 – 0..n | NO_ACTION |
| 34 | PHIEU_NHAP_XUAT_KHO | THANH_TOAN | MaPhieuKho | không | 0..1 – 0..n | NO_ACTION |
| 35 | THIET_BI | LICH_SU_BAO_TRI | MaThietBi | có | 1 – 0..n | NO_ACTION |

## 3. Ghi chú cho người vẽ

- Bảng không có khóa ngoại nào (đứng riêng trên sơ đồ): NHAT_KY_THAO_TAC.
- `BAO_LUU` có hai khóa ngoại tới `NHAN_VIEN`: `MaNguoiTao` (bắt buộc) và `MaNguoiDuyet` (thêm ở migration `Week9Constraints` ngày 09/12/2026, NULL khi chưa duyệt).
- `DANG_KY_GOI_TAP.MaDangKyGoc` là quan hệ tự tham chiếu (gia hạn trỏ về đăng ký gốc).
- `THANH_TOAN` có hai khóa ngoại tùy chọn `MaDangKy`/`MaPhieuKho`; CHECK `CK_THANH_TOAN_Nguon` buộc đúng một trong hai khác NULL.

## 4. Danh sách bảng

| Bảng | Số cột | Mô tả |
|---|---|---|
| AspNetUsers | 17 | Tài khoản đăng nhập (ASP.NET Core Identity, thay TAI_KHOAN) |
| BAI_TAP | 11 | Thư viện bài tập |
| BAO_LUU | 10 | Yêu cầu bảo lưu gói tập |
| BUOI_TAP | 6 | Một buổi tập theo lịch của kế hoạch |
| CA_LAM | 9 | Ca làm và chốt tiền của nhân viên |
| CHI_SO_CO_THE | 5 | Lần đo chiều cao, cân nặng của hội viên |
| CHI_TIET_BUOI_TAP | 8 | Một hiệp tập đã ghi trong buổi |
| CHI_TIET_KE_HOACH | 9 | Bài tập theo thứ trong tuần của kế hoạch |
| CHI_TIET_PHIEU_KHO | 5 | Dòng hàng của một phiếu kho |
| CO_SO | 4 | Cơ sở (chi nhánh) của đơn vị; hiện chỉ có 1 cơ sở |
| DANG_KY_GOI_TAP | 11 | Mỗi lần hội viên đăng ký hoặc gia hạn một gói |
| DONG_Y_SINH_TRAC_HOC | 5 | Lần hội viên đồng ý hoặc rút lại đồng ý dùng dữ liệu khuôn mặt |
| DON_VI_SU_DUNG | 6 | Thông tin đơn vị sử dụng phần mềm (tên, liên hệ, logo) |
| DU_LIEU_KHUON_MAT | 6 | Vector đặc trưng khuôn mặt dùng để check-in |
| GOI_TAP | 7 | Danh mục gói tập: 1, 3, 12 tháng và vé ngày |
| HANG_HOA | 5 | Mặt hàng bán tại quầy |
| HOI_VIEN | 10 | Hồ sơ hội viên của phòng tập |
| HO_SO_TAP_LUYEN | 11 | Câu trả lời bộ câu hỏi lần đầu của hội viên |
| KET_QUA_PHAN_TICH_AI | 8 | Kết quả kiểm tra tư thế bằng camera |
| KE_HOACH_TAP_LUYEN | 7 | Kế hoạch tập 4 tuần của hội viên |
| KHUYEN_MAI | 7 | Chương trình giảm giá theo gói |
| LICH_SU_BAO_TRI | 6 | Lần bảo trì một thiết bị |
| LICH_SU_CHECKIN | 6 | Lượt vào phòng tập (thủ công, mã QR, khuôn mặt) |
| NHAN_VIEN | 6 | Hồ sơ nhân viên (Quản lý, Nhân viên) |
| NHAT_KY_THAO_TAC | 8 | Nhật ký thao tác nghiệp vụ của nhân viên |
| PHIEU_NHAP_XUAT_KHO | 8 | Phiếu nhập, xuất và phiếu bán hàng |
| THANH_TOAN | 9 | Khoản thu của đăng ký gói hoặc của phiếu bán hàng |
| THIET_BI | 5 | Thiết bị tập của phòng |
