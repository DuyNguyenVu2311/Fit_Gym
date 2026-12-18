using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class MemberFreezeRequest : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_BAO_LUU_NHAN_VIEN_MaNguoiTao",
                table: "BAO_LUU");

            migrationBuilder.DropIndex(
                name: "IX_BAO_LUU_MaNguoiTao",
                table: "BAO_LUU");

            migrationBuilder.AlterColumn<int>(
                name: "MaNguoiTao",
                table: "BAO_LUU",
                type: "int",
                nullable: true,
                oldClrType: typeof(int),
                oldType: "int");

            migrationBuilder.AddColumn<int>(
                name: "MaHoiVienYeuCau",
                table: "BAO_LUU",
                type: "int",
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_BAO_LUU_MaHoiVienYeuCau",
                table: "BAO_LUU",
                column: "MaHoiVienYeuCau");

            migrationBuilder.CreateIndex(
                name: "IX_BAO_LUU_MaNguoiTao",
                table: "BAO_LUU",
                column: "MaNguoiTao");

            migrationBuilder.AddCheckConstraint(
                name: "CK_BAO_LUU_NguoiTao",
                table: "BAO_LUU",
                sql: "([MaNguoiTao] IS NULL AND [MaHoiVienYeuCau] IS NOT NULL) OR ([MaNguoiTao] IS NOT NULL AND [MaHoiVienYeuCau] IS NULL)");

            migrationBuilder.AddForeignKey(
                name: "FK_BAO_LUU_NHAN_VIEN_MaNguoiTao",
                table: "BAO_LUU",
                column: "MaNguoiTao",
                principalTable: "NHAN_VIEN",
                principalColumn: "MaNhanVien",
                onDelete: ReferentialAction.Restrict);

            migrationBuilder.AddForeignKey(
                name: "FK_BAO_LUU_HOI_VIEN_MaHoiVienYeuCau",
                table: "BAO_LUU",
                column: "MaHoiVienYeuCau",
                principalTable: "HOI_VIEN",
                principalColumn: "MaHoiVien",
                onDelete: ReferentialAction.Restrict);
        }

        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("IF EXISTS (SELECT 1 FROM [BAO_LUU] WHERE [MaNguoiTao] IS NULL) BEGIN THROW 51000, N'Cannot roll back while member-created freeze requests exist.', 1; END;");

            migrationBuilder.DropForeignKey(
                name: "FK_BAO_LUU_HOI_VIEN_MaHoiVienYeuCau",
                table: "BAO_LUU");

            migrationBuilder.DropIndex(
                name: "IX_BAO_LUU_MaHoiVienYeuCau",
                table: "BAO_LUU");

            migrationBuilder.DropCheckConstraint(
                name: "CK_BAO_LUU_NguoiTao",
                table: "BAO_LUU");

            migrationBuilder.DropColumn(
                name: "MaHoiVienYeuCau",
                table: "BAO_LUU");

            migrationBuilder.DropForeignKey(
                name: "FK_BAO_LUU_NHAN_VIEN_MaNguoiTao",
                table: "BAO_LUU");

            migrationBuilder.DropIndex(
                name: "IX_BAO_LUU_MaNguoiTao",
                table: "BAO_LUU");

            migrationBuilder.AlterColumn<int>(
                name: "MaNguoiTao",
                table: "BAO_LUU",
                type: "int",
                nullable: false,
                oldClrType: typeof(int),
                oldType: "int",
                oldNullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_BAO_LUU_MaNguoiTao",
                table: "BAO_LUU",
                column: "MaNguoiTao");

            migrationBuilder.AddForeignKey(
                name: "FK_BAO_LUU_NHAN_VIEN_MaNguoiTao",
                table: "BAO_LUU",
                column: "MaNguoiTao",
                principalTable: "NHAN_VIEN",
                principalColumn: "MaNhanVien",
                onDelete: ReferentialAction.Restrict);
        }
    }
}
