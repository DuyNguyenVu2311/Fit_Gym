using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class Week9Constraints : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP");

            migrationBuilder.DropIndex(
                name: "IX_CHI_TIET_PHIEU_KHO_MaPhieu",
                table: "CHI_TIET_PHIEU_KHO");

            migrationBuilder.DropIndex(
                name: "IX_CHI_TIET_KE_HOACH_MaKeHoach",
                table: "CHI_TIET_KE_HOACH");

            migrationBuilder.AddCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP",
                sql: "[ThoiHanThang] > 0 OR ISNULL([ThoiHanNgay], 0) > 0");

            migrationBuilder.CreateIndex(
                name: "IX_CHI_TIET_PHIEU_KHO_MaPhieu_MaHangHoa",
                table: "CHI_TIET_PHIEU_KHO",
                columns: new[] { "MaPhieu", "MaHangHoa" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_CHI_TIET_KE_HOACH_MaKeHoach_ThuTrongTuan_ThuTu",
                table: "CHI_TIET_KE_HOACH",
                columns: new[] { "MaKeHoach", "ThuTrongTuan", "ThuTu" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_BAO_LUU_MaNguoiDuyet",
                table: "BAO_LUU",
                column: "MaNguoiDuyet");

            migrationBuilder.AddForeignKey(
                name: "FK_BAO_LUU_NHAN_VIEN_MaNguoiDuyet",
                table: "BAO_LUU",
                column: "MaNguoiDuyet",
                principalTable: "NHAN_VIEN",
                principalColumn: "MaNhanVien",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_BAO_LUU_NHAN_VIEN_MaNguoiDuyet",
                table: "BAO_LUU");

            migrationBuilder.DropCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP");

            migrationBuilder.DropIndex(
                name: "IX_CHI_TIET_PHIEU_KHO_MaPhieu_MaHangHoa",
                table: "CHI_TIET_PHIEU_KHO");

            migrationBuilder.DropIndex(
                name: "IX_CHI_TIET_KE_HOACH_MaKeHoach_ThuTrongTuan_ThuTu",
                table: "CHI_TIET_KE_HOACH");

            migrationBuilder.DropIndex(
                name: "IX_BAO_LUU_MaNguoiDuyet",
                table: "BAO_LUU");

            migrationBuilder.AddCheckConstraint(
                name: "CK_GOI_TAP_ThoiHan",
                table: "GOI_TAP",
                sql: "[ThoiHanThang] > 0 OR [ThoiHanNgay] > 0");

            migrationBuilder.CreateIndex(
                name: "IX_CHI_TIET_PHIEU_KHO_MaPhieu",
                table: "CHI_TIET_PHIEU_KHO",
                column: "MaPhieu");

            migrationBuilder.CreateIndex(
                name: "IX_CHI_TIET_KE_HOACH_MaKeHoach",
                table: "CHI_TIET_KE_HOACH",
                column: "MaKeHoach");
        }
    }
}
