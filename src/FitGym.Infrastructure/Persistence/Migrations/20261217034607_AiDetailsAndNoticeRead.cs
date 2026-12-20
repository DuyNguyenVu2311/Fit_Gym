using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AiDetailsAndNoticeRead : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AlterColumn<int>(
                name: "MaBuoiTap",
                table: "KET_QUA_PHAN_TICH_AI",
                type: "int",
                nullable: true,
                oldClrType: typeof(int),
                oldType: "int");

            migrationBuilder.AddColumn<decimal>(
                name: "Fps",
                table: "KET_QUA_PHAN_TICH_AI",
                type: "decimal(5,1)",
                precision: 5,
                scale: 1,
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "MaHoiVien",
                table: "KET_QUA_PHAN_TICH_AI",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "SoLanDemTay",
                table: "KET_QUA_PHAN_TICH_AI",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ThietBi",
                table: "KET_QUA_PHAN_TICH_AI",
                type: "nvarchar(100)",
                maxLength: 100,
                nullable: true);

            migrationBuilder.CreateTable(
                name: "CHI_TIET_LOI_AI",
                columns: table => new
                {
                    MaPhanTich = table.Column<int>(type: "int", nullable: false),
                    MaLoi = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false),
                    SoLanLoi = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CHI_TIET_LOI_AI", x => new { x.MaPhanTich, x.MaLoi });
                    table.CheckConstraint("CK_CHI_TIET_LOI_AI_SoLanLoi", "[SoLanLoi] >= 0");
                    table.ForeignKey(
                        name: "FK_CHI_TIET_LOI_AI_KET_QUA_PHAN_TICH_AI_MaPhanTich",
                        column: x => x.MaPhanTich,
                        principalTable: "KET_QUA_PHAN_TICH_AI",
                        principalColumn: "MaPhanTich",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "THONG_BAO_DA_DOC",
                columns: table => new
                {
                    MaHoiVien = table.Column<int>(type: "int", nullable: false),
                    MaThongBao = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false),
                    NgayDoc = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_THONG_BAO_DA_DOC", x => new { x.MaHoiVien, x.MaThongBao });
                    table.CheckConstraint("CK_THONG_BAO_DA_DOC_MaThongBao", "[MaThongBao] LIKE 'payment-%' OR [MaThongBao] LIKE 'registration-%' OR [MaThongBao] LIKE 'plan-%'");
                    table.ForeignKey(
                        name: "FK_THONG_BAO_DA_DOC_HOI_VIEN_MaHoiVien",
                        column: x => x.MaHoiVien,
                        principalTable: "HOI_VIEN",
                        principalColumn: "MaHoiVien",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_KET_QUA_PHAN_TICH_AI_MaHoiVien",
                table: "KET_QUA_PHAN_TICH_AI",
                column: "MaHoiVien");

            migrationBuilder.AddCheckConstraint(
                name: "CK_AI_ChuSoHuu",
                table: "KET_QUA_PHAN_TICH_AI",
                sql: "([MaBuoiTap] IS NULL AND [MaHoiVien] IS NOT NULL) OR ([MaBuoiTap] IS NOT NULL AND [MaHoiVien] IS NULL)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_AI_Fps",
                table: "KET_QUA_PHAN_TICH_AI",
                sql: "[Fps] IS NULL OR ([Fps] > 0 AND [Fps] <= 240)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_AI_SoLanDemTay",
                table: "KET_QUA_PHAN_TICH_AI",
                sql: "[SoLanDemTay] IS NULL OR [SoLanDemTay] >= 0");

            migrationBuilder.AddForeignKey(
                name: "FK_KET_QUA_PHAN_TICH_AI_HOI_VIEN_MaHoiVien",
                table: "KET_QUA_PHAN_TICH_AI",
                column: "MaHoiVien",
                principalTable: "HOI_VIEN",
                principalColumn: "MaHoiVien",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_KET_QUA_PHAN_TICH_AI_HOI_VIEN_MaHoiVien",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropTable(
                name: "CHI_TIET_LOI_AI");

            migrationBuilder.DropTable(
                name: "THONG_BAO_DA_DOC");

            migrationBuilder.DropIndex(
                name: "IX_KET_QUA_PHAN_TICH_AI_MaHoiVien",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_AI_ChuSoHuu",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_AI_Fps",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_AI_SoLanDemTay",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropColumn(
                name: "Fps",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropColumn(
                name: "MaHoiVien",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropColumn(
                name: "SoLanDemTay",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropColumn(
                name: "ThietBi",
                table: "KET_QUA_PHAN_TICH_AI");

            // Practice runs have no session and cannot survive MaBuoiTap NOT NULL; they are dropped when rolling back.
            migrationBuilder.Sql("DELETE FROM [KET_QUA_PHAN_TICH_AI] WHERE [MaBuoiTap] IS NULL;");

            migrationBuilder.AlterColumn<int>(
                name: "MaBuoiTap",
                table: "KET_QUA_PHAN_TICH_AI",
                type: "int",
                nullable: false,
                defaultValue: 0,
                oldClrType: typeof(int),
                oldType: "int",
                oldNullable: true);
        }
    }
}
