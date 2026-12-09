# Ràng buộc toàn vẹn và chuẩn hóa (bước 1.3, 1.4)

Đọc ngày 09/12/2026 từ CSDL `FitGymDev`, mã nguồn nhánh `week9-qa` và `BaoCao/BÁO CÁO TUẦN 3.docx` mục 2.5. Kết quả kiểm thử: `03_kiem_thu_rang_buoc.txt` (script `database/kiem_thu_rang_buoc.sql`, chạy trên `FitGymScriptCheck` tạo mới từ `database/FitGym_schema.sql` + `database/FitGym_danh_muc.sql`).

## 1. Số lượng ràng buộc cài trong CSDL

| Loại | Số lượng | Kiểm thử | Kết quả |
|---|---|---|---|
| Khóa chính | 34 | Theo định nghĩa bảng | |
| CHECK | 30 | 72 phép thử (vi phạm và biên hợp lệ) | Trước sửa: 70 Đạt, 2 KHÔNG ĐẠT (CK18b, CK30b). Sau `Week9Constraints`: 71 Đạt, còn CK30b |
| UNIQUE (không tính khóa chính) | 16 (14 + 2 thêm ở `Week9Constraints`), trong đó 5 có điều kiện lọc | 22 phép thử | 22 Đạt |
| Khóa ngoại | 41 (40 + `FK_BAO_LUU_NHAN_VIEN_MaNguoiDuyet`): 35 cấm xóa cha khi còn con, 6 xóa lan truyền (đều thuộc bảng Identity) | 79 phép thử, sinh tự động từ `sys.foreign_keys` + 1 phép thử riêng | 79 Đạt |
| Tổng | | 173 (trước sửa: 166) | 172 Đạt, 1 KHÔNG ĐẠT (CK30b, chờ quyết). Kết quả: `03_kiem_thu_rang_buoc.txt` (trước), `03_kiem_thu_rang_buoc_sau_sua.txt` (sau) |

Ghi chú về các phép xóa cha: một câu DELETE bị từ chối bởi khóa ngoại đầu tiên mà SQL Server kiểm tra, có thể khác khóa ngoại đang thử (ví dụ FK40b: xóa phiếu kho bị chặn bởi `CHI_TIET_PHIEU_KHO` trước `THANH_TOAN`). Phép thử (b) chỉ khẳng định dòng cha không xóa được khi còn dòng con; phép thử (a) khẳng định đúng tên khóa ngoại.

## 2. Đối chiếu 14 ràng buộc của thiết kế tuần 3 với nơi cài đặt

| Mã (tuần 3) | Nội dung chính | Cài trong CSDL | Cài trong mã nguồn | Đánh giá |
|---|---|---|---|---|
| 2.5.1 RB_PrimaryKey_AllTables | Khóa chính không rỗng, không trùng | 34 khóa chính; `AspNetUserRoles` khóa ghép (UserId, RoleId) | | Đạt |
| 2.5.2 RB_ForeignKey_Reference | Khóa ngoại trỏ tới dòng tồn tại; không xóa cha làm mất lịch sử | 40 khóa ngoại, không có xóa lan truyền ở bảng nghiệp vụ | | Đạt, trừ `BAO_LUU.MaNguoiDuyet` chưa có khóa ngoại (mục 4) |
| 2.5.3 RB_Account_Profile | Tên đăng nhập duy nhất; một tài khoản gắn tối đa một hồ sơ | `UserNameIndex`, `IX_HOI_VIEN_MaTaiKhoan`, `IX_NHAN_VIEN_MaTaiKhoan` | | Đạt. CSDL chưa chặn một tài khoản vừa là hội viên vừa là nhân viên; chặn ở luồng tạo tài khoản |
| 2.5.4 RB_Account_Role | Cặp tài khoản, vai trò duy nhất | Khóa chính ghép `AspNetUserRoles` | Phân quyền theo vai trò `FitGymRoles` | Đạt |
| 2.5.5 RB_Membership_Period | Thời hạn > 0; kết thúc sau bắt đầu; giá chốt; không chồng thời hạn | `CK_GOI_TAP_ThoiHan`, `CK_DANG_KY_ThoiHan`, `CK_DANG_KY_TongTien` | `RegistrationTerms.Calculate`; gia hạn nối tiếp | Chưa đạt 2 điểm: CK18b (gói 0 tháng, ThoiHanNgay NULL vẫn lưu được) và đăng ký tại quầy không kiểm tra chồng thời hạn (mục 4) |
| 2.5.6 RB_Payment_Source | Đúng một nguồn; nguồn phiếu kho là phiếu bán; số tiền > 0 | `CK_THANH_TOAN_Nguon`, `CK_THANH_TOAN_SoTien` (>= 0) | Bán hàng chỉ tạo thanh toán cho phiếu loại `Ban` (`WarehouseService`) | Chưa đạt 1 điểm: CK30b, CSDL nhận khoản thu 0 đồng. DB dev hiện có 0 dòng như vậy |
| 2.5.7 RB_Membership_Payment | Đăng ký và khoản thu lưu cùng lúc; `MaYeuCau` chống ghi trùng | `IX_THANH_TOAN_MaYeuCau` | Transaction trong `RegistrationService` (dòng 95, 169, 240, 309, 349, 416), khóa `UPDLOCK, HOLDLOCK` theo `MaYeuCau` (dòng 99) | Đạt |
| 2.5.8 RB_CheckIn_ValidMembership | Hội viên hoạt động, đăng ký còn hiệu lực | `IX_LICH_SU_CHECKIN_MaSuKien` chống gửi lại | `RegistrationValidity.Evaluate` gọi ở `CheckInService.cs:296` | Đạt (kiểm ở tầng ứng dụng) |
| 2.5.9 RB_Biometric_Consent | Tối đa một hồ sơ khuôn mặt; dùng khi còn đồng ý; ngày rút lại không trước ngày đồng ý | `IX_DU_LIEU_KHUON_MAT_MaHoiVien`, `IX_DONG_Y_SINH_TRAC_HOC_MaHoiVien` (lọc NgayRutLai IS NULL), `CK_DONG_Y_NgayRutLai` | `FaceService.cs:30` kiểm tra đồng ý còn hiệu lực | Đạt |
| 2.5.10 RB_Inventory_Stock | Số lượng > 0, đơn giá >= 0; một mặt hàng một dòng trong phiếu; tồn không âm | `CK_CHI_TIET_PHIEU_SoLuong`, `CK_CHI_TIET_PHIEU_DonGia` | Gộp dòng trùng mặt hàng `WarehouseService.cs:334`; kiểm tồn `ShortageAsync` dòng 347 dưới `sp_getapplock` dòng 324 | Đạt ở tầng ứng dụng; CSDL chưa có UNIQUE (MaPhieu, MaHangHoa). DB dev: 0 cặp trùng |
| 2.5.11 RB_Equipment_Maintenance | Bảo trì thuộc thiết bị và nhân viên tồn tại; chi phí >= 0; trạng thái đúng miền | 2 khóa ngoại, `CK_BAO_TRI_ChiPhi` | `EquipmentStatuses.All` | Đạt; miền trạng thái chỉ kiểm ở mã nguồn (mục 3) |
| 2.5.12 RB_TrainingProfile_WorkoutPlan | Một hồ sơ mỗi hội viên; 1–7 buổi/tuần; vị trí bài trong ngày duy nhất; hiệp, lần, thứ tự > 0 | `IX_HO_SO_TAP_LUYEN_MaHoiVien`, `CK_HO_SO_*`, `CK_CHI_TIET_KE_HOACH_*` | `PlanSuggestionService` sinh thứ tự liên tiếp | Đạt một phần: CSDL chưa có UNIQUE (MaKeHoach, ThuTrongTuan, ThuTu) và chưa có CHECK ThuTu > 0. DB dev: 0 cặp trùng |
| 2.5.13 RB_WorkoutSession_AIResult | Kết quả thuộc buổi hợp lệ; buổi thuộc kế hoạch của người thao tác; số lần >= 0; tin cậy 0–1 | `CK_AI_SoLan`, `CK_AI_DoTinCay`, khóa ngoại | `WorkoutLogService.cs:18` lọc buổi theo `MaHoiVien` của người đăng nhập | Đạt |
| 2.5.14 RB_DataType_Domain | Cột bắt buộc không rỗng; giá, thời lượng không âm; trạng thái đúng miền | NOT NULL, các CHECK không âm | Lớp hằng `*Statuses`, `PaymentMethods`, `CheckInMethods`, `DocumentTypes` | Đạt một phần: 17 cột trạng thái, phương thức, loại phiếu là `nvarchar` không có CHECK miền giá trị (mục 3) |

## 3. Miền giá trị trạng thái

Các cột `TrangThai`, `PhuongThuc`, `LoaiPhieu` chỉ được kiểm ở mã nguồn. Truy vấn `SELECT DISTINCT` trên DB dev ngày 09/12 cho thấy mọi giá trị đang có đều thuộc miền trong mã nguồn (danh sách miền ở sheet "Cot" của `02_TuDienDuLieu.xlsx`). Nếu thêm CHECK miền giá trị, dữ liệu hiện có không vi phạm.

## 4. Điểm chưa đạt

| # | Điểm | Bằng chứng | Đề xuất | Nhóm |
|---|---|---|---|---|
| 1 | `BAO_LUU.MaNguoiDuyet` lưu mã nhân viên nhưng không có khóa ngoại | `FreezeService.cs:64`; metadata không có khóa ngoại trên cột này | Migration thêm khóa ngoại tới `NHAN_VIEN` | Đã sửa (`Week9Constraints`, 09/12/2026; phép thử FKND) |
| 2 | Gói 0 tháng với `ThoiHanNgay` NULL vẫn lưu được (CHECK cho qua khi biểu thức là UNKNOWN) | CK18b | Sửa CHECK thành `ThoiHanThang > 0 OR ISNULL(ThoiHanNgay, 0) > 0` | Đã sửa (`Week9Constraints`; CK18b Đạt) |
| 3 | CSDL nhận khoản thu 0 đồng, thiết kế yêu cầu > 0 | CK30b; DB dev có 0 dòng `SoTien = 0` | Đổi CHECK thành `SoTien > 0`, hoặc giữ `>= 0` nếu khuyến mãi 100% tạo khoản thu 0 đồng | Bạn quyết |
| 4 | Đăng ký tại quầy không kiểm tra chồng thời hạn với đăng ký đang hiệu lực | `RegistrationService.cs:115-139` không có bước kiểm tra; DB dev (dữ liệu mẫu) có hội viên 93 với đăng ký 106 (20/11–20/12) và 258 (22/11–22/02) cùng `HieuLuc` | Từ chối hoặc đề nghị ngày bắt đầu nối tiếp như gia hạn | Bạn quyết |
| 5 | Chưa có UNIQUE (MaPhieu, MaHangHoa) và (MaKeHoach, ThuTrongTuan, ThuTu) | Metadata | Thêm 2 chỉ mục UNIQUE; DB dev không có dòng trùng | Đã sửa (`Week9Constraints`; UQ15, UQ16). `PlanSuggestionService.EditAsync` đổi sang lưu hai bước để hoán đổi thứ tự bài không vướng chỉ mục (test trong TrainingFunctionalTests) |
| 6 | Cột trạng thái không có CHECK miền giá trị | Mục 3 | Thêm CHECK cho 17 cột | Bạn quyết (nhiều cột, cần thêm test) |
| 7 | `HO_SO_TAP_LUYEN.DungCu`, `NhomCoUuTien` lưu danh sách cách nhau dấu phẩy (vi phạm 1NF) | Giá trị mẫu: `Dumbbell,Barbell,Machine,Cable,PullUpBar`; `Mông,Đùi trước,Đùi sau` | Tách bảng `HO_SO_DUNG_CU(MaHoSo, MaDungCu)`, `HO_SO_NHOM_CO(MaHoSo, NhomCo)`; hoặc ghi là ngoại lệ có lý do | Bạn quyết |

## 5. Chuẩn hóa 8 bảng thêm sau tuần 3

PK = khóa chính. PTH = phụ thuộc hàm.

| Bảng | Khóa | PTH chính | Dạng chuẩn | Ghi chú |
|---|---|---|---|---|
| CO_SO | PK MaCoSo; khóa dự tuyển (MaDonVi, TenCoSo) | MaCoSo → MaDonVi, TenCoSo, DiaChi | 3NF | |
| DON_VI_SU_DUNG | PK MaDonVi | MaDonVi → TenDonVi, SoDienThoai, Email, Logo, LogoContentType | 3NF | CHECK MaDonVi = 1 giữ đúng một dòng |
| BAO_LUU | PK MaBaoLuu | MaBaoLuu → MaDangKy, NgayBatDau, SoNgay, LyDo, TrangThai, MaNguoiTao, NgayTao, MaNguoiDuyet, NgayDuyet | 3NF | Không lưu tên hội viên, tên gói; lấy qua MaDangKy |
| CA_LAM | PK MaCa; khóa dự tuyển (MaNhanVien, TuLuc) | MaCa → MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, QrHeThong, GhiChu; {TienMatThucDem, TienMatHeThong} → ChenhLech | Chưa đạt 3NF | ChenhLech phụ thuộc bắc cầu qua hai thuộc tính không khóa. DB dev: 0 dòng lệch công thức. Đề xuất cột tính toán `AS (TienMatThucDem - TienMatHeThong) PERSISTED`. TienMatHeThong, QrHeThong là số chốt lúc đóng ca, giữ lại để biên bản ca không đổi khi tra cứu sau |
| CHI_SO_CO_THE | PK MaChiSo; khóa dự tuyển (MaHoiVien, NgayDo) | MaChiSo → MaHoiVien, NgayDo, ChieuCaoCm, CanNangKg | 3NF | BMI không lưu, tính khi hiển thị |
| CHI_TIET_BUOI_TAP | PK MaChiTietBuoiTap; khóa dự tuyển (MaBuoiTap, MaBaiTap, HiepSo) | MaChiTietBuoiTap → MaBuoiTap, MaBaiTap, HiepSo, SoLan, ThoiGianGiay, KhoiLuongKg, ThoiDiem | 3NF | Khối lượng (kg × lần) không lưu, tính khi báo cáo |
| KHUYEN_MAI | PK MaKhuyenMai | MaKhuyenMai → TenKhuyenMai, MaGoiTap, PhanTramGiam, NgayBatDau, NgayKetThuc, TrangThai | 3NF | |
| NHAT_KY_THAO_TAC | PK MaNhatKy | MaNhatKy → MaTaiKhoan, TenDangNhap, ThoiGian, HanhDong, DoiTuong, MaDoiTuong, ChiTiet | 3NF | TenDangNhap là giá trị tại thời điểm thao tác, không phải PTH MaTaiKhoan → TenDangNhap theo thời gian. Không đặt khóa ngoại để nhật ký vẫn đọc được khi tài khoản bị xóa |

Cột thêm vào bảng cũ có liên quan chuẩn hóa:

| Cột | Nhận xét |
|---|---|
| DANG_KY_GOI_TAP.GiaGoc, TongTien | Giá chốt tại thời điểm đăng ký, không phụ thuộc giá hiện tại của GOI_TAP hay phần trăm hiện tại của KHUYEN_MAI (thiết kế tuần 3, 2.5.5) |
| DANG_KY_GOI_TAP.NgayKetThuc | Không suy ra được chỉ từ NgayBatDau và thời hạn gói vì bảo lưu cộng thêm ngày |
| BAI_TAP.HuongDan | Chuỗi JSON (các bước, lỗi thường gặp, nguồn). Ngoại lệ 1NF có chủ ý: luôn đọc và hiển thị nguyên khối, không truy vấn theo từng phần |
| HO_SO_TAP_LUYEN.DungCu, NhomCoUuTien | Vi phạm 1NF, xem mục 4 điểm 7 |

## 6. Quy ước thời gian

| Quy ước | Cột | Nơi ghi |
|---|---|---|
| Giờ Việt Nam (`DateTime.Now` của máy chủ) | `LICH_SU_CHECKIN.ThoiGianVao`, `PHIEU_NHAP_XUAT_KHO.NgayLap`, `PHIEU_NHAP_XUAT_KHO.NgayXacNhan` | `CheckInService.cs:97, 168, 244, 276`; `RegistrationService.cs:451`; `WarehouseService.cs:166, 215, 256` |
| UTC (`DateTime.UtcNow`) | `THANH_TOAN.NgayThanhToan`, `CHI_TIET_BUOI_TAP.ThoiDiem`, `CA_LAM.TuLuc/DenLuc`, `NHAT_KY_THAO_TAC.ThoiGian`, `BAO_LUU.NgayTao/NgayDuyet`, `DU_LIEU_KHUON_MAT.NgayTao`, `KET_QUA_PHAN_TICH_AI.NgayPhanTich` | Các service tương ứng |

`ReportService` xử lý đúng từng quy ước (doanh thu lùi 7 giờ ở dòng 15–16, check-in đọc thẳng ở dòng 31 và 61). Hai quy ước cùng tồn tại là điểm dễ gây sai khi viết truy vấn mới: truy vấn kiểm chứng ở bước 1.8 phải đổi múi giờ cho cột UTC. Đổi về một quy ước cần migration dữ liệu; đề xuất ghi là hạn chế.
