using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class ShiftsAndAudit : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "PhaiDoiMatKhau",
                table: "AspNetUsers",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.CreateTable(
                name: "CA_LAM",
                columns: table => new
                {
                    MaCa = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaNhanVien = table.Column<int>(type: "int", nullable: false),
                    TuLuc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    DenLuc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    TienMatHeThong = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    TienMatThucDem = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    ChenhLech = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    QrHeThong = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    GhiChu = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CA_LAM", x => x.MaCa);
                    table.ForeignKey(
                        name: "FK_CA_LAM_NHAN_VIEN_MaNhanVien",
                        column: x => x.MaNhanVien,
                        principalTable: "NHAN_VIEN",
                        principalColumn: "MaNhanVien",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "NHAT_KY_THAO_TAC",
                columns: table => new
                {
                    MaNhatKy = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaTaiKhoan = table.Column<int>(type: "int", nullable: true),
                    TenDangNhap = table.Column<string>(type: "nvarchar(256)", maxLength: 256, nullable: false),
                    ThoiGian = table.Column<DateTime>(type: "datetime2", nullable: false),
                    HanhDong = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    DoiTuong = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    MaDoiTuong = table.Column<int>(type: "int", nullable: true),
                    ChiTiet = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_NHAT_KY_THAO_TAC", x => x.MaNhatKy);
                });

            migrationBuilder.CreateIndex(
                name: "IX_CA_LAM_MaNhanVien_DenLuc",
                table: "CA_LAM",
                columns: new[] { "MaNhanVien", "DenLuc" });

            migrationBuilder.CreateIndex(
                name: "IX_CA_LAM_MaNhanVien_TuLuc",
                table: "CA_LAM",
                columns: new[] { "MaNhanVien", "TuLuc" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_NHAT_KY_THAO_TAC_ThoiGian",
                table: "NHAT_KY_THAO_TAC",
                column: "ThoiGian");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CA_LAM");

            migrationBuilder.DropTable(
                name: "NHAT_KY_THAO_TAC");

            migrationBuilder.DropColumn(
                name: "PhaiDoiMatKhau",
                table: "AspNetUsers");
        }
    }
}
