using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class DayPassSchema : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_DANG_KY_ThoiHan",
                table: "DANG_KY_GOI_TAP");

            migrationBuilder.AddColumn<bool>(
                name: "LaHeThong",
                table: "HOI_VIEN",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<int>(
                name: "ThoiHanNgay",
                table: "GOI_TAP",
                type: "int",
                nullable: true);

            migrationBuilder.AddCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP",
                sql: "[ThoiHanThang] > 0 OR [ThoiHanNgay] > 0");

            migrationBuilder.AddCheckConstraint(
                name: "CK_DANG_KY_ThoiHan",
                table: "DANG_KY_GOI_TAP",
                sql: "[NgayKetThuc] >= [NgayBatDau]");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_DANG_KY_ThoiHan",
                table: "DANG_KY_GOI_TAP");

            migrationBuilder.DropColumn(
                name: "LaHeThong",
                table: "HOI_VIEN");

            migrationBuilder.DropColumn(
                name: "ThoiHanNgay",
                table: "GOI_TAP");

            migrationBuilder.AddCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP",
                sql: "[ThoiHanThang] > 0");

            migrationBuilder.AddCheckConstraint(
                name: "CK_DANG_KY_ThoiHan",
                table: "DANG_KY_GOI_TAP",
                sql: "[NgayKetThuc] > [NgayBatDau]");
        }
    }
}
