using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class Promotions : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<decimal>(
                name: "GiaGoc",
                table: "DANG_KY_GOI_TAP",
                type: "decimal(18,2)",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "MaKhuyenMai",
                table: "DANG_KY_GOI_TAP",
                type: "int",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "KHUYEN_MAI",
                columns: table => new
                {
                    MaKhuyenMai = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    TenKhuyenMai = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    MaGoiTap = table.Column<int>(type: "int", nullable: false),
                    PhanTramGiam = table.Column<int>(type: "int", nullable: false),
                    NgayBatDau = table.Column<DateTime>(type: "datetime2", nullable: false),
                    NgayKetThuc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    TrangThai = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_KHUYEN_MAI", x => x.MaKhuyenMai);
                    table.CheckConstraint("CK_KHUYEN_MAI_PhanTram", "[PhanTramGiam] BETWEEN 1 AND 100");
                    table.CheckConstraint("CK_KHUYEN_MAI_ThoiGian", "[NgayKetThuc] >= [NgayBatDau]");
                    table.ForeignKey(
                        name: "FK_KHUYEN_MAI_GOI_TAP_MaGoiTap",
                        column: x => x.MaGoiTap,
                        principalTable: "GOI_TAP",
                        principalColumn: "MaGoiTap",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_DANG_KY_GOI_TAP_MaKhuyenMai",
                table: "DANG_KY_GOI_TAP",
                column: "MaKhuyenMai");

            migrationBuilder.CreateIndex(
                name: "IX_KHUYEN_MAI_MaGoiTap_NgayBatDau_NgayKetThuc",
                table: "KHUYEN_MAI",
                columns: new[] { "MaGoiTap", "NgayBatDau", "NgayKetThuc" });

            migrationBuilder.AddForeignKey(
                name: "FK_DANG_KY_GOI_TAP_KHUYEN_MAI_MaKhuyenMai",
                table: "DANG_KY_GOI_TAP",
                column: "MaKhuyenMai",
                principalTable: "KHUYEN_MAI",
                principalColumn: "MaKhuyenMai",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_DANG_KY_GOI_TAP_KHUYEN_MAI_MaKhuyenMai",
                table: "DANG_KY_GOI_TAP");

            migrationBuilder.DropTable(
                name: "KHUYEN_MAI");

            migrationBuilder.DropIndex(
                name: "IX_DANG_KY_GOI_TAP_MaKhuyenMai",
                table: "DANG_KY_GOI_TAP");

            migrationBuilder.DropColumn(
                name: "GiaGoc",
                table: "DANG_KY_GOI_TAP");

            migrationBuilder.DropColumn(
                name: "MaKhuyenMai",
                table: "DANG_KY_GOI_TAP");
        }
    }
}
