using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <summary>
    /// Data for the walk-in day pass (kept apart from the DayPassSchema DDL):
    /// one "Vé ngày" package (0 months, 1 day, 30.000đ) and the system member "Khách vãng lai"
    /// that day-pass registrations and check-ins attach to. Both inserts are idempotent.
    /// </summary>
    public partial class DayPassData : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                IF NOT EXISTS (SELECT 1 FROM GOI_TAP WHERE ThoiHanThang = 0 AND ThoiHanNgay = 1)
                    INSERT INTO GOI_TAP (TenGoi, ThoiHanThang, ThoiHanNgay, GiaTien, MoTa, TrangThai)
                    VALUES (N'Vé ngày', 0, 1, 30000, N'Khách vãng lai tập một ngày', N'HoatDong');

                IF NOT EXISTS (SELECT 1 FROM HOI_VIEN WHERE LaHeThong = 1)
                    INSERT INTO HOI_VIEN (MaTaiKhoan, HoTen, NgaySinh, GioiTinh, DiaChi, SoDienThoai, NgayThamGia, TrangThai, LaHeThong)
                    VALUES (NULL, N'Khách vãng lai', NULL, NULL, NULL, N'', CAST(GETDATE() AS date), N'HoatDong', 1);
                """);
        }

        /// <inheritdoc />
        /// <remarks>Only removes rows nothing references; once day passes have been sold the rows stay (and DayPassSchema's Down will then refuse).</remarks>
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                DELETE g FROM GOI_TAP g
                WHERE g.ThoiHanThang = 0 AND g.ThoiHanNgay = 1
                  AND NOT EXISTS (SELECT 1 FROM DANG_KY_GOI_TAP r WHERE r.MaGoiTap = g.MaGoiTap);

                DELETE m FROM HOI_VIEN m
                WHERE m.LaHeThong = 1
                  AND NOT EXISTS (SELECT 1 FROM DANG_KY_GOI_TAP r WHERE r.MaHoiVien = m.MaHoiVien);
                """);
        }
    }
}
