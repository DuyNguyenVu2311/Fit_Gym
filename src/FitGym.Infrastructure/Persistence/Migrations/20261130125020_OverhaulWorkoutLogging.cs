using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class OverhaulWorkoutLogging : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<decimal>(
                name: "CanNangMucTieuKg",
                table: "HO_SO_TAP_LUYEN",
                type: "decimal(5,1)",
                precision: 5,
                scale: 1,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "DungCu",
                table: "HO_SO_TAP_LUYEN",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "NhomCoUuTien",
                table: "HO_SO_TAP_LUYEN",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "NoiTap",
                table: "HO_SO_TAP_LUYEN",
                type: "nvarchar(20)",
                maxLength: 20,
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "ThoiGianGiay",
                table: "CHI_TIET_KE_HOACH",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "CoTa",
                table: "BAI_TAP",
                type: "bit",
                nullable: false,
                defaultValue: true);

            migrationBuilder.AddColumn<string>(
                name: "DungCu",
                table: "BAI_TAP",
                type: "nvarchar(30)",
                maxLength: 30,
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "LaBaiChinh",
                table: "BAI_TAP",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<string>(
                name: "LoaiDoLuong",
                table: "BAI_TAP",
                type: "nvarchar(10)",
                maxLength: 10,
                nullable: false,
                defaultValue: "SoLan");

            migrationBuilder.CreateTable(
                name: "CHI_SO_CO_THE",
                columns: table => new
                {
                    MaChiSo = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaHoiVien = table.Column<int>(type: "int", nullable: false),
                    NgayDo = table.Column<DateTime>(type: "datetime2", nullable: false),
                    ChieuCaoCm = table.Column<decimal>(type: "decimal(18,2)", precision: 5, scale: 1, nullable: false),
                    CanNangKg = table.Column<decimal>(type: "decimal(18,2)", precision: 5, scale: 1, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CHI_SO_CO_THE", x => x.MaChiSo);
                    table.CheckConstraint("CK_CHI_SO_CO_THE_CanNang", "[CanNangKg] BETWEEN 20 AND 300");
                    table.CheckConstraint("CK_CHI_SO_CO_THE_ChieuCao", "[ChieuCaoCm] BETWEEN 50 AND 250");
                    table.ForeignKey(
                        name: "FK_CHI_SO_CO_THE_HOI_VIEN_MaHoiVien",
                        column: x => x.MaHoiVien,
                        principalTable: "HOI_VIEN",
                        principalColumn: "MaHoiVien",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "CHI_TIET_BUOI_TAP",
                columns: table => new
                {
                    MaChiTietBuoiTap = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaBuoiTap = table.Column<int>(type: "int", nullable: false),
                    MaBaiTap = table.Column<int>(type: "int", nullable: false),
                    HiepSo = table.Column<int>(type: "int", nullable: false),
                    SoLan = table.Column<int>(type: "int", nullable: true),
                    ThoiGianGiay = table.Column<int>(type: "int", nullable: true),
                    KhoiLuongKg = table.Column<decimal>(type: "decimal(6,2)", precision: 6, scale: 2, nullable: true),
                    ThoiDiem = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CHI_TIET_BUOI_TAP", x => x.MaChiTietBuoiTap);
                    table.CheckConstraint("CK_CHI_TIET_BUOI_TAP_DoLuong", "([SoLan] IS NULL AND [ThoiGianGiay] IS NOT NULL) OR ([SoLan] IS NOT NULL AND [ThoiGianGiay] IS NULL)");
                    table.CheckConstraint("CK_CHI_TIET_BUOI_TAP_HiepSo", "[HiepSo] > 0");
                    table.CheckConstraint("CK_CHI_TIET_BUOI_TAP_KhongAm", "ISNULL([SoLan], 0) >= 0 AND ISNULL([ThoiGianGiay], 0) >= 0 AND ISNULL([KhoiLuongKg], 0) >= 0");
                    table.ForeignKey(
                        name: "FK_CHI_TIET_BUOI_TAP_BAI_TAP_MaBaiTap",
                        column: x => x.MaBaiTap,
                        principalTable: "BAI_TAP",
                        principalColumn: "MaBaiTap",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_CHI_TIET_BUOI_TAP_BUOI_TAP_MaBuoiTap",
                        column: x => x.MaBuoiTap,
                        principalTable: "BUOI_TAP",
                        principalColumn: "MaBuoiTap",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.AddCheckConstraint(
                name: "CK_BAI_TAP_LoaiDoLuong",
                table: "BAI_TAP",
                sql: "[LoaiDoLuong] IN ('SoLan', 'ThoiGian')");

            migrationBuilder.CreateIndex(
                name: "IX_CHI_SO_CO_THE_MaHoiVien_NgayDo",
                table: "CHI_SO_CO_THE",
                columns: new[] { "MaHoiVien", "NgayDo" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_CHI_TIET_BUOI_TAP_MaBaiTap",
                table: "CHI_TIET_BUOI_TAP",
                column: "MaBaiTap");

            migrationBuilder.CreateIndex(
                name: "IX_CHI_TIET_BUOI_TAP_MaBuoiTap_MaBaiTap_HiepSo",
                table: "CHI_TIET_BUOI_TAP",
                columns: new[] { "MaBuoiTap", "MaBaiTap", "HiepSo" },
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CHI_SO_CO_THE");

            migrationBuilder.DropTable(
                name: "CHI_TIET_BUOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_BAI_TAP_LoaiDoLuong",
                table: "BAI_TAP");

            migrationBuilder.DropColumn(
                name: "CanNangMucTieuKg",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.DropColumn(
                name: "DungCu",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.DropColumn(
                name: "NhomCoUuTien",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.DropColumn(
                name: "NoiTap",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.DropColumn(
                name: "ThoiGianGiay",
                table: "CHI_TIET_KE_HOACH");

            migrationBuilder.DropColumn(
                name: "CoTa",
                table: "BAI_TAP");

            migrationBuilder.DropColumn(
                name: "DungCu",
                table: "BAI_TAP");

            migrationBuilder.DropColumn(
                name: "LaBaiChinh",
                table: "BAI_TAP");

            migrationBuilder.DropColumn(
                name: "LoaiDoLuong",
                table: "BAI_TAP");
        }
    }
}
