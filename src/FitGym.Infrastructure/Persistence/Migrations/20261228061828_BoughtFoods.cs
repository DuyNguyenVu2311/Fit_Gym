using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class BoughtFoods : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "NGUYEN_LIEU_DA_MUA",
                columns: table => new
                {
                    MaHoiVien = table.Column<int>(type: "int", nullable: false),
                    TuanBatDau = table.Column<DateTime>(type: "date", nullable: false),
                    MaThucPham = table.Column<int>(type: "int", nullable: false),
                    NgayMua = table.Column<DateTime>(type: "date", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_NGUYEN_LIEU_DA_MUA", x => new { x.MaHoiVien, x.TuanBatDau, x.MaThucPham });
                    table.CheckConstraint("CK_NGUYEN_LIEU_DA_MUA_ThuHai", "DATEDIFF(day, '19000101', [TuanBatDau]) % 7 = 0");
                    table.ForeignKey(
                        name: "FK_NGUYEN_LIEU_DA_MUA_HOI_VIEN_MaHoiVien",
                        column: x => x.MaHoiVien,
                        principalTable: "HOI_VIEN",
                        principalColumn: "MaHoiVien",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_NGUYEN_LIEU_DA_MUA_THUC_PHAM_MaThucPham",
                        column: x => x.MaThucPham,
                        principalTable: "THUC_PHAM",
                        principalColumn: "MaThucPham",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_NGUYEN_LIEU_DA_MUA_MaThucPham",
                table: "NGUYEN_LIEU_DA_MUA",
                column: "MaThucPham");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "NGUYEN_LIEU_DA_MUA");
        }
    }
}
