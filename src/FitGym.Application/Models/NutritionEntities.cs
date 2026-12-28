namespace FitGym.Application.Models;

public sealed class ThucPham
{
    public int MaThucPham { get; set; }
    public string TenThucPham { get; set; } = string.Empty;
    public string NhomThucPham { get; set; } = "ThitCa";
    public int NhomNOVA { get; set; }
    public decimal KcalMoi100G { get; set; }
    public decimal ProteinGMoi100G { get; set; }
    public decimal CarbGMoi100G { get; set; }
    public decimal ChatBeoGMoi100G { get; set; }
    public decimal ChatBeoBaoHoaGMoi100G { get; set; }
    public decimal ChatXoGMoi100G { get; set; }
    public decimal KaliMgMoi100G { get; set; }
    public decimal DuongTuDoGMoi100G { get; set; }
    public decimal MuoiGMoi100G { get; set; }
    public bool LaThitDo { get; set; }
    public bool LaThitCheBien { get; set; }
    public bool LaCaNhieuThuyNgan { get; set; }
    public string Nguon { get; set; } = string.Empty;
}

public sealed class NoiBan
{
    public int MaNoiBan { get; set; }
    public string TenNoiBan { get; set; } = string.Empty;
    public string LoaiNoiBan { get; set; } = string.Empty;
    public string? KhuVuc { get; set; }
}

public sealed class GiaThucPham
{
    public int MaGia { get; set; }
    public int MaThucPham { get; set; }
    public int MaNoiBan { get; set; }
    public decimal GiaVnd { get; set; }
    public decimal KhoiLuongGram { get; set; }
    public DateTime NgayGhiNhan { get; set; }
    public bool LaKhuyenMai { get; set; }
    public bool LaDuLieuMau { get; set; }
    public string? NguonUrl { get; set; }
}

public sealed class GiaRiengHoiVien
{
    public int MaHoiVien { get; set; }
    public int MaThucPham { get; set; }
    public decimal GiaVnd { get; set; }
    public decimal KhoiLuongGram { get; set; }
    public DateTime NgayCapNhat { get; set; }
}

public sealed class MonAn
{
    public int MaMonAn { get; set; }
    public string TenMon { get; set; } = string.Empty;
    public string LoaiBua { get; set; } = string.Empty;
    public string CachCheBien { get; set; } = string.Empty;
}

public sealed class CongThucMon
{
    public int MaMonAn { get; set; }
    public int MaThucPham { get; set; }
    public decimal SoGram { get; set; }
    public decimal? SoTrung { get; set; }
    public decimal? SoPhanCaNhieuThuyNgan { get; set; }
}

public sealed class HoSoDinhDuong
{
    public int MaHoiVien { get; set; }
    public string MucTieu { get; set; } = string.Empty;
    public decimal HeSoVanDong { get; set; }
    public decimal NganSachNgayVnd { get; set; }
    public bool BenhThan { get; set; }
    public bool MangThai { get; set; }
    public bool ChoConBu { get; set; }
    public bool BenhNenKhac { get; set; }
}

public sealed class BuaAnGoiY
{
    public int MaBuaAn { get; set; }
    public int MaHoiVien { get; set; }
    public DateTime Ngay { get; set; }
    public string LoaiBua { get; set; } = string.Empty;
    public int MaMonAn { get; set; }
    public decimal SoPhan { get; set; } = 1m;
    public string TrangThai { get; set; } = string.Empty;
}

/// <summary>A food the member has ticked as bought in the shopping list of the week that starts on <see cref="TuanBatDau"/> (a Monday).</summary>
public sealed class NguyenLieuDaMua
{
    public int MaHoiVien { get; set; }
    public DateTime TuanBatDau { get; set; }
    public int MaThucPham { get; set; }
    public DateTime NgayMua { get; set; }
}

public sealed class NguongAnToan
{
    public string MaNguong { get; set; } = string.Empty;
    public decimal GiaTri { get; set; }
    public string DonVi { get; set; } = string.Empty;
    public string MucCanhBao { get; set; } = string.Empty;
    public string DieuKienApDung { get; set; } = string.Empty;
    public string Nguon { get; set; } = string.Empty;
}
