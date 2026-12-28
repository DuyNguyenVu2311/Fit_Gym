"""Sinh từ điển dữ liệu (xlsx) và bảng đối chiếu thiết kế tuần 3 từ metadata thật của FitGymDev.

Chạy từ thư mục gốc repo:  python database/sinh_tu_dien_du_lieu.py
Đầu ra: BaoCao/MinhChung_CuoiKy/02_TuDienDuLieu.xlsx, BaoCao/MinhChung_CuoiKy/01_doi_chieu_thiet_ke.md
"""
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import docx
from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "BaoCao" / "MinhChung_CuoiKy"
SERVER, DB = r".\SQLEXPRESS", "FitGymDev"

TABLE_DESC = {
    "HOI_VIEN": "Hồ sơ hội viên của phòng tập",
    "NHAN_VIEN": "Hồ sơ nhân viên (Quản lý, Nhân viên)",
    "GOI_TAP": "Danh mục gói tập: 1, 3 tháng và vé ngày",
    "DANG_KY_GOI_TAP": "Mỗi lần hội viên đăng ký hoặc gia hạn một gói",
    "THANH_TOAN": "Khoản thu của đăng ký gói hoặc của phiếu bán hàng",
    "LICH_SU_CHECKIN": "Lượt vào phòng tập (thủ công, mã QR, khuôn mặt)",
    "DU_LIEU_KHUON_MAT": "Vector đặc trưng khuôn mặt dùng để check-in",
    "DONG_Y_SINH_TRAC_HOC": "Lần hội viên đồng ý hoặc rút lại đồng ý dùng dữ liệu khuôn mặt",
    "HANG_HOA": "Mặt hàng bán tại quầy",
    "PHIEU_NHAP_XUAT_KHO": "Phiếu nhập, xuất và phiếu bán hàng",
    "CHI_TIET_PHIEU_KHO": "Dòng hàng của một phiếu kho",
    "THIET_BI": "Thiết bị tập của phòng",
    "LICH_SU_BAO_TRI": "Lần bảo trì một thiết bị",
    "HO_SO_TAP_LUYEN": "Câu trả lời bộ câu hỏi lần đầu của hội viên",
    "BAI_TAP": "Thư viện bài tập",
    "KE_HOACH_TAP_LUYEN": "Kế hoạch tập 4 tuần của hội viên",
    "CHI_TIET_KE_HOACH": "Bài tập theo thứ trong tuần của kế hoạch",
    "BUOI_TAP": "Một buổi tập theo lịch của kế hoạch",
    "KET_QUA_PHAN_TICH_AI": "Kết quả kiểm tra tư thế bằng camera (đếm Reps, độ tin cậy)",
    "CHI_TIET_LOI_AI": "Số lần bắt được từng mã lỗi tư thế trong một lần phân tích AI",
    "CHI_TIET_LAN_TAP_AI": "Số đo của từng lần Squat trong một lần phân tích AI",
    "LOI_TUNG_LAN_AI": "Lỗi và gợi ý tìm thấy ở từng lần Squat (từ luat-1.4)",
    "THONG_BAO_DA_DOC": "Thông báo hội viên đã đọc, đồng bộ giữa các điện thoại",
    "CO_SO": "Cơ sở (chi nhánh) của đơn vị; hiện chỉ có 1 cơ sở",
    "DON_VI_SU_DUNG": "Thông tin đơn vị sử dụng phần mềm (tên, liên hệ, logo)",
    "BAO_LUU": "Yêu cầu bảo lưu gói tập",
    "CA_LAM": "Ca làm và chốt tiền của nhân viên",
    "CHI_SO_CO_THE": "Lần đo chiều cao, cân nặng của hội viên",
    "CHI_TIET_BUOI_TAP": "Một hiệp tập đã ghi trong buổi",
    "KHUYEN_MAI": "Chương trình giảm giá theo gói",
    "NHAT_KY_THAO_TAC": "Nhật ký thao tác nghiệp vụ của nhân viên",
    "HO_SO_DUNG_CU": "Dụng cụ hội viên có sẵn, mỗi dụng cụ một dòng",
    "HO_SO_NHOM_CO_UU_TIEN": "Nhóm cơ hội viên muốn ưu tiên (tối đa 3), mỗi nhóm một dòng",
    "NHAN_SU": "Người làm việc theo ca tại phòng tập (dùng chung tài khoản ca)",
    "LICH_PHAN_CA": "Lịch phân ca: ngày nào, ca nào, ai trực",
    "NHAT_KY_DANG_NHAP": "Lần đăng nhập, đăng xuất, nhập sai mã PIN của nhân viên và quản lý",
    "YEU_CAU_DAT_LAI_MAT_KHAU": "Yêu cầu đặt lại mật khẩu của hội viên, nhân viên xử lý tại quầy",
    "MUC_TIEU_TAP": "Quy tắc Reps, Sets, thời gian nghỉ, cardio cho từng mục tiêu tập",
    "MAU_LICH_TAP": "Lịch tập mẫu theo số buổi mỗi tuần (1 đến 6)",
    "MAU_BUOI_TAP": "Buổi tập trong lịch mẫu (Push, Pull, Legs...)",
    "MAU_BAI_TAP": "Bài tập theo thứ tự trong từng buổi mẫu",
    "BAI_THEM_BUOI_TAP": "Bài hội viên thêm vào một buổi tập, ngoài kế hoạch",
    "CAI_DAT_HOI_VIEN": "Cài đặt riêng của hội viên trong ứng dụng (nhắc nghỉ ngơi, bật dinh dưỡng)",
    "CHECKIN_NGHI_NGOI": "Tự đánh giá mỗi ngày: giấc ngủ, năng lượng, đau cơ, sức khỏe, tâm trạng",
    "CHECKIN_DAU_CO": "Mức đau của từng nhóm cơ trong một lần tự đánh giá",
    "THAM_SO_HE_THONG": "Ngưỡng dùng cho quy tắc gợi ý nghỉ ngơi, có nguồn tham khảo",
    "CAU_HINH_AI_BAI_TAP": "Cấu hình đếm Reps cho bài có kiểm tra tư thế bằng camera",
    "DANH_MUC_LOI_AI": "Luật bắt lỗi tư thế: chỉ số đo, ngưỡng, lời khuyên",
    "BAI_SUA_LOI": "Bài tập sửa cho từng lỗi tư thế",
    "HO_SO_DINH_DUONG": "Mục tiêu dinh dưỡng, ngân sách ngày và tình trạng sức khỏe cần loại trừ",
    "THUC_PHAM": "Thực phẩm và giá trị dinh dưỡng trên 100 g",
    "NOI_BAN": "Nơi bán thực phẩm",
    "GIA_THUC_PHAM": "Giá thực phẩm theo nơi bán và ngày ghi nhận",
    "GIA_RIENG_HOI_VIEN": "Giá thực phẩm do hội viên tự nhập",
    "MON_AN": "Món ăn theo bữa và cách chế biến",
    "CONG_THUC_MON": "Nguyên liệu và khối lượng của món ăn",
    "BUA_AN_GOI_Y": "Món được gợi ý cho hội viên theo ngày và bữa",
    "NGUYEN_LIEU_DA_MUA": "Nguyên liệu hội viên đã đánh dấu mua trong danh sách Đi chợ tuần",
    "NGUONG_AN_TOAN": "Ngưỡng an toàn dinh dưỡng, có nguồn tham khảo",
    "AspNetUsers": "Tài khoản đăng nhập (ASP.NET Core Identity, thay TAI_KHOAN)",
    "AspNetRoles": "Vai trò (Identity, thay VAI_TRO)",
    "AspNetUserRoles": "Gán vai trò cho tài khoản (Identity, thay TAIKHOAN_VAITRO)",
    "AspNetUserClaims": "Claim của tài khoản (Identity, chưa dùng)",
    "AspNetRoleClaims": "Claim của vai trò (Identity, chưa dùng)",
    "AspNetUserLogins": "Đăng nhập ngoài (Identity, chưa dùng)",
    "AspNetUserTokens": "Token của tài khoản (Identity, chưa dùng)",
}

# Mô tả cột. Cột khóa chính và khóa ngoại được mô tả tự động nếu không có ở đây.
COL_DESC = {
    "HoTen": "Họ và tên", "SoDienThoai": "Số điện thoại", "DiaChi": "Địa chỉ", "NgaySinh": "Ngày sinh",
    "GioiTinh": "Giới tính", "GhiChu": "Ghi chú", "MoTa": "Mô tả", "LyDo": "Lý do",
    "LICH_SU_CHECKIN.PhuongThuc": "Cách nhận diện hội viên khi vào", "THANH_TOAN.PhuongThuc": "Hình thức thu tiền",
    "HOI_VIEN.NgayThamGia": "Ngày tạo hồ sơ hội viên",
    "HOI_VIEN.LaHeThong": "1 = hội viên hệ thống \"Khách vãng lai\" dùng cho vé ngày",
    "NHAN_VIEN.ChucVu": "Chức danh hiển thị; quyền lấy từ vai trò Identity",
    "NHAN_VIEN.NgayVaoLam": "Ngày vào làm",
    "GOI_TAP.TenGoi": "Tên gói", "GOI_TAP.ThoiHanThang": "Thời hạn tính theo tháng (0 với vé ngày)",
    "GOI_TAP.ThoiHanNgay": "Thời hạn tính theo ngày (1 với vé ngày, 0 với gói tháng)",
    "GOI_TAP.GiaTien": "Giá niêm yết hiện tại (VND)",
    "DANG_KY_GOI_TAP.NgayBatDau": "Ngày bắt đầu hiệu lực", "DANG_KY_GOI_TAP.NgayKetThuc": "Ngày hết hiệu lực (chốt lúc đăng ký, cộng thêm khi bảo lưu)",
    "DANG_KY_GOI_TAP.TongTien": "Số tiền phải trả sau khuyến mãi, chốt lúc đăng ký",
    "DANG_KY_GOI_TAP.GiaGoc": "Giá gói lúc đăng ký, trước khuyến mãi",
    "DANG_KY_GOI_TAP.MaNhanVien": "Nhân viên lập đăng ký; NULL nếu hội viên gia hạn online",
    "DANG_KY_GOI_TAP.MaDangKyGoc": "Đăng ký trước đó khi đây là lần gia hạn",
    "THANH_TOAN.SoTien": "Số tiền thu (VND)", "THANH_TOAN.NgayThanhToan": "Thời điểm thu (UTC)",
    "THANH_TOAN.MaYeuCau": "Mã yêu cầu duy nhất, chống ghi trùng khi gửi lại",
    "THANH_TOAN.MaNhanVien": "Nhân viên thu tiền; NULL nếu hội viên tự thanh toán QR",
    "LICH_SU_CHECKIN.ThoiGianVao": "Thời điểm vào (giờ Việt Nam, DateTime.Now)",
    "LICH_SU_CHECKIN.MaSuKien": "Mã sự kiện của thiết bị cửa hoặc nonce mã QR, chống gửi lại",
    "DU_LIEU_KHUON_MAT.VectorKhuonMat": "Vector đặc trưng khuôn mặt (nhị phân), không lưu ảnh",
    "DU_LIEU_KHUON_MAT.PhienBanMoHinh": "Tên và phiên bản mô hình nhận diện đã tạo vector",
    "DU_LIEU_KHUON_MAT.NgayTao": "Ngày đăng ký khuôn mặt", "DU_LIEU_KHUON_MAT.DangHoatDong": "1 = đang dùng để check-in",
    "DONG_Y_SINH_TRAC_HOC.NgayDongY": "Ngày đồng ý", "DONG_Y_SINH_TRAC_HOC.NgayRutLai": "Ngày rút lại đồng ý; NULL = còn hiệu lực",
    "DONG_Y_SINH_TRAC_HOC.PhienBanNoiDung": "Phiên bản nội dung điều khoản đã đồng ý",
    "HANG_HOA.TenHang": "Tên mặt hàng", "HANG_HOA.DonViTinh": "Đơn vị tính", "HANG_HOA.GiaBan": "Giá bán (VND)",
    "PHIEU_NHAP_XUAT_KHO.LoaiPhieu": "Loại phiếu", "PHIEU_NHAP_XUAT_KHO.NgayLap": "Thời điểm lập phiếu (giờ Việt Nam)",
    "PHIEU_NHAP_XUAT_KHO.NgayXacNhan": "Thời điểm xác nhận (giờ Việt Nam)", "PHIEU_NHAP_XUAT_KHO.MaNguoiXacNhan": "Nhân viên xác nhận phiếu",
    "CHI_TIET_PHIEU_KHO.SoLuong": "Số lượng", "CHI_TIET_PHIEU_KHO.DonGia": "Đơn giá (VND)",
    "THIET_BI.TenThietBi": "Tên thiết bị", "THIET_BI.PhanLoai": "Nhóm thiết bị", "THIET_BI.NgayMua": "Ngày mua",
    "LICH_SU_BAO_TRI.NgayBaoTri": "Ngày bảo trì", "LICH_SU_BAO_TRI.ChiPhi": "Chi phí bảo trì (VND)",
    "HO_SO_TAP_LUYEN.MucTieu": "Mục tiêu tập", "HO_SO_TAP_LUYEN.TrinhDo": "Kinh nghiệm tập",
    "HO_SO_TAP_LUYEN.SoNgayTuan": "Số buổi tập mỗi tuần", "HO_SO_TAP_LUYEN.SoPhutBuoi": "Thời lượng mỗi buổi (phút)",
    "HO_SO_TAP_LUYEN.DieuKienTap": "Chấn thương, bệnh lý cần lưu ý", "HO_SO_TAP_LUYEN.CanNangMucTieuKg": "Cân nặng mục tiêu (kg)",
    "HO_SO_TAP_LUYEN.DaKhaiBaoDungCu": "1 = hội viên đã trả lời câu hỏi về dụng cụ (kể cả trả lời không có)",
    "HO_SO_DUNG_CU.MaDungCu": "Mã dụng cụ", "HO_SO_NHOM_CO_UU_TIEN.NhomCo": "Nhóm cơ (1 trong 10 nhóm)",
    "LICH_SU_CHECKIN.LyDoVaoLai": "Lý do nhân viên cho vào lại trong vòng 5 phút; NULL với lượt vào bình thường",
    "NHAN_VIEN.CaPhuTrach": "Ca mà tài khoản phụ trách (Sang, Chieu); NULL với quản lý",
    "NHAN_SU.DangLam": "1 = còn làm việc", "LICH_PHAN_CA.Ngay": "Ngày trực", "LICH_PHAN_CA.Ca": "Ca trực",
    "NHAT_KY_DANG_NHAP.ThoiDiem": "Thời điểm (UTC)", "NHAT_KY_DANG_NHAP.DiaChiIp": "Địa chỉ IP của máy đăng nhập",
    "NHAT_KY_DANG_NHAP.VaiTro": "Vai trò chọn khi đăng nhập", "NHAT_KY_DANG_NHAP.KetQua": "Kết quả đăng nhập hoặc đăng xuất",
    "NHAT_KY_DANG_NHAP.NgoaiCa": "1 = đăng nhập ngoài giờ của ca phụ trách",
    "YEU_CAU_DAT_LAI_MAT_KHAU.NgayTao": "Thời điểm gửi yêu cầu", "YEU_CAU_DAT_LAI_MAT_KHAU.NgayXuLy": "Thời điểm xử lý; NULL khi còn chờ",
    "CHI_TIET_BUOI_TAP.LaKhoiDong": "1 = hiệp khởi động, không tính vào khối lượng tập",
    "BAI_SUA_LOI.ThuTu": "Thứ tự gợi ý", "BAI_SUA_LOI.SoHiep": "Số hiệp gợi ý", "BAI_SUA_LOI.SoLan": "Số lần mỗi hiệp",
    "BAI_THEM_BUOI_TAP.SoHiep": "Số hiệp", "BAI_THEM_BUOI_TAP.SoLan": "Số lần mỗi hiệp", "BAI_THEM_BUOI_TAP.NgayThem": "Thời điểm thêm (UTC)",
    "NguonThamKhao": "Nguồn tham khảo", "Nguon": "Nguồn số liệu",
    "CAI_DAT_HOI_VIEN.GioNhacNghiNgoi": "Giờ nhắc tự đánh giá mỗi ngày", "CAI_DAT_HOI_VIEN.BatNhacNghiNgoi": "1 = bật nhắc",
    "CAI_DAT_HOI_VIEN.BatDinhDuong": "1 = hiện phần dinh dưỡng", "CAI_DAT_HOI_VIEN.NgayHoanCheckIn": "Ngày hội viên bấm để sau",
    "CHECKIN_NGHI_NGOI.Ngay": "Ngày đánh giá", "CHECKIN_NGHI_NGOI.GioNgu": "Số giờ ngủ", "CHECKIN_NGHI_NGOI.NangLuong": "Mức năng lượng (1 đến 5)",
    "CHECKIN_NGHI_NGOI.DauCo": "Mức đau cơ chung (1 đến 5)", "CHECKIN_NGHI_NGOI.ThoiDiem": "Thời điểm gửi (UTC)",
    "CHECKIN_NGHI_NGOI.SucKhoe": "Tình trạng sức khỏe (Khoe, Met, Om)", "CHECKIN_NGHI_NGOI.TamTrang": "Tâm trạng (1 đến 5)",
    "CHECKIN_DAU_CO.NhomCo": "Nhóm cơ bị đau", "CHECKIN_DAU_CO.MucDau": "Mức đau (1 đến 5)",
    "THAM_SO_HE_THONG.GiaTri": "Giá trị tham số", "THAM_SO_HE_THONG.DonVi": "Đơn vị",
    "CAU_HINH_AI_BAI_TAP.PhienBanLuat": "Phiên bản bộ luật", "CAU_HINH_AI_BAI_TAP.HuongDanDatMay": "Hướng dẫn đặt máy quay",
    "CAU_HINH_AI_BAI_TAP.NhacThuLai": "Câu nhắc khi không nhận được khung người", "CAU_HINH_AI_BAI_TAP.DoRoToiThieu": "Độ rõ tối thiểu của điểm khớp (0 đến 1)",
    "CAU_HINH_AI_BAI_TAP.CuaSoLamMuot": "Số khung hình lấy trung bình để làm mượt góc", "CAU_HINH_AI_BAI_TAP.GiayMatKhung": "Số giây mất khung người thì nhắc",
    "CAU_HINH_AI_BAI_TAP.GocDung": "Góc khớp coi là đứng thẳng (độ)", "CAU_HINH_AI_BAI_TAP.GocXuong": "Góc khớp coi là đã xuống (độ)",
    "CAU_HINH_AI_BAI_TAP.SoRepLoiToiThieu": "Số Reps mắc lỗi tối thiểu thì mới báo",
    "DANH_MUC_LOI_AI.ThuTu": "Thứ tự kiểm luật trong bài", "DANH_MUC_LOI_AI.TenLoi": "Tên lỗi hiển thị", "DANH_MUC_LOI_AI.ChiSo": "Chỉ số đo dùng cho luật",
    "DANH_MUC_LOI_AI.DonVi": "Đơn vị của chỉ số", "DANH_MUC_LOI_AI.NguongMin": "Ngưỡng dưới; NULL = không xét", "DANH_MUC_LOI_AI.NguongMax": "Ngưỡng trên; NULL = không xét",
    "DANH_MUC_LOI_AI.MucDo": "Mức độ (1 nhẹ, 2 nặng)", "DANH_MUC_LOI_AI.LoiKhuyen": "Lời khuyên khi mắc lỗi", "DANH_MUC_LOI_AI.CauDat": "Câu hiển thị khi đạt",
    "DANH_MUC_LOI_AI.LaGoiY": "1 = gợi ý, không làm rớt lần tập; 0 = lỗi", "DANH_MUC_LOI_AI.MaLoiKem": "Luật chỉ tính ở lần cũng vượt luật này; NULL = tính riêng",
    "DANH_MUC_LOI_AI.ChiSoGoc": "Chỉ số gốc khi luật so giữa các Reps", "DANH_MUC_LOI_AI.SoRepGop": "Số Reps gộp để so sánh", "DANH_MUC_LOI_AI.SoRepToiThieu": "Số Reps tối thiểu để xét luật",
    "HO_SO_DINH_DUONG.MucTieu": "Mục tiêu dinh dưỡng", "HO_SO_DINH_DUONG.HeSoVanDong": "Hệ số vận động để tính năng lượng", "HO_SO_DINH_DUONG.NganSachNgayVnd": "Ngân sách ăn mỗi ngày (VND)",
    "HO_SO_DINH_DUONG.BenhThan": "1 = có bệnh thận", "HO_SO_DINH_DUONG.MangThai": "1 = đang mang thai", "HO_SO_DINH_DUONG.ChoConBu": "1 = đang cho con bú", "HO_SO_DINH_DUONG.BenhNenKhac": "1 = có bệnh nền khác",
    "THUC_PHAM.TenThucPham": "Tên thực phẩm", "THUC_PHAM.NhomNOVA": "Mức chế biến theo thang NOVA (1 đến 4)", "THUC_PHAM.NhomThucPham": "Nhóm thực phẩm",
    "THUC_PHAM.KcalMoi100G": "Năng lượng (kcal/100 g)", "THUC_PHAM.ProteinGMoi100G": "Protein (g/100 g)", "THUC_PHAM.ChatBeoGMoi100G": "Chất béo (g/100 g)",
    "THUC_PHAM.ChatBeoBaoHoaGMoi100G": "Chất béo bão hòa (g/100 g)", "THUC_PHAM.DuongTuDoGMoi100G": "Đường tự do (g/100 g)", "THUC_PHAM.MuoiGMoi100G": "Muối (g/100 g)",
    "THUC_PHAM.CarbGMoi100G": "Tinh bột, đường (g/100 g)", "THUC_PHAM.ChatXoGMoi100G": "Chất xơ (g/100 g)", "THUC_PHAM.KaliMgMoi100G": "Kali (mg/100 g)",
    "THUC_PHAM.LaThitDo": "1 = thịt đỏ", "THUC_PHAM.LaThitCheBien": "1 = thịt chế biến sẵn", "THUC_PHAM.LaCaNhieuThuyNgan": "1 = cá có nhiều thủy ngân",
    "NOI_BAN.TenNoiBan": "Tên nơi bán", "NOI_BAN.LoaiNoiBan": "Loại nơi bán", "NOI_BAN.KhuVuc": "Khu vực",
    "GiaVnd": "Giá (VND)", "KhoiLuongGram": "Khối lượng ứng với giá (g)",
    "GIA_THUC_PHAM.NgayGhiNhan": "Ngày ghi nhận giá", "GIA_THUC_PHAM.LaKhuyenMai": "1 = giá khuyến mãi", "GIA_THUC_PHAM.LaDuLieuMau": "1 = giá mẫu, không phải giá khảo sát",
    "GIA_THUC_PHAM.NguonUrl": "Đường dẫn nguồn giá", "GIA_RIENG_HOI_VIEN.NgayCapNhat": "Ngày hội viên cập nhật",
    "MON_AN.TenMon": "Tên món", "LoaiBua": "Bữa ăn", "MON_AN.CachCheBien": "Cách chế biến",
    "CONG_THUC_MON.SoGram": "Khối lượng nguyên liệu (g)", "CONG_THUC_MON.SoTrung": "Số quả trứng, nếu là trứng", "CONG_THUC_MON.SoPhanCaNhieuThuyNgan": "Số phần cá nhiều thủy ngân",
    "NGUYEN_LIEU_DA_MUA.TuanBatDau": "Thứ Hai của tuần đi chợ", "NGUYEN_LIEU_DA_MUA.NgayMua": "Ngày đánh dấu đã mua",
    "BUA_AN_GOI_Y.Ngay": "Ngày ăn", "BUA_AN_GOI_Y.SoPhan": "Khẩu phần (1 = một phần)",
    "NGUONG_AN_TOAN.GiaTri": "Giá trị ngưỡng", "NGUONG_AN_TOAN.DonVi": "Đơn vị", "NGUONG_AN_TOAN.MucCanhBao": "Mức cảnh báo", "NGUONG_AN_TOAN.DieuKienApDung": "Điều kiện áp dụng",
    "HO_SO_TAP_LUYEN.NoiTap": "Nơi tập",
    "BAI_TAP.TenBaiTap": "Tên bài tập", "BAI_TAP.NhomCoChinh": "Nhóm cơ chính (1 trong 10 nhóm)",
    "BAI_TAP.LinkVideo": "Đường dẫn video hướng dẫn", "BAI_TAP.HoTroAI": "1 = có kiểm tra tư thế bằng camera",
    "BAI_TAP.CoTa": "1 = bài có dùng tạ, khi ghi phải nhập kg", "BAI_TAP.DungCu": "Mã dụng cụ cần cho bài",
    "BAI_TAP.LaBaiChinh": "1 = bài chính (compound) được xếp trước",
    "BAI_TAP.HuongDan": "Hướng dẫn có trích nguồn (JSON: các bước, lỗi thường gặp, nguồn)",
    "KE_HOACH_TAP_LUYEN.TenKeHoach": "Tên kế hoạch", "KE_HOACH_TAP_LUYEN.NgayBatDau": "Ngày bắt đầu",
    "KE_HOACH_TAP_LUYEN.NgayKetThuc": "Ngày kết thúc", "KE_HOACH_TAP_LUYEN.NgayDuyet": "Thời điểm hội viên áp dụng kế hoạch",
    "CHI_TIET_KE_HOACH.ThuTrongTuan": "Thứ trong tuần (1 = Thứ Hai)", "CHI_TIET_KE_HOACH.ThuTu": "Thứ tự bài trong ngày",
    "CHI_TIET_KE_HOACH.SoHiep": "Số hiệp", "CHI_TIET_KE_HOACH.SoLan": "Số lần mỗi hiệp",
    "CHI_TIET_KE_HOACH.NghiGiay": "Thời gian nghỉ giữa hiệp (giây)",
    "BUOI_TAP.NgayTap": "Ngày tập theo lịch", "BUOI_TAP.ThoiLuongPhut": "Thời lượng thực tế (phút)",
    "KET_QUA_PHAN_TICH_AI.SoLanDemDuoc": "Số lần app đếm được", "KET_QUA_PHAN_TICH_AI.NhanXet": "Mã lỗi tư thế và nhận xét",
    "KET_QUA_PHAN_TICH_AI.DoTinCay": "Độ tin cậy trung bình của điểm khớp (0–1)", "KET_QUA_PHAN_TICH_AI.NgayPhanTich": "Thời điểm phân tích",
    "KET_QUA_PHAN_TICH_AI.PhienBanMoHinh": "Phiên bản mô hình tư thế",
    "KET_QUA_PHAN_TICH_AI.MaHoiVien": "Hội viên sở hữu lần tập thử (để trống khi có buổi tập)",
    "KET_QUA_PHAN_TICH_AI.SoLanDemTay": "Số lần hội viên tự đếm, dùng đối chiếu độ chính xác",
    "KET_QUA_PHAN_TICH_AI.Fps": "Số khung hình mỗi giây khi phân tích", "KET_QUA_PHAN_TICH_AI.ThietBi": "Thiết bị chạy phân tích",
    "CHI_TIET_LOI_AI.MaPhanTich": "Lần phân tích AI", "CHI_TIET_LOI_AI.MaLoi": "Mã luật tư thế (SQ-DEPTH, PU-SAG...)",
    "CHI_TIET_LOI_AI.SoLanLoi": "Số lần bị bắt lỗi theo mã",
    "KET_QUA_PHAN_TICH_AI.NoiDau": "Câu trả lời: thấy đau ở đâu (để trống khi bỏ qua)",
    "KET_QUA_PHAN_TICH_AI.NoiMoi": "Câu trả lời: mỏi nhất ở đâu (để trống khi bỏ qua)",
    "HO_SO_TAP_LUYEN.HanMucTieu": "Ngày hội viên muốn đạt mục tiêu",
    "CHI_TIET_LAN_TAP_AI.MaPhanTich": "Lần phân tích AI", "CHI_TIET_LAN_TAP_AI.LanThu": "Thứ tự lần trong hiệp",
    "CHI_TIET_LAN_TAP_AI.GocGoi": "Góc gối nhỏ nhất của lần đó (độ)",
    "CHI_TIET_LAN_TAP_AI.GocThan": "Góc thân so với phương thẳng đứng ở đáy (độ), trống khi không đo được",
    "CHI_TIET_LAN_TAP_AI.TiLeNhacGot": "Độ nâng gót so với mũi chân ở đáy chia cho chiều dài chân (từ luat-1.3; bản ghi cũ chia cho chiều cao thân), trống khi không đo được",
    "CHI_TIET_LAN_TAP_AI.GiayXuong": "Thời gian từ lúc đứng đến đáy (giây), trống khi máy không thấy người lúc bắt đầu xuống",
    "CHI_TIET_LAN_TAP_AI.GocOngChan": "Góc ngả ống chân về phía mũi chân so với phương thẳng đứng (độ), trống khi quay chính diện hoặc bản ghi trước luat-1.4",
    "CHI_TIET_LAN_TAP_AI.Dat": "1 = lần này không có lỗi theo luật đang dùng (gợi ý không tính là lỗi)",
    "LOI_TUNG_LAN_AI.MaPhanTich": "Lần phân tích AI", "LOI_TUNG_LAN_AI.LanThu": "Lần tập có lỗi hoặc gợi ý đó",
    "LOI_TUNG_LAN_AI.MaLoi": "Mã luật tư thế; là lỗi hay gợi ý xem DANH_MUC_LOI_AI.LaGoiY",
    "THONG_BAO_DA_DOC.MaHoiVien": "Hội viên đã đọc", "THONG_BAO_DA_DOC.MaThongBao": "Mã thông báo (payment-, registration-, plan- kèm mã)",
    "THONG_BAO_DA_DOC.NgayDoc": "Thời điểm đánh dấu đã đọc (UTC)",
    "MUC_TIEU_TAP.TenMucTieu": "Tên mục tiêu (Tăng cơ, Giảm mỡ, Duy trì sức khỏe)",
    "MUC_TIEU_TAP.SoLanChinhToiThieu": "Rep tối thiểu bài Compound", "MUC_TIEU_TAP.SoLanChinhToiDa": "Rep tối đa bài Compound",
    "MUC_TIEU_TAP.SoLanPhuToiThieu": "Rep tối thiểu bài Isolation", "MUC_TIEU_TAP.SoLanPhuToiDa": "Rep tối đa bài Isolation",
    "MUC_TIEU_TAP.SoHiepToiDa": "Số set khi đủ thời gian (thiếu giờ giảm về 2)", "MUC_TIEU_TAP.SoBaiToiDa": "Số bài tối đa mỗi buổi",
    "MUC_TIEU_TAP.NghiChinhGiay": "Nghỉ giữa set bài Compound (giây)", "MUC_TIEU_TAP.NghiPhuGiay": "Nghỉ giữa set bài Isolation (giây)",
    "MUC_TIEU_TAP.TyLeCardio": "Phần trăm thời gian buổi dành cho cardio", "MUC_TIEU_TAP.PhutCardioToiThieu": "Số phút cardio tối thiểu mỗi buổi",
    "MAU_LICH_TAP.SoBuoiTuan": "Số buổi tập mỗi tuần của lịch (1–6)", "MAU_LICH_TAP.TenLich": "Tên lịch, ví dụ Push/Pull/Legs 3 buổi",
    "MAU_BUOI_TAP.TenBuoi": "Tên buổi: Push, Pull, Legs, Upper A, Full Body B...",
    "CHI_TIET_KE_HOACH.SoLanToiDa": "Số lần tối đa mỗi hiệp (khoảng rep SoLan–SoLanToiDa)",
    "KE_HOACH_TAP_LUYEN.PhutCardioMoiBuoi": "Số phút cardio cuối mỗi buổi theo mục tiêu",
    "KE_HOACH_TAP_LUYEN.MaMau": "Lịch mẫu sinh ra kế hoạch (lấy tên buổi từ MAU_BUOI_TAP); NULL với kế hoạch trước 17/12/2026",
    "HO_SO_TAP_LUYEN.MucTieu": "Mục tiêu tập, khóa ngoại tới MUC_TIEU_TAP",
    "CO_SO.TenCoSo": "Tên cơ sở", "DON_VI_SU_DUNG.TenDonVi": "Tên đơn vị", "DON_VI_SU_DUNG.Email": "Email liên hệ",
    "DON_VI_SU_DUNG.Logo": "Ảnh logo (nhị phân)", "DON_VI_SU_DUNG.LogoContentType": "Kiểu MIME của logo",
    "BAO_LUU.NgayBatDau": "Ngày bắt đầu bảo lưu", "BAO_LUU.SoNgay": "Số ngày bảo lưu", "BAO_LUU.MaNguoiTao": "Nhân viên tạo yêu cầu; NULL khi hội viên tự gửi",
    "BAO_LUU.NgayTao": "Thời điểm tạo", "BAO_LUU.MaNguoiDuyet": "Nhân viên duyệt; NULL khi chưa duyệt",
    "BAO_LUU.NgayDuyet": "Thời điểm duyệt hoặc từ chối",
    "CA_LAM.TuLuc": "Bắt đầu ca (UTC)", "CA_LAM.DenLuc": "Kết thúc ca (UTC)",
    "CA_LAM.TienMatHeThong": "Tiền mặt hệ thống ghi nhận trong ca", "CA_LAM.TienMatThucDem": "Tiền mặt nhân viên đếm được",
    "CA_LAM.ChenhLech": "Cột tính: TienMatThucDem − TienMatHeThong, SQL Server tự tính", "CA_LAM.QrHeThong": "Tiền QR hệ thống ghi nhận trong ca",
    "CHI_SO_CO_THE.NgayDo": "Ngày đo", "CHI_SO_CO_THE.ChieuCaoCm": "Chiều cao (cm)", "CHI_SO_CO_THE.CanNangKg": "Cân nặng (kg)",
    "CHI_TIET_BUOI_TAP.HiepSo": "Số thứ tự hiệp", "CHI_TIET_BUOI_TAP.SoLan": "Số lần đã tập",
    "CHI_TIET_BUOI_TAP.KhoiLuongKg": "Mức tạ (kg)",
    "CHI_TIET_BUOI_TAP.ThoiDiem": "Thời điểm ghi hiệp (UTC)",
    "KHUYEN_MAI.TenKhuyenMai": "Tên chương trình", "KHUYEN_MAI.PhanTramGiam": "Phần trăm giảm",
    "KHUYEN_MAI.NgayBatDau": "Ngày bắt đầu", "KHUYEN_MAI.NgayKetThuc": "Ngày kết thúc",
    "NHAT_KY_THAO_TAC.MaTaiKhoan": "Tài khoản thao tác (lưu giá trị, không khóa ngoại để nhật ký còn khi tài khoản bị xóa)",
    "NHAT_KY_THAO_TAC.TenDangNhap": "Tên đăng nhập lúc thao tác", "NHAT_KY_THAO_TAC.ThoiGian": "Thời điểm (UTC)",
    "NHAT_KY_THAO_TAC.HanhDong": "Tên thao tác", "NHAT_KY_THAO_TAC.DoiTuong": "Loại đối tượng bị tác động",
    "NHAT_KY_THAO_TAC.MaDoiTuong": "Mã đối tượng", "NHAT_KY_THAO_TAC.ChiTiet": "Nội dung chi tiết",
    "AspNetUsers.TrangThai": "Trạng thái tài khoản", "AspNetUsers.PhaiDoiMatKhau": "1 = phải đổi mật khẩu ở lần đăng nhập tới",
    "AspNetUsers.UserName": "Tên đăng nhập", "AspNetUsers.PasswordHash": "Mật khẩu đã băm (PBKDF2 của Identity)",
    "AspNetUsers.PhoneNumber": "Số điện thoại", "AspNetUsers.Email": "Email",
    "AspNetUsers.LockoutEnd": "Thời điểm hết khóa tài khoản", "AspNetUsers.AccessFailedCount": "Số lần nhập sai mật khẩu liên tiếp",
    "AspNetRoles.Name": "Tên vai trò (QuanLy, NhanVien, HoiVien)",
}

# Miền giá trị lấy từ lớp hằng trong src/FitGym.Application; CSDL giữ cùng danh sách bằng CHECK (migration BusinessDomainsAndProfileLists, 23/12/2026).
DOMAIN = {
    "HOI_VIEN.TrangThai": "HoatDong, NgungHoatDong (MemberStatuses)",
    "HOI_VIEN.GioiTinh": "Nam, Nữ, Khác hoặc NULL",
    "NHAN_VIEN.TrangThai": "HoatDong, NgungHoatDong",
    "AspNetUsers.TrangThai": "HoatDong, NgungHoatDong",
    "GOI_TAP.TrangThai": "HoatDong, NgungHoatDong (PackageStatuses)",
    "DANG_KY_GOI_TAP.TrangThai": "ChoThanhToan, HieuLuc, DaHuy (RegistrationStatuses)",
    "THANH_TOAN.TrangThai": "ChoThanhToan, ThanhCong, ThatBai (PaymentStatuses)",
    "THANH_TOAN.PhuongThuc": "TienMat, QR (PaymentMethods)",
    "LICH_SU_CHECKIN.TrangThai": "ThanhCong, NhanDienThatBai (CheckInStatuses)",
    "LICH_SU_CHECKIN.PhuongThuc": "ThuCong, MaQR, KhuonMat (CheckInMethods)",
    "HANG_HOA.TrangThai": "HoatDong, NgungHoatDong (GoodsStatuses)",
    "PHIEU_NHAP_XUAT_KHO.LoaiPhieu": "Nhap, Xuat, Ban (DocumentTypes)",
    "PHIEU_NHAP_XUAT_KHO.TrangThai": "DaXacNhan, ChoThanhToan, DaHuy; BanNhap, DangXacNhan chỉ còn ở dữ liệu cũ (DocumentStatuses)",
    "THIET_BI.TrangThai": "HoatDong, DangBaoTri, NgungSuDung (EquipmentStatuses)",
    "KE_HOACH_TAP_LUYEN.TrangThai": "DeXuat, DangApDung, DaKetThuc (PlanStatuses)",
    "BUOI_TAP.TrangThai": "DaLenLich, HoanThanh (SessionStatuses)",
    "BAO_LUU.TrangThai": "ChoDuyet, DaDuyet, TuChoi (FreezeStatuses)",
    "KHUYEN_MAI.TrangThai": "HoatDong, DaDung (PromotionStatuses)",
    "HO_SO_TAP_LUYEN.MucTieu": "Giảm mỡ, Tăng cơ, Duy trì sức khỏe (khóa ngoại tới MUC_TIEU_TAP)",
    "HO_SO_TAP_LUYEN.TrinhDo": "Mới bắt đầu, Trung bình, Nâng cao (OnboardingOptions)",
    "HO_SO_TAP_LUYEN.NoiTap": "PhongGym, TaiNha hoặc NULL",
    "BAI_TAP.NhomCoChinh": "10 nhóm cơ trong MuscleGroups.All",
}

# Nhóm nghiệp vụ, dùng chung cho từ điển, ERD và phần chuẩn hóa. A–E: quản lý kinh doanh. F–H: hỗ trợ hội viên.
AREAS = {
    "A. Hội viên và gói tập": ["HOI_VIEN", "GOI_TAP", "KHUYEN_MAI", "DANG_KY_GOI_TAP", "BAO_LUU", "LICH_SU_CHECKIN", "DU_LIEU_KHUON_MAT", "DONG_Y_SINH_TRAC_HOC"],
    "B. Thu tiền và ca làm": ["THANH_TOAN", "CA_LAM", "LICH_PHAN_CA", "NHAN_SU"],
    "C. Kho và bán hàng": ["HANG_HOA", "PHIEU_NHAP_XUAT_KHO", "CHI_TIET_PHIEU_KHO"],
    "D. Thiết bị và cơ sở": ["THIET_BI", "LICH_SU_BAO_TRI", "DON_VI_SU_DUNG", "CO_SO"],
    "E. Tài khoản và nhật ký": ["NHAN_VIEN", "NHAT_KY_THAO_TAC", "NHAT_KY_DANG_NHAP", "YEU_CAU_DAT_LAI_MAT_KHAU"],
    "F. Tập luyện và nghỉ ngơi": ["HO_SO_TAP_LUYEN", "HO_SO_DUNG_CU", "HO_SO_NHOM_CO_UU_TIEN", "BAI_TAP", "MUC_TIEU_TAP", "MAU_LICH_TAP", "MAU_BUOI_TAP", "MAU_BAI_TAP",
                                  "KE_HOACH_TAP_LUYEN", "CHI_TIET_KE_HOACH", "BUOI_TAP", "CHI_TIET_BUOI_TAP", "BAI_THEM_BUOI_TAP", "CHI_SO_CO_THE",
                                  "CHECKIN_NGHI_NGOI", "CHECKIN_DAU_CO", "THAM_SO_HE_THONG", "CAI_DAT_HOI_VIEN", "THONG_BAO_DA_DOC"],
    "G. Kiểm tra tư thế bằng AI": ["CAU_HINH_AI_BAI_TAP", "DANH_MUC_LOI_AI", "BAI_SUA_LOI", "KET_QUA_PHAN_TICH_AI", "CHI_TIET_LOI_AI", "CHI_TIET_LAN_TAP_AI", "LOI_TUNG_LAN_AI"],
    "H. Dinh dưỡng": ["HO_SO_DINH_DUONG", "THUC_PHAM", "NOI_BAN", "GIA_THUC_PHAM", "GIA_RIENG_HOI_VIEN", "MON_AN", "CONG_THUC_MON", "BUA_AN_GOI_Y", "NGUYEN_LIEU_DA_MUA", "NGUONG_AN_TOAN"],
}
AREA_OF = {t: a for a, ts in AREAS.items() for t in ts}
MIGRATION_OF_TABLE = {
    "CO_SO": "AddOperatorProfileAndInitialSite", "DON_VI_SU_DUNG": "AddOperatorProfileAndInitialSite",
    "BAO_LUU": "Freezes", "CA_LAM": "ShiftsAndAudit", "NHAT_KY_THAO_TAC": "ShiftsAndAudit",
    "CHI_SO_CO_THE": "OverhaulWorkoutLogging", "CHI_TIET_BUOI_TAP": "OverhaulWorkoutLogging", "KHUYEN_MAI": "Promotions",
    "CHI_TIET_LOI_AI": "AiDetailsAndNoticeRead", "THONG_BAO_DA_DOC": "AiDetailsAndNoticeRead",
    "MUC_TIEU_TAP": "GoalRulesAndScheduleTemplates", "MAU_LICH_TAP": "GoalRulesAndScheduleTemplates",
    "MAU_BUOI_TAP": "GoalRulesAndScheduleTemplates", "MAU_BAI_TAP": "GoalRulesAndScheduleTemplates",
    **dict.fromkeys(["CAU_HINH_AI_BAI_TAP", "DANH_MUC_LOI_AI", "BAI_SUA_LOI", "BAI_THEM_BUOI_TAP"], "AiRulesCatalog"),
    **dict.fromkeys(["CAI_DAT_HOI_VIEN", "CHECKIN_NGHI_NGOI", "THAM_SO_HE_THONG"], "ProgressRecovery"),
    **dict.fromkeys(["HO_SO_DINH_DUONG", "MON_AN", "NGUONG_AN_TOAN", "NOI_BAN", "THUC_PHAM", "BUA_AN_GOI_Y", "CONG_THUC_MON", "GIA_RIENG_HOI_VIEN", "GIA_THUC_PHAM"], "NutritionTables"),
    **dict.fromkeys(["CHECKIN_DAU_CO", "YEU_CAU_DAT_LAI_MAT_KHAU"], "Swarm19DailyCheckInAndAccount"),
    **dict.fromkeys(["NHAN_SU", "NHAT_KY_DANG_NHAP", "LICH_PHAN_CA"], "StaffPinAndShiftRoster"),
    **dict.fromkeys(["HO_SO_DUNG_CU", "HO_SO_NHOM_CO_UU_TIEN"], "BusinessDomainsAndProfileLists"),
    "CHI_TIET_LAN_TAP_AI": "AiRepDetailsAndGoalDeadline", "LOI_TUNG_LAN_AI": "AiRepFaults", "NGUYEN_LIEU_DA_MUA": "BoughtFoods",
}
REASON_NEW_TABLE = {
    "CO_SO": "Tách thông tin cơ sở để báo cáo và hóa đơn ghi đúng chi nhánh; phạm vi đồ án giữ 1 cơ sở",
    "DON_VI_SU_DUNG": "Lưu tên, liên hệ, logo của đơn vị dùng phần mềm; CHECK MaDonVi = 1 giữ đúng một dòng",
    "BAO_LUU": "Nghiệp vụ bảo lưu gói được chốt sau tuần 3 (thứ tự bán gói → khuyến mãi → bảo lưu)",
    "CA_LAM": "Chốt ca: đối chiếu tiền mặt và QR hệ thống với tiền nhân viên đếm",
    "NHAT_KY_THAO_TAC": "Truy vết thao tác có ảnh hưởng tiền và quyền (đăng ký, bán hàng, duyệt bảo lưu)",
    "CHI_SO_CO_THE": "Lưu nhiều lần đo cân nặng để vẽ xu hướng ở tab Tiến bộ",
    "CHI_TIET_BUOI_TAP": "Ghi từng hiệp (số lần, giây, kg) thay cho chỉ lưu trạng thái buổi",
    "KHUYEN_MAI": "Giảm giá theo % cho gói trong khoảng ngày",
    "CHI_TIET_LOI_AI": "Đưa số lần bắt từng lỗi tư thế từ file CSV trên điện thoại vào CSDL để truy vấn độ chính xác AI",
    "CHI_TIET_LAN_TAP_AI": "Lưu số đo từng lần Squat để xem lại lịch sử và truy vấn, không chỉ lưu tổng số lỗi",
    "LOI_TUNG_LAN_AI": "Lưu tên lỗi của từng lần, để truy vấn được lần nào sai gì thay vì chỉ biết đạt hay không",
    "THONG_BAO_DA_DOC": "Đưa trạng thái đã đọc thông báo từ điện thoại vào CSDL để đồng bộ giữa các máy",
    "MUC_TIEU_TAP": "Quy tắc rep, set, nghỉ, cardio theo 3 mục tiêu (WHO 2020, ACSM) lưu trong CSDL thay vì hằng số trong mã",
    "MAU_LICH_TAP": "Lịch mẫu theo số buổi/tuần (1–6) để gợi ý kế hoạch theo lịch tham khảo người dùng chọn",
    "MAU_BUOI_TAP": "Buổi của lịch mẫu (Push, Pull, Upper A...) theo thứ trong tuần",
    "MAU_BAI_TAP": "Bài tập theo thứ tự trong từng buổi mẫu",
    "HO_SO_DUNG_CU": "Tách từ cột HO_SO_TAP_LUYEN.DungCu lưu danh sách cách nhau dấu phẩy, để đạt 1NF",
    "HO_SO_NHOM_CO_UU_TIEN": "Tách từ cột HO_SO_TAP_LUYEN.NhomCoUuTien lưu danh sách cách nhau dấu phẩy, để đạt 1NF",
    "NHAN_SU": "Hai tài khoản ca dùng chung, cần biết người thật đứng quầy khi tiền lệch",
    "LICH_PHAN_CA": "Truy ra người trực của từng ca khi đối chiếu chênh lệch tiền",
    "NHAT_KY_DANG_NHAP": "Theo dõi đăng nhập bằng mã PIN, khóa khi nhập sai nhiều lần",
    "YEU_CAU_DAT_LAI_MAT_KHAU": "Hội viên quên mật khẩu gửi yêu cầu, nhân viên xử lý tại quầy",
    "CAU_HINH_AI_BAI_TAP": "Đưa cấu hình đếm Reps từ file JSON vào CSDL",
    "DANH_MUC_LOI_AI": "Đưa luật bắt lỗi tư thế từ file JSON vào CSDL, có nguồn tham khảo từng luật",
    "BAI_SUA_LOI": "Gợi ý bài sửa theo lỗi, thay cho danh sách viết cứng trong mã",
    "BAI_THEM_BUOI_TAP": "Hội viên thêm bài sửa vào buổi tập mà không đổi kế hoạch",
    "CAI_DAT_HOI_VIEN": "Đưa cài đặt từ điện thoại vào CSDL để dùng chung giữa các máy",
    "CHECKIN_NGHI_NGOI": "Có dữ liệu để gợi ý giảm khối lượng tập khi hội viên mệt",
    "CHECKIN_DAU_CO": "Ghi mức đau theo từng nhóm cơ",
    "THAM_SO_HE_THONG": "Ngưỡng của quy tắc nghỉ ngơi sửa được bằng SQL, có nguồn",
    "HO_SO_DINH_DUONG": "Đầu vào để tính năng lượng và loại trừ nhóm không nên nhận gợi ý",
    "THUC_PHAM": "Bảng thành phần dinh dưỡng", "NOI_BAN": "Phân biệt giá theo nơi bán", "GIA_THUC_PHAM": "Tính chi phí món ăn",
    "GIA_RIENG_HOI_VIEN": "Hội viên nhập giá thật nơi mình mua", "MON_AN": "Danh mục món để gợi ý", "CONG_THUC_MON": "Tính dinh dưỡng và chi phí món từ nguyên liệu",
    "NGUYEN_LIEU_DA_MUA": "Dấu đã mua trong danh sách Đi chợ còn nguyên khi mở lại app hoặc đổi máy",
    "BUA_AN_GOI_Y": "Lưu thực đơn đã gợi ý theo ngày và bữa", "NGUONG_AN_TOAN": "Ngưỡng cảnh báo dinh dưỡng, có nguồn",
}
REASON_NEW_COL = {
    "HOI_VIEN.LaHeThong": ("DayPassSchema", "Vé ngày ghi vào một hội viên hệ thống \"Khách vãng lai\", không cần hồ sơ"),
    "GOI_TAP.ThoiHanNgay": ("DayPassSchema", "Vé ngày có thời hạn 1 ngày, không biểu diễn được bằng tháng"),
    "DANG_KY_GOI_TAP.MaDangKyGoc": ("AddOnlineRenewalOrigin", "Gia hạn online cần biết đăng ký trước đó"),
    "DANG_KY_GOI_TAP.GiaGoc": ("Promotions", "Lưu giá trước giảm để báo cáo số tiền đã giảm"),
    "DANG_KY_GOI_TAP.MaKhuyenMai": ("Promotions", "Biết đăng ký nào được áp khuyến mãi nào"),
    "LICH_SU_CHECKIN.MaSuKien": ("AddGateEventId", "Chống ghi trùng khi thiết bị cửa hoặc mã QR gửi lại cùng sự kiện"),
    "KE_HOACH_TAP_LUYEN.NgayDuyet": ("AddTrainingPlanApprovalTime", "Lưu thời điểm hội viên áp dụng kế hoạch"),
    "HO_SO_TAP_LUYEN.CanNangMucTieuKg": ("OverhaulWorkoutLogging", "Bộ câu hỏi lần đầu mở rộng lên 12 câu"),
    "HO_SO_TAP_LUYEN.DaKhaiBaoDungCu": ("BusinessDomainsAndProfileLists", "Phân biệt chưa trả lời với trả lời không có dụng cụ"),
    "LICH_SU_CHECKIN.LyDoVaoLai": ("BusinessDomainsAndProfileLists", "Chặn vào lại trong 5 phút; nhân viên cho qua thì phải ghi lý do"),
    "NHAN_VIEN.CaPhuTrach": ("StaffPinAndShiftRoster", "Mỗi tài khoản nhân viên gắn với một ca"),
    "KE_HOACH_TAP_LUYEN.PhutCardioMoiBuoi": ("GoalRulesAndScheduleTemplates", "Số phút cardio theo mục tiêu tập"),
    "KE_HOACH_TAP_LUYEN.MaMau": ("PlanScheduleTemplate", "Biết kế hoạch sinh từ lịch mẫu nào"),
    "CHI_TIET_KE_HOACH.SoLanToiDa": ("GoalRulesAndScheduleTemplates", "Kế hoạch ghi khoảng Reps, không chỉ một số"),
    "KET_QUA_PHAN_TICH_AI.MaHoiVien": ("AiDetailsAndNoticeRead", "Lần tập thử không thuộc buổi tập nào"),
    "KET_QUA_PHAN_TICH_AI.SoLanDemTay": ("AiDetailsAndNoticeRead", "Đối chiếu số app đếm với số đếm tay"),
    "KET_QUA_PHAN_TICH_AI.Fps": ("AiDetailsAndNoticeRead", "Theo dõi tốc độ xử lý trên từng thiết bị"),
    "KET_QUA_PHAN_TICH_AI.ThietBi": ("AiDetailsAndNoticeRead", "Biết kết quả chạy trên thiết bị nào"),
    "KET_QUA_PHAN_TICH_AI.NoiDau": ("AiRepDetailsAndGoalDeadline", "Hội viên báo chỗ đau sau hiệp Squat"),
    "KET_QUA_PHAN_TICH_AI.NoiMoi": ("AiRepDetailsAndGoalDeadline", "Hội viên báo nhóm cơ mỏi nhất sau hiệp Squat"),
    "HO_SO_TAP_LUYEN.HanMucTieu": ("AiRepDetailsAndGoalDeadline", "Hội viên đặt hạn cho mục tiêu tập"),
    "HO_SO_TAP_LUYEN.NoiTap": ("OverhaulWorkoutLogging", "Phân biệt tập ở phòng gym hay tại nhà"),
    "BAI_TAP.CoTa": ("OverhaulWorkoutLogging", "Bài có tạ bắt buộc nhập kg khi ghi hiệp"),
    "BAI_TAP.DungCu": ("OverhaulWorkoutLogging", "Lọc bài theo dụng cụ"),
    "BAI_TAP.LaBaiChinh": ("OverhaulWorkoutLogging", "Xếp bài chính trước bài phụ khi đề xuất"),
    "BAI_TAP.HuongDan": ("AddExerciseGuide", "Hướng dẫn kỹ thuật có trích nguồn hiển thị trong app"),
}


def load_meta():
    # -u ghi UTF-16 ra file: xuất UTF-8 ra stdout bị sqlcmd cắt đôi ký tự tiếng Việt khi JSON dài.
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "meta.txt"
        subprocess.run(["sqlcmd", "-S", SERVER, "-E", "-C", "-d", DB, "-i", str(ROOT / "database" / "metadata.sql"), "-y", "0", "-u", "-o", str(out)], check=True)
        raw = out.read_text(encoding="utf-16")
    tables = json.loads(raw[raw.index("[{"): raw.rindex("}]") + 2])
    return [t for t in tables if t["bang"] != "__EFMigrationsHistory"]


def load_week3():
    d = docx.Document(str(ROOT / "BaoCao" / "BÁO CÁO TUẦN 3.docx"))
    out = {}
    for p in d.paragraphs:
        m = re.match(r"^([A-Z_]+)\((.*)\)\.$", p.text.strip())
        if m:
            out[m.group(1)] = [c.strip() for c in m.group(2).split(",")]
    return out


def sql_type(c):
    k = c["kieu"]
    if k in ("nvarchar", "nchar"):
        return f"{k}({'max' if c['dai'] == -1 else c['dai'] // 2})"
    if k in ("varchar", "varbinary"):
        return f"{k}({'max' if c['dai'] == -1 else c['dai']})"
    if k == "decimal":
        return f"decimal({c['p']},{c['s']})"
    return k


def group_of(name, week3):
    if name.startswith("AspNet"):
        return "Identity"
    return "Thiết kế tuần 3" if name in week3 else "Mới sau tuần 3"


def col_desc(t, c):
    key = f"{t}.{c['cot']}"
    if key in COL_DESC:
        return COL_DESC[key]
    if c["cot"] in COL_DESC:
        return COL_DESC[c["cot"]]
    if c["pk"]:
        return "Khóa chính, tự tăng" if c["laIdentity"] else "Khóa chính"
    if c.get("fk"):
        return f"Tham chiếu {c['fk'].split('.')[0]}"
    if c["cot"] == "TrangThai":
        return "Trạng thái"
    if t.startswith("AspNet"):
        return "Cột chuẩn của ASP.NET Core Identity"
    return ""


def checks_for(t, col):
    return "; ".join(ck["dk"] for ck in t.get("checks") or [] if f"[{col}]" in ck["dk"])


def write_xlsx(meta, week3, path):
    wb = Workbook()
    head_fill = PatternFill("solid", fgColor="D9D9D9")
    wrap = Alignment(wrap_text=True, vertical="top")

    def sheet(ws, header, rows, widths):
        ws.append(header)
        for r in rows:
            ws.append(r)
        for i, w in enumerate(widths, 1):
            ws.column_dimensions[get_column_letter(i)].width = w
        for cell in ws[1]:
            cell.font, cell.fill = Font(bold=True), head_fill
        for row in ws.iter_rows(min_row=2):
            for cell in row:
                cell.alignment = wrap
        ws.freeze_panes = "A2"

    order = sorted(meta, key=lambda t: (AREA_OF.get(t["bang"], "I"), t["bang"]))
    sheet(wb.active, ["STT", "Bảng", "Nhóm nghiệp vụ", "Thời điểm thêm", "Số cột", "Số dòng (dữ liệu mẫu, DB dev)", "Mô tả"],
          [[i, t["bang"], AREA_OF.get(t["bang"], "I. ASP.NET Core Identity"), group_of(t["bang"], week3), len(t["cots"]), t["soDong"], TABLE_DESC.get(t["bang"], "")]
           for i, t in enumerate(order, 1)], [5, 28, 27, 16, 8, 14, 70])
    wb.active.title = "Danh sach bang"

    rows = []
    for t in order:
        for c in t["cots"]:
            key = []
            if c["pk"]:
                key.append("PK")
            if c.get("fk"):
                key.append("FK → " + c["fk"])
            rows.append([t["bang"], c["stt"], c["cot"], sql_type(c), "Có" if c["nullable"] else "Không", ", ".join(key),
                         c.get("macDinh") or "", checks_for(t, c["cot"]), DOMAIN.get(f"{t['bang']}.{c['cot']}", ""), col_desc(t["bang"], c)])
    sheet(wb.create_sheet("Cot"), ["Bảng", "STT", "Cột", "Kiểu", "Cho phép NULL", "Khóa", "Mặc định", "CHECK trong CSDL",
                                   "Miền giá trị (lớp hằng trong mã nguồn)", "Mô tả"], rows, [22, 5, 20, 16, 9, 34, 18, 34, 36, 50])

    rows = []
    for t in order:
        for ck in t.get("checks") or []:
            rows.append([t["bang"], ck["ten"], "CHECK", ck["dk"]])
        for i in t.get("idx") or []:
            if i["uniq"] and not i["pk"]:
                rows.append([t["bang"], i["ten"], "UNIQUE", i["cotIdx"] + (f" WHERE {i['loc']}" if i.get("loc") else "")])
        for f in t.get("fks") or []:
            act = "xóa lan truyền" if f["xoa"] == "CASCADE" else "cấm xóa cha khi còn con"
            rows.append([t["bang"], f["ten"], "FOREIGN KEY", f"{f['cotCon']} → {f['bangCha']} ({act})"])
    sheet(wb.create_sheet("Rang buoc"), ["Bảng", "Tên ràng buộc", "Loại", "Nội dung"], rows, [22, 52, 13, 80])

    rows = [[t["bang"], i["ten"], "Có" if i["uniq"] else "Không", i["cotIdx"], i.get("loc") or ""]
            for t in order for i in t.get("idx") or [] if not i["pk"]]
    sheet(wb.create_sheet("Chi muc"), ["Bảng", "Chỉ mục", "Duy nhất", "Cột", "Điều kiện lọc"], rows, [22, 52, 9, 40, 34])
    wb.save(path)


def write_compare(meta, week3, path):
    real = {t["bang"]: [c["cot"] for c in t["cots"]] for t in meta}
    lines = ["# Đối chiếu thiết kế tuần 3 và cơ sở dữ liệu cài đặt", "",
             f"Nguồn thiết kế: `BaoCao/BÁO CÁO TUẦN 3.docx`, mục 2.4 ({len(week3)} lược đồ). "
             f"Nguồn cài đặt: metadata của `{DB}` đọc bằng `database/metadata.sql`. Sinh bằng `database/sinh_tu_dien_du_lieu.py`.", ""]
    kept = [t for t in week3 if t in real]
    dropped = [t for t in week3 if t not in real]
    new = sorted(t for t in real if t not in week3 and not t.startswith("AspNet"))
    ident = sorted(t for t in real if t.startswith("AspNet"))
    lines += ["## Tổng hợp", "", "| Hạng mục | Số bảng | Bảng |", "|---|---|---|",
              f"| Lược đồ tuần 3 giữ nguyên tên | {len(kept)} | {', '.join(kept)} |",
              f"| Lược đồ tuần 3 thay bằng ASP.NET Core Identity | {len(dropped)} | {', '.join(dropped)} |",
              f"| Bảng nghiệp vụ thêm sau tuần 3 | {len(new)} | {', '.join(new)} |",
              f"| Bảng Identity | {len(ident)} | {', '.join(ident)} |",
              f"| Tổng số bảng trong CSDL | {len(real)} | {len(kept) + len(new)} bảng nghiệp vụ + {len(ident)} bảng Identity |", ""]
    lines += ["## Thay bằng Identity", "", "| Lược đồ tuần 3 | Bảng cài đặt | Ghi chú |", "|---|---|---|",
              "| TAI_KHOAN(MaTaiKhoan, TenDangNhap, MatKhauBam, Email, SoDienThoai, TrangThai) | AspNetUsers | Id, UserName, PasswordHash, Email, PhoneNumber; thêm TrangThai, PhaiDoiMatKhau. Identity băm mật khẩu và khóa tài khoản sau nhiều lần nhập sai |",
              "| VAI_TRO(MaVaiTro, TenVaiTro) | AspNetRoles | Id, Name |",
              "| TAIKHOAN_VAITRO(MaTaiKhoan, MaVaiTro) | AspNetUserRoles | Khóa ghép (UserId, RoleId) giữ đúng thiết kế |",
              "| HOI_VIEN.MaTaiKhoan, NHAN_VIEN.MaTaiKhoan | Khóa ngoại tới AspNetUsers.Id | UNIQUE: mỗi tài khoản gắn tối đa một hồ sơ mỗi loại |", ""]
    lines += ["## Cột thêm vào lược đồ tuần 3", "", "| Bảng | Cột thêm | Migration | Lý do |", "|---|---|---|---|"]
    removed_any = False
    for t in kept:
        add = [c for c in real[t] if c not in week3[t]]
        rem = [c for c in week3[t] if c not in real[t]]
        removed_any |= bool(rem)
        for c in add:
            mig, why = REASON_NEW_COL.get(f"{t}.{c}", ("?", "[CẦN BỔ SUNG LÝ DO]"))
            lines.append(f"| {t} | {c} | {mig} | {why} |")
    lines += ["", "Không lược đồ nào bị bỏ cột." if not removed_any else "CÓ CỘT BỊ BỎ, xem lại.", ""]
    lines += ["## Bảng nghiệp vụ thêm sau tuần 3", "", "| Bảng | Lược đồ | Migration | Lý do |", "|---|---|---|---|"]
    for t in new:
        lines.append(f"| {t} | {t}({', '.join(real[t])}) | {MIGRATION_OF_TABLE.get(t, '?')} | {REASON_NEW_TABLE.get(t, '[CẦN BỔ SUNG LÝ DO]')} |")
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    OUT.mkdir(parents=True, exist_ok=True)
    meta, week3 = load_meta(), load_week3()
    assert len(week3) == 22, f"đọc được {len(week3)} lược đồ tuần 3, mong đợi 22"
    missing = [f"{t['bang']}.{c['cot']}" for t in meta if not t["bang"].startswith("AspNet")
               for c in t["cots"] if not col_desc(t["bang"], c)]
    assert not missing, f"cột chưa có mô tả: {missing}"
    undescribed = [t["bang"] for t in meta if t["bang"] not in TABLE_DESC]
    ungrouped = [t["bang"] for t in meta if not t["bang"].startswith("AspNet") and t["bang"] not in AREA_OF]
    assert not undescribed and not ungrouped, (undescribed, ungrouped)
    write_xlsx(meta, week3, OUT / "02_TuDienDuLieu.xlsx")
    write_compare(meta, week3, OUT / "01_doi_chieu_thiet_ke.md")
    print(len(meta), "bảng;", sum(len(t["cots"]) for t in meta), "cột")


if __name__ == "__main__":
    main()
