using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class Freezes : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "BAO_LUU",
                columns: table => new
                {
                    MaBaoLuu = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaDangKy = table.Column<int>(type: "int", nullable: false),
                    NgayBatDau = table.Column<DateTime>(type: "datetime2", nullable: false),
                    SoNgay = table.Column<int>(type: "int", nullable: false),
                    LyDo = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true),
                    TrangThai = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    MaNguoiTao = table.Column<int>(type: "int", nullable: false),
                    NgayTao = table.Column<DateTime>(type: "datetime2", nullable: false),
                    MaNguoiDuyet = table.Column<int>(type: "int", nullable: true),
                    NgayDuyet = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_BAO_LUU", x => x.MaBaoLuu);
                    table.CheckConstraint("CK_BAO_LUU_SoNgay", "[SoNgay] BETWEEN 1 AND 30");
                    table.ForeignKey(
                        name: "FK_BAO_LUU_DANG_KY_GOI_TAP_MaDangKy",
                        column: x => x.MaDangKy,
                        principalTable: "DANG_KY_GOI_TAP",
                        principalColumn: "MaDangKy",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_BAO_LUU_NHAN_VIEN_MaNguoiTao",
                        column: x => x.MaNguoiTao,
                        principalTable: "NHAN_VIEN",
                        principalColumn: "MaNhanVien",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_BAO_LUU_MaDangKy",
                table: "BAO_LUU",
                column: "MaDangKy",
                unique: true,
                filter: "[TrangThai] <> N'TuChoi'");

            migrationBuilder.CreateIndex(
                name: "IX_BAO_LUU_MaNguoiTao",
                table: "BAO_LUU",
                column: "MaNguoiTao");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "BAO_LUU");
        }
    }
}
