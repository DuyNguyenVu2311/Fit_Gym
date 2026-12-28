using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class OnlyOneAndThreeMonthPackages : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_BAO_LUU_SoNgay",
                table: "BAO_LUU");

            // Freezes made for the old 12-month rule become 7 days; an approved one had moved the end date, so it moves back by the difference.
            // The reverse step cannot restore the old day counts.
            migrationBuilder.Sql("""
                UPDATE d SET NgayKetThuc = DATEADD(day, 7 - b.SoNgay, d.NgayKetThuc)
                FROM DANG_KY_GOI_TAP d JOIN BAO_LUU b ON b.MaDangKy = d.MaDangKy
                WHERE b.TrangThai = N'DaDuyet' AND b.SoNgay > 7;
                UPDATE BAO_LUU SET SoNgay = 7 WHERE SoNgay > 7;
                """);

            migrationBuilder.AddCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP",
                sql: "[ThoiHanThang] IN (1, 3) OR ([ThoiHanThang] = 0 AND ISNULL([ThoiHanNgay], 0) = 1)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_BAO_LUU_SoNgay",
                table: "BAO_LUU",
                sql: "[SoNgay] BETWEEN 1 AND 7");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_BAO_LUU_SoNgay",
                table: "BAO_LUU");

            migrationBuilder.AddCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP",
                sql: "[ThoiHanThang] > 0 OR ISNULL([ThoiHanNgay], 0) > 0");

            migrationBuilder.AddCheckConstraint(
                name: "CK_BAO_LUU_SoNgay",
                table: "BAO_LUU",
                sql: "[SoNgay] BETWEEN 1 AND 30");
        }
    }
}
