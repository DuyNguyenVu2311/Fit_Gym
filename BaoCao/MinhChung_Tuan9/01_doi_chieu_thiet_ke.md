# Đối chiếu thiết kế tuần 3 và cơ sở dữ liệu cài đặt

Nguồn thiết kế: `BaoCao/BÁO CÁO TUẦN 3.docx`, mục 2.4 (22 lược đồ). Nguồn cài đặt: metadata của `FitGymDev` đọc bằng `database/metadata.sql`. Sinh bằng `database/sinh_tu_dien_du_lieu.py`.

## Tổng hợp

| Hạng mục | Số bảng | Bảng |
|---|---|---|
| Lược đồ tuần 3 giữ nguyên tên | 19 | NHAN_VIEN, HOI_VIEN, GOI_TAP, DANG_KY_GOI_TAP, THANH_TOAN, LICH_SU_CHECKIN, DU_LIEU_KHUON_MAT, DONG_Y_SINH_TRAC_HOC, HANG_HOA, PHIEU_NHAP_XUAT_KHO, CHI_TIET_PHIEU_KHO, THIET_BI, LICH_SU_BAO_TRI, HO_SO_TAP_LUYEN, BAI_TAP, KE_HOACH_TAP_LUYEN, CHI_TIET_KE_HOACH, BUOI_TAP, KET_QUA_PHAN_TICH_AI |
| Lược đồ tuần 3 thay bằng ASP.NET Core Identity | 3 | TAI_KHOAN, VAI_TRO, TAIKHOAN_VAITRO |
| Bảng nghiệp vụ thêm sau tuần 3 | 14 | BAO_LUU, CA_LAM, CHI_SO_CO_THE, CHI_TIET_BUOI_TAP, CHI_TIET_LOI_AI, CO_SO, DON_VI_SU_DUNG, KHUYEN_MAI, MAU_BAI_TAP, MAU_BUOI_TAP, MAU_LICH_TAP, MUC_TIEU_TAP, NHAT_KY_THAO_TAC, THONG_BAO_DA_DOC |
| Bảng Identity | 7 | AspNetRoleClaims, AspNetRoles, AspNetUserClaims, AspNetUserLogins, AspNetUserRoles, AspNetUserTokens, AspNetUsers |
| Tổng số bảng trong CSDL | 40 | 33 bảng nghiệp vụ + 7 bảng Identity |

## Thay bằng Identity

| Lược đồ tuần 3 | Bảng cài đặt | Ghi chú |
|---|---|---|
| TAI_KHOAN(MaTaiKhoan, TenDangNhap, MatKhauBam, Email, SoDienThoai, TrangThai) | AspNetUsers | Id, UserName, PasswordHash, Email, PhoneNumber; thêm TrangThai, PhaiDoiMatKhau. Identity băm mật khẩu và khóa tài khoản sau nhiều lần nhập sai |
| VAI_TRO(MaVaiTro, TenVaiTro) | AspNetRoles | Id, Name |
| TAIKHOAN_VAITRO(MaTaiKhoan, MaVaiTro) | AspNetUserRoles | Khóa ghép (UserId, RoleId) giữ đúng thiết kế |
| HOI_VIEN.MaTaiKhoan, NHAN_VIEN.MaTaiKhoan | Khóa ngoại tới AspNetUsers.Id | UNIQUE: mỗi tài khoản gắn tối đa một hồ sơ mỗi loại |

## Cột thêm vào lược đồ tuần 3

| Bảng | Cột thêm | Migration | Lý do |
|---|---|---|---|
| HOI_VIEN | LaHeThong | DayPassSchema | Vé ngày ghi vào một hội viên hệ thống "Khách vãng lai", không cần hồ sơ |
| GOI_TAP | ThoiHanNgay | DayPassSchema | Vé ngày có thời hạn 1 ngày, không biểu diễn được bằng tháng |
| DANG_KY_GOI_TAP | MaDangKyGoc | AddOnlineRenewalOrigin | Gia hạn online cần biết đăng ký trước đó |
| DANG_KY_GOI_TAP | GiaGoc | Promotions | Lưu giá trước giảm để báo cáo số tiền đã giảm |
| DANG_KY_GOI_TAP | MaKhuyenMai | Promotions | Biết đăng ký nào được áp khuyến mãi nào |
| LICH_SU_CHECKIN | MaSuKien | AddGateEventId | Chống ghi trùng khi thiết bị cửa hoặc mã QR gửi lại cùng sự kiện |
| HO_SO_TAP_LUYEN | CanNangMucTieuKg | OverhaulWorkoutLogging | Bộ câu hỏi lần đầu mở rộng lên 12 câu |
| HO_SO_TAP_LUYEN | DungCu | OverhaulWorkoutLogging | Lọc bài theo dụng cụ hội viên có |
| HO_SO_TAP_LUYEN | NhomCoUuTien | OverhaulWorkoutLogging | Ưu tiên tối đa 3 nhóm cơ khi đề xuất kế hoạch |
| HO_SO_TAP_LUYEN | NoiTap | OverhaulWorkoutLogging | Phân biệt tập ở phòng gym hay tại nhà |
| BAI_TAP | CoTa | OverhaulWorkoutLogging | Bài có tạ bắt buộc nhập kg khi ghi hiệp |
| BAI_TAP | DungCu | OverhaulWorkoutLogging | Lọc bài theo dụng cụ |
| BAI_TAP | LaBaiChinh | OverhaulWorkoutLogging | Xếp bài chính trước bài phụ khi đề xuất |
| BAI_TAP | HuongDan | AddExerciseGuide | Hướng dẫn kỹ thuật có trích nguồn hiển thị trong app |
| KE_HOACH_TAP_LUYEN | NgayDuyet | AddTrainingPlanApprovalTime | Lưu thời điểm hội viên áp dụng kế hoạch |
| KE_HOACH_TAP_LUYEN | PhutCardioMoiBuoi | ? | [CẦN BỔ SUNG LÝ DO] |
| KE_HOACH_TAP_LUYEN | MaMau | ? | [CẦN BỔ SUNG LÝ DO] |
| CHI_TIET_KE_HOACH | SoLanToiDa | ? | [CẦN BỔ SUNG LÝ DO] |
| KET_QUA_PHAN_TICH_AI | Fps | ? | [CẦN BỔ SUNG LÝ DO] |
| KET_QUA_PHAN_TICH_AI | MaHoiVien | ? | [CẦN BỔ SUNG LÝ DO] |
| KET_QUA_PHAN_TICH_AI | SoLanDemTay | ? | [CẦN BỔ SUNG LÝ DO] |
| KET_QUA_PHAN_TICH_AI | ThietBi | ? | [CẦN BỔ SUNG LÝ DO] |

Không lược đồ nào bị bỏ cột.

## Bảng nghiệp vụ thêm sau tuần 3

| Bảng | Lược đồ | Migration | Lý do |
|---|---|---|---|
| BAO_LUU | BAO_LUU(MaBaoLuu, MaDangKy, NgayBatDau, SoNgay, LyDo, TrangThai, MaNguoiTao, NgayTao, MaNguoiDuyet, NgayDuyet) | Freezes | Nghiệp vụ bảo lưu gói được chốt sau tuần 3 (thứ tự bán gói → khuyến mãi → bảo lưu) |
| CA_LAM | CA_LAM(MaCa, MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, ChenhLech, QrHeThong, GhiChu) | ShiftsAndAudit | Chốt ca: đối chiếu tiền mặt và QR hệ thống với tiền nhân viên đếm |
| CHI_SO_CO_THE | CHI_SO_CO_THE(MaChiSo, MaHoiVien, NgayDo, ChieuCaoCm, CanNangKg) | OverhaulWorkoutLogging | Lưu nhiều lần đo cân nặng để vẽ xu hướng ở tab Tiến bộ |
| CHI_TIET_BUOI_TAP | CHI_TIET_BUOI_TAP(MaChiTietBuoiTap, MaBuoiTap, MaBaiTap, HiepSo, SoLan, KhoiLuongKg, ThoiDiem) | OverhaulWorkoutLogging | Ghi từng hiệp (số lần, giây, kg) thay cho chỉ lưu trạng thái buổi |
| CHI_TIET_LOI_AI | CHI_TIET_LOI_AI(MaPhanTich, MaLoi, SoLanLoi) | AiDetailsAndNoticeRead | Đưa số lần bắt từng lỗi tư thế từ file CSV trên điện thoại vào CSDL để truy vấn độ chính xác AI |
| CO_SO | CO_SO(MaCoSo, MaDonVi, TenCoSo, DiaChi) | AddOperatorProfileAndInitialSite | Tách thông tin cơ sở để báo cáo và hóa đơn ghi đúng chi nhánh; phạm vi đồ án giữ 1 cơ sở |
| DON_VI_SU_DUNG | DON_VI_SU_DUNG(MaDonVi, TenDonVi, SoDienThoai, Email, Logo, LogoContentType) | AddOperatorProfileAndInitialSite | Lưu tên, liên hệ, logo của đơn vị dùng phần mềm; CHECK MaDonVi = 1 giữ đúng một dòng |
| KHUYEN_MAI | KHUYEN_MAI(MaKhuyenMai, TenKhuyenMai, MaGoiTap, PhanTramGiam, NgayBatDau, NgayKetThuc, TrangThai) | Promotions | Giảm giá theo % cho gói trong khoảng ngày |
| MAU_BAI_TAP | MAU_BAI_TAP(MaMau, ThuTrongTuan, ThuTu, MaBaiTap) | GoalRulesAndScheduleTemplates | Bài tập theo thứ tự trong từng buổi mẫu |
| MAU_BUOI_TAP | MAU_BUOI_TAP(MaMau, ThuTrongTuan, TenBuoi) | GoalRulesAndScheduleTemplates | Buổi của lịch mẫu (Push, Pull, Upper A...) theo thứ trong tuần |
| MAU_LICH_TAP | MAU_LICH_TAP(MaMau, SoBuoiTuan, TenLich) | GoalRulesAndScheduleTemplates | Lịch mẫu theo số buổi/tuần (1–6) để gợi ý kế hoạch theo lịch tham khảo người dùng chọn |
| MUC_TIEU_TAP | MUC_TIEU_TAP(TenMucTieu, SoLanChinhToiThieu, SoLanChinhToiDa, SoLanPhuToiThieu, SoLanPhuToiDa, SoHiepToiDa, SoBaiToiDa, NghiChinhGiay, NghiPhuGiay, TyLeCardio, PhutCardioToiThieu) | GoalRulesAndScheduleTemplates | Quy tắc rep, set, nghỉ, cardio theo 3 mục tiêu (WHO 2020, ACSM) lưu trong CSDL thay vì hằng số trong mã |
| NHAT_KY_THAO_TAC | NHAT_KY_THAO_TAC(MaNhatKy, MaTaiKhoan, TenDangNhap, ThoiGian, HanhDong, DoiTuong, MaDoiTuong, ChiTiet) | ShiftsAndAudit | Truy vết thao tác có ảnh hưởng tiền và quyền (đăng ký, bán hàng, duyệt bảo lưu) |
| THONG_BAO_DA_DOC | THONG_BAO_DA_DOC(MaHoiVien, MaThongBao, NgayDoc) | AiDetailsAndNoticeRead | Đưa trạng thái đã đọc thông báo từ điện thoại vào CSDL để đồng bộ giữa các máy |
