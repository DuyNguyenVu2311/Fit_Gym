using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class DropTimedMeasure : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_CHI_TIET_BUOI_TAP_DoLuong",
                table: "CHI_TIET_BUOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CHI_TIET_BUOI_TAP_KhongAm",
                table: "CHI_TIET_BUOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_BAI_TAP_LoaiDoLuong",
                table: "BAI_TAP");

            migrationBuilder.DropColumn(
                name: "ThoiGianGiay",
                table: "CHI_TIET_KE_HOACH");

            migrationBuilder.DropColumn(
                name: "ThoiGianGiay",
                table: "CHI_TIET_BUOI_TAP");

            migrationBuilder.DropColumn(
                name: "LoaiDoLuong",
                table: "BAI_TAP");

            migrationBuilder.AlterColumn<int>(
                name: "SoLan",
                table: "CHI_TIET_BUOI_TAP",
                type: "int",
                nullable: false,
                defaultValue: 0,
                oldClrType: typeof(int),
                oldType: "int",
                oldNullable: true);

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHI_TIET_BUOI_TAP_KhongAm",
                table: "CHI_TIET_BUOI_TAP",
                sql: "[SoLan] >= 0 AND ISNULL([KhoiLuongKg], 0) >= 0");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_CHI_TIET_BUOI_TAP_KhongAm",
                table: "CHI_TIET_BUOI_TAP");

            migrationBuilder.AddColumn<int>(
                name: "ThoiGianGiay",
                table: "CHI_TIET_KE_HOACH",
                type: "int",
                nullable: true);

            migrationBuilder.AlterColumn<int>(
                name: "SoLan",
                table: "CHI_TIET_BUOI_TAP",
                type: "int",
                nullable: true,
                oldClrType: typeof(int),
                oldType: "int");

            migrationBuilder.AddColumn<int>(
                name: "ThoiGianGiay",
                table: "CHI_TIET_BUOI_TAP",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "LoaiDoLuong",
                table: "BAI_TAP",
                type: "nvarchar(10)",
                maxLength: 10,
                nullable: false,
                defaultValue: "SoLan");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHI_TIET_BUOI_TAP_DoLuong",
                table: "CHI_TIET_BUOI_TAP",
                sql: "([SoLan] IS NULL AND [ThoiGianGiay] IS NOT NULL) OR ([SoLan] IS NOT NULL AND [ThoiGianGiay] IS NULL)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHI_TIET_BUOI_TAP_KhongAm",
                table: "CHI_TIET_BUOI_TAP",
                sql: "ISNULL([SoLan], 0) >= 0 AND ISNULL([ThoiGianGiay], 0) >= 0 AND ISNULL([KhoiLuongKg], 0) >= 0");

            migrationBuilder.AddCheckConstraint(
                name: "CK_BAI_TAP_LoaiDoLuong",
                table: "BAI_TAP",
                sql: "[LoaiDoLuong] IN ('SoLan', 'ThoiGian')");
        }
    }
}
