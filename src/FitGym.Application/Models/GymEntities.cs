namespace FitGym.Application.Models;

// The 19 domain entities below correspond to the non-Identity tables in ERD.mdj.
// TAI_KHOAN, VAI_TRO and TAIKHOAN_VAITRO are implemented by ASP.NET Core Identity.
public sealed class NhanVien
{
    public int MaNhanVien { get; set; }
    public int MaTaiKhoan { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public string ChucVu { get; set; } = string.Empty;
    public DateTime NgayVaoLam { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public string? CaPhuTrach { get; set; }
}

public sealed class HoiVien
{
    public int MaHoiVien { get; set; }
    public int? MaTaiKhoan { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public DateTime? NgaySinh { get; set; }
    public string? GioiTinh { get; set; }
    public string? DiaChi { get; set; }
    public string SoDienThoai { get; set; } = string.Empty;
    public DateTime NgayThamGia { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    /// <summary>System record (the walk-in "Khách vãng lai" that day passes attach to); hidden from member lists.</summary>
    public bool LaHeThong { get; set; }
}

public sealed class GoiTap
{
    public int MaGoiTap { get; set; }
    public string TenGoi { get; set; } = string.Empty;
    public int ThoiHanThang { get; set; }
    /// <summary>Day-based package (walk-in day pass): ThoiHanThang = 0 and ThoiHanNgay > 0.</summary>
    public int? ThoiHanNgay { get; set; }
    public decimal GiaTien { get; set; }
    public string? MoTa { get; set; }
    public string TrangThai { get; set; } = string.Empty;
}

public sealed class DangKyGoiTap
{
    public int MaDangKy { get; set; }
    public int? MaDangKyGoc { get; set; }
    public int MaHoiVien { get; set; }
    public int MaGoiTap { get; set; }
    public int? MaNhanVien { get; set; }
    public DateTime NgayBatDau { get; set; }
    public DateTime NgayKetThuc { get; set; }
    public decimal TongTien { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    /// <summary>Catalog price before a promotion; null when no promotion applied.</summary>
    public decimal? GiaGoc { get; set; }
    public int? MaKhuyenMai { get; set; }
}

/// <summary>% off one package between two days (inclusive). Overlapping promotions: the highest applies.</summary>
public sealed class KhuyenMai
{
    public int MaKhuyenMai { get; set; }
    public string TenKhuyenMai { get; set; } = string.Empty;
    public int MaGoiTap { get; set; }
    public int PhanTramGiam { get; set; }
    public DateTime NgayBatDau { get; set; }
    public DateTime NgayKetThuc { get; set; }
    public string TrangThai { get; set; } = string.Empty;
}

public sealed class ThanhToan
{
    public int MaThanhToan { get; set; }
    public int? MaDangKy { get; set; }
    public int? MaPhieuKho { get; set; }
    public int? MaNhanVien { get; set; }
    public decimal SoTien { get; set; }
    public DateTime NgayThanhToan { get; set; }
    public string PhuongThuc { get; set; } = string.Empty;
    public string TrangThai { get; set; } = string.Empty;
    public string MaYeuCau { get; set; } = string.Empty;
}

public sealed class LichSuCheckIn
{
    public int MaCheckIn { get; set; }
    public string? MaSuKien { get; set; }
    public int MaDangKy { get; set; }
    public DateTime ThoiGianVao { get; set; }
    public string PhuongThuc { get; set; } = string.Empty;
    public string TrangThai { get; set; } = string.Empty;
    /// Why staff let the member in again within CheckInRules.RepeatMinutes; null for every normal entry.
    public string? LyDoVaoLai { get; set; }
}

public sealed class DuLieuKhuonMat
{
    public int MaDuLieuMat { get; set; }
    public int MaHoiVien { get; set; }
    public byte[] VectorKhuonMat { get; set; } = [];
    public string PhienBanMoHinh { get; set; } = string.Empty;
    public DateTime NgayTao { get; set; }
    public bool DangHoatDong { get; set; }
}

public sealed class DongYSinhTracHoc
{
    public int MaDongY { get; set; }
    public int MaHoiVien { get; set; }
    public DateTime NgayDongY { get; set; }
    public DateTime? NgayRutLai { get; set; }
    public string PhienBanNoiDung { get; set; } = string.Empty;
}

public sealed class HangHoa
{
    public int MaHangHoa { get; set; }
    public string TenHang { get; set; } = string.Empty;
    public string DonViTinh { get; set; } = string.Empty;
    public decimal GiaBan { get; set; }
    public string TrangThai { get; set; } = string.Empty;
}

public sealed class PhieuNhapXuatKho
{
    public int MaPhieu { get; set; }
    public int MaNhanVien { get; set; }
    public string LoaiPhieu { get; set; } = string.Empty;
    public DateTime NgayLap { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public DateTime? NgayXacNhan { get; set; }
    public int? MaNguoiXacNhan { get; set; }
    public string? GhiChu { get; set; }
}

public sealed class ChiTietBuoiTap
{
    public int MaChiTietBuoiTap { get; set; }
    public int MaBuoiTap { get; set; }
    public int MaBaiTap { get; set; }
    public int HiepSo { get; set; }
    public int SoLan { get; set; }
    public decimal? KhoiLuongKg { get; set; }
    public DateTime ThoiDiem { get; set; }
    /// <summary>Warm-up set: kept in the log but left out of records, e1RM, volume and weekly sets.</summary>
    public bool LaKhoiDong { get; set; }
}

/// <summary>Member's own answers before training, one row per day (hội viên tự khai).</summary>
public sealed class CheckInNghiNgoi
{
    public int MaCheckIn { get; set; }
    public int MaHoiVien { get; set; }
    public DateTime Ngay { get; set; }
    public decimal GioNgu { get; set; }
    public int NangLuong { get; set; }
    public int DauCo { get; set; }
    public string SucKhoe { get; set; } = "Khoe";
    public int TamTrang { get; set; } = 3;
    public DateTime ThoiDiem { get; set; }
    public List<CheckInDauCo> DauCoTheoNhom { get; set; } = [];
}

/// <summary>Per-muscle soreness reported inside a daily check-in (one row per muscle group per check-in).</summary>
public sealed class CheckInDauCo
{
    public int MaCheckInDauCo { get; set; }
    public int MaCheckIn { get; set; }
    public string NhomCo { get; set; } = string.Empty;
    public int MucDau { get; set; }
}

/// <summary>Member app settings; no row means the defaults (reminder on at 07:00, nutrition off).</summary>
public sealed class CaiDatHoiVien
{
    public int MaHoiVien { get; set; }
    public TimeOnly GioNhacNghiNgoi { get; set; } = new(7, 0);
    public bool BatNhacNghiNgoi { get; set; } = true;
    public bool BatDinhDuong { get; set; }
    /// <summary>Local date (UTC+7) when the member tapped "Để sau" on the daily check-in sheet.</summary>
    public DateTime? NgayHoanCheckIn { get; set; }
}

/// <summary>Member forgot-password request reviewed and reset by gym staff on the web.</summary>
public sealed class YeuCauDatLaiMatKhau
{
    public int MaYeuCau { get; set; }
    public int MaHoiVien { get; set; }
    public string SoDienThoai { get; set; } = string.Empty;
    public string TrangThai { get; set; } = "ChoXuLy";
    public string? GhiChu { get; set; }
    public DateTime NgayTao { get; set; }
    public int? MaNhanVienXuLy { get; set; }
    public DateTime? NgayXuLy { get; set; }
}

/// <summary>Named numeric rule (project convention or cited source), read by the business logic instead of hard-coded numbers.</summary>
public sealed class ThamSoHeThong
{
    public string MaThamSo { get; set; } = string.Empty;
    public decimal GiaTri { get; set; }
    public string DonVi { get; set; } = string.Empty;
    public string MoTa { get; set; } = string.Empty;
    public string NguonThamKhao { get; set; } = string.Empty;
}

public sealed class ChiSoCoThe
{
    public int MaChiSo { get; set; }
    public int MaHoiVien { get; set; }
    public DateTime NgayDo { get; set; }
    public decimal ChieuCaoCm { get; set; }
    public decimal CanNangKg { get; set; }
}

public sealed class ChiTietPhieuKho
{
    public int MaChiTiet { get; set; }
    public int MaPhieu { get; set; }
    public int MaHangHoa { get; set; }
    public int SoLuong { get; set; }
    public decimal DonGia { get; set; }
}

public sealed class ThietBi
{
    public int MaThietBi { get; set; }
    public string TenThietBi { get; set; } = string.Empty;
    public string PhanLoai { get; set; } = string.Empty;
    public DateTime NgayMua { get; set; }
    public string TrangThai { get; set; } = string.Empty;
}

public sealed class LichSuBaoTri
{
    public int MaBaoTri { get; set; }
    public int MaThietBi { get; set; }
    public int MaNhanVien { get; set; }
    public DateTime NgayBaoTri { get; set; }
    public string MoTa { get; set; } = string.Empty;
    public decimal ChiPhi { get; set; }
}

public sealed class HoSoTapLuyen
{
    public int MaHoSo { get; set; }
    public int MaHoiVien { get; set; }
    public string MucTieu { get; set; } = string.Empty;
    public string TrinhDo { get; set; } = string.Empty;
    public int SoNgayTuan { get; set; }
    public int SoPhutBuoi { get; set; }
    public string? DieuKienTap { get; set; }
    public string? NoiTap { get; set; }
    /// False = the member has not answered the equipment question; true with no rows = bodyweight only.
    public bool DaKhaiBaoDungCu { get; set; }
    public decimal? CanNangMucTieuKg { get; set; }
    /// The date the member wants to reach the target weight by; a date, not a number of weeks, so the time left counts down.
    public DateTime? HanMucTieu { get; set; }
    public List<HoSoDungCu> DungCu { get; set; } = [];
    public List<HoSoNhomCoUuTien> NhomCoUuTien { get; set; } = [];
}

/// One row per equipment code the member owns (was a comma-separated column, not 1NF).
public sealed class HoSoDungCu
{
    public int MaHoSo { get; set; }
    public string MaDungCu { get; set; } = string.Empty;
}

/// One row per preferred muscle group, at most 3 per profile (checked by OnboardingService).
public sealed class HoSoNhomCoUuTien
{
    public int MaHoSo { get; set; }
    public string NhomCo { get; set; } = string.Empty;
}

public sealed class BaiTap
{
    public int MaBaiTap { get; set; }
    public string TenBaiTap { get; set; } = string.Empty;
    public string NhomCoChinh { get; set; } = string.Empty;
    public string? MoTa { get; set; }
    public string? LinkVideo { get; set; }
    public bool HoTroAI { get; set; }
    public bool CoTa { get; set; } = true;
    public string? DungCu { get; set; }
    public bool LaBaiChinh { get; set; }
    /// <summary>Exercise guide as JSON (steps, posture, breathing, muscles with origin/insertion, sources); null = only MoTa.</summary>
    public string? HuongDan { get; set; }
}

public sealed class KeHoachTapLuyen
{
    public int MaKeHoach { get; set; }
    public int MaHoiVien { get; set; }
    public string TenKeHoach { get; set; } = string.Empty;
    public DateTime NgayBatDau { get; set; }
    public DateTime NgayKetThuc { get; set; }
    public DateTime? NgayDuyet { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public int PhutCardioMoiBuoi { get; set; }
    /// Schedule template the plan was built from; null for plans made before templates (17/12/2026).
    public int? MaMau { get; set; }
}

/// Training rules per goal (rep ranges, sets, rest, cardio share). Sources: WHO 2020, ACSM 2009/2026, user decisions 17/12/2026.
public sealed class MucTieuTap
{
    public string TenMucTieu { get; set; } = string.Empty;
    public int SoLanChinhToiThieu { get; set; }
    public int SoLanChinhToiDa { get; set; }
    public int SoLanPhuToiThieu { get; set; }
    public int SoLanPhuToiDa { get; set; }
    public int SoHiepToiDa { get; set; }
    public int SoBaiToiDa { get; set; }
    public int NghiChinhGiay { get; set; }
    public int NghiPhuGiay { get; set; }
    public int TyLeCardio { get; set; }
    public int PhutCardioToiThieu { get; set; }
}

/// One weekly schedule per number of training days (1-6).
public sealed class MauLichTap
{
    public int MaMau { get; set; }
    public int SoBuoiTuan { get; set; }
    public string TenLich { get; set; } = string.Empty;
}

public sealed class MauBuoiTap
{
    public int MaMau { get; set; }
    public int ThuTrongTuan { get; set; }
    public string TenBuoi { get; set; } = string.Empty;
}

public sealed class MauBaiTap
{
    public int MaMau { get; set; }
    public int ThuTrongTuan { get; set; }
    public int ThuTu { get; set; }
    public int MaBaiTap { get; set; }
}

public sealed class ChiTietKeHoach
{
    public int MaChiTietKeHoach { get; set; }
    public int MaKeHoach { get; set; }
    public int MaBaiTap { get; set; }
    public int ThuTrongTuan { get; set; }
    public int ThuTu { get; set; }
    public int SoHiep { get; set; }
    public int SoLan { get; set; }
    public int SoLanToiDa { get; set; }
    public int NghiGiay { get; set; }
}

public sealed class BuoiTap
{
    public int MaBuoiTap { get; set; }
    public int MaKeHoach { get; set; }
    public DateTime NgayTap { get; set; }
    public int ThoiLuongPhut { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public string? GhiChu { get; set; }
}

/// <summary>
/// One on-device form check. The owner is the session's member (MaBuoiTap set) or, for a practice run from the
/// library, MaHoiVien; CK_AI_ChuSoHuu allows exactly one of the two so the owner is never stored twice.
/// </summary>
public sealed class KetQuaPhanTichAI
{
    public int MaPhanTich { get; set; }
    public int? MaBuoiTap { get; set; }
    public int? MaHoiVien { get; set; }
    public int MaBaiTap { get; set; }
    public int SoLanDemDuoc { get; set; }
    /// <summary>Reps the member counted by hand, the reference for the accuracy table.</summary>
    public int? SoLanDemTay { get; set; }
    public string? NhanXet { get; set; }
    public decimal DoTinCay { get; set; }
    public decimal? Fps { get; set; }
    public string? ThietBi { get; set; }
    public DateTime NgayPhanTich { get; set; }
    public string PhienBanMoHinh { get; set; } = string.Empty;
    /// <summary>Where the member felt pain or fatigue after the set (FormFeedback); null = not answered.</summary>
    public string? NoiDau { get; set; }
    public string? NoiMoi { get; set; }
    public List<ChiTietLoiAI> ChiTietLoi { get; set; } = [];
    public List<ChiTietLanTapAI> ChiTietLanTap { get; set; } = [];
}

/// <summary>What was measured in one counted rep. Dat is kept, not recomputed: the thresholds in DANH_MUC_LOI_AI may change later.</summary>
public sealed class ChiTietLanTapAI
{
    public int MaPhanTich { get; set; }
    public int LanThu { get; set; }
    public decimal GocGoi { get; set; }
    /// <summary>Null when the member faced the camera and the lean could not be measured.</summary>
    public decimal? GocThan { get; set; }
    /// <summary>Heel above the toes at the bottom, less the same while standing, ÷ leg length (÷ body height before luat-1.3).</summary>
    public decimal? TiLeNhacGot { get; set; }
    /// <summary>Degrees the shin leans over the toes in the rep; null before luat-1.4 and when the member faced the camera.</summary>
    public decimal? GocOngChan { get; set; }
    /// <summary>Null when the body was out of sight as the descent began.</summary>
    public decimal? GiayXuong { get; set; }
    public bool Dat { get; set; }
    public List<LoiTungLanAI> Loi { get; set; } = [];
}

/// <summary>One fault or hint found in one counted rep (from luat-1.4 on; older checks only have ChiTietLoiAI).</summary>
public sealed class LoiTungLanAI
{
    public int MaPhanTich { get; set; }
    public int LanThu { get; set; }
    public string MaLoi { get; set; } = string.Empty;
}

/// <summary>How many reps one form rule (MaLoi, e.g. SQ-DEPTH) flagged in one analysis.</summary>
public sealed class ChiTietLoiAI
{
    public int MaPhanTich { get; set; }
    public string MaLoi { get; set; } = string.Empty;
    public int SoLanLoi { get; set; }
}

/// <summary>One form rule of an AI-checked exercise: the metric, its pass range and the cue shown to the member.</summary>
public sealed class DanhMucLoiAI
{
    public string MaLoi { get; set; } = string.Empty;
    public int MaBaiTap { get; set; }
    public int ThuTu { get; set; }
    public string TenLoi { get; set; } = string.Empty;
    public string ChiSo { get; set; } = string.Empty;
    public string DonVi { get; set; } = string.Empty;
    public decimal? NguongMin { get; set; }
    public decimal? NguongMax { get; set; }
    public int MucDo { get; set; }
    /// <summary>A hint is told to the member but does not fail the rep.</summary>
    public bool LaGoiY { get; set; }
    /// <summary>This rule counts only in a rep that also breaks MaLoiKem (a heel only lifts when the shin tips over the toes).</summary>
    public string? MaLoiKem { get; set; }
    public string LoiKhuyen { get; set; } = string.Empty;
    public string CauDat { get; set; } = string.Empty;
    /// <summary>depthLossDeg only: the per-rep metric compared, reps averaged at each end, fewest reps needed.</summary>
    public string? ChiSoGoc { get; set; }
    public int SoRepGop { get; set; } = 1;
    public int SoRepToiThieu { get; set; } = 2;
    public string NguonThamKhao { get; set; } = string.Empty;
}

/// <summary>Counting and visibility settings of one AI-checked exercise (rep hysteresis: stand above GocDung, down below GocXuong).</summary>
public sealed class CauHinhAIBaiTap
{
    public int MaBaiTap { get; set; }
    public string PhienBanLuat { get; set; } = string.Empty;
    public string HuongDanDatMay { get; set; } = string.Empty;
    public string NhacThuLai { get; set; } = string.Empty;
    public decimal DoRoToiThieu { get; set; }
    public int CuaSoLamMuot { get; set; }
    public decimal GiayMatKhung { get; set; }
    public decimal GocDung { get; set; }
    public decimal GocXuong { get; set; }
    /// <summary>A fault is reported only when at least this many reps show it.</summary>
    public int SoRepLoiToiThieu { get; set; }
}

/// <summary>A corrective exercise suggested for a fault; the member adds it to a session only on request.</summary>
public sealed class BaiSuaLoi
{
    public string MaLoi { get; set; } = string.Empty;
    public int MaBaiTapSua { get; set; }
    public int ThuTu { get; set; }
    public int SoHiep { get; set; }
    public int SoLan { get; set; }
    public string NguonThamKhao { get; set; } = string.Empty;
}

/// <summary>An exercise the member added to one session outside the plan (a corrective from an AI check).</summary>
public sealed class BaiThemBuoiTap
{
    public int MaBuoiTap { get; set; }
    public int MaBaiTap { get; set; }
    public int SoHiep { get; set; }
    public int SoLan { get; set; }
    public string? MaLoiNguon { get; set; }
    public DateTime NgayThem { get; set; }
}

/// <summary>A notice the member has read. MaThongBao is the id the API derives: payment-, registration- or plan- plus a key.</summary>
public sealed class ThongBaoDaDoc
{
    public int MaHoiVien { get; set; }
    public string MaThongBao { get; set; } = string.Empty;
    public DateTime NgayDoc { get; set; }
}


/// <summary>A closed desk shift: cash and QR the employee took between TuLuc and DenLuc (UTC), and the counted drawer.</summary>
public sealed class CaLam
{
    public int MaCa { get; set; }
    public int MaNhanVien { get; set; }
    public DateTime TuLuc { get; set; }
    public DateTime DenLuc { get; set; }
    public decimal TienMatHeThong { get; set; }
    public decimal TienMatThucDem { get; set; }
    /// Computed by SQL Server: TienMatThucDem - TienMatHeThong.
    public decimal ChenhLech { get; private set; }
    public decimal QrHeThong { get; set; }
    public string? GhiChu { get; set; }
}

/// <summary>Audit trail of money and account actions (who, when, what).</summary>
public sealed class NhatKyThaoTac
{
    public int MaNhatKy { get; set; }
    public int? MaTaiKhoan { get; set; }
    public string TenDangNhap { get; set; } = string.Empty;
    public DateTime ThoiGian { get; set; }
    public string HanhDong { get; set; } = string.Empty;
    public string DoiTuong { get; set; } = string.Empty;
    public int? MaDoiTuong { get; set; }
    public string? ChiTiet { get; set; }
}


/// <summary>Package freeze: staff request, manager approval; approval moves the registration end date by SoNgay.</summary>
public sealed class BaoLuu
{
    public int MaBaoLuu { get; set; }
    public int MaDangKy { get; set; }
    public DateTime NgayBatDau { get; set; }
    public int SoNgay { get; set; }
    public string? LyDo { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public int? MaNguoiTao { get; set; }
    public int? MaHoiVienYeuCau { get; set; }
    public DateTime NgayTao { get; set; }
    public int? MaNguoiDuyet { get; set; }
    public DateTime? NgayDuyet { get; set; }
}

/// <summary>Real staff member on the gym roster (separate from shared shift login accounts).</summary>
public sealed class NhanSu
{
    public int MaNhanSu { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public string SoDienThoai { get; set; } = string.Empty;
    public bool DangLam { get; set; } = true;
}

/// <summary>Scheduled shift assignment: one real staff member per (Ngay, Ca).</summary>
public sealed class LichPhanCa
{
    public int MaLich { get; set; }
    public DateTime Ngay { get; set; }
    public string Ca { get; set; } = string.Empty;
    public int MaNhanSu { get; set; }
}

/// <summary>Staff web login/logout/lockout audit log in SQL Server.</summary>
public sealed class NhatKyDangNhap
{
    public int Ma { get; set; }
    public DateTime ThoiDiem { get; set; }
    public string DiaChiIp { get; set; } = string.Empty;
    public string VaiTro { get; set; } = string.Empty;
    public string KetQua { get; set; } = string.Empty;
    public int? MaTaiKhoan { get; set; }
    public bool NgoaiCa { get; set; }
}
