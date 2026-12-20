using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class Swarm19DailyCheckInAndAccount : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AlterColumn<string>(
                name: "SoDienThoai",
                table: "HOI_VIEN",
                type: "nvarchar(15)",
                maxLength: 15,
                nullable: false,
                oldClrType: typeof(string),
                oldType: "nvarchar(256)",
                oldMaxLength: 256);

            migrationBuilder.AddColumn<string>(
                name: "SucKhoe",
                table: "CHECKIN_NGHI_NGOI",
                type: "varchar(10)",
                unicode: false,
                maxLength: 10,
                nullable: false,
                defaultValue: "Khoe");

            migrationBuilder.AddColumn<int>(
                name: "TamTrang",
                table: "CHECKIN_NGHI_NGOI",
                type: "int",
                nullable: false,
                defaultValue: 3);

            migrationBuilder.AddColumn<DateTime>(
                name: "NgayHoanCheckIn",
                table: "CAI_DAT_HOI_VIEN",
                type: "date",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "CHECKIN_DAU_CO",
                columns: table => new
                {
                    MaCheckInDauCo = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaCheckIn = table.Column<int>(type: "int", nullable: false),
                    NhomCo = table.Column<string>(type: "nvarchar(30)", maxLength: 30, nullable: false),
                    MucDau = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CHECKIN_DAU_CO", x => x.MaCheckInDauCo);
                    table.CheckConstraint("CK_CHECKIN_DAU_CO_MucDau", "[MucDau] BETWEEN 1 AND 5");
                    table.CheckConstraint("CK_CHECKIN_DAU_CO_NhomCo", "[NhomCo] IN (N'Ngực',N'Lưng',N'Vai',N'Tay trước',N'Tay sau',N'Bụng',N'Mông',N'Đùi trước',N'Đùi sau',N'Bắp chân')");
                    table.ForeignKey(
                        name: "FK_CHECKIN_DAU_CO_CHECKIN_NGHI_NGOI_MaCheckIn",
                        column: x => x.MaCheckIn,
                        principalTable: "CHECKIN_NGHI_NGOI",
                        principalColumn: "MaCheckIn",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "YEU_CAU_DAT_LAI_MAT_KHAU",
                columns: table => new
                {
                    MaYeuCau = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaHoiVien = table.Column<int>(type: "int", nullable: false),
                    SoDienThoai = table.Column<string>(type: "nvarchar(15)", maxLength: 15, nullable: false),
                    TrangThai = table.Column<string>(type: "varchar(20)", unicode: false, maxLength: 20, nullable: false, defaultValue: "ChoXuLy"),
                    GhiChu = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: true),
                    NgayTao = table.Column<DateTime>(type: "datetime2", nullable: false),
                    MaNhanVienXuLy = table.Column<int>(type: "int", nullable: true),
                    NgayXuLy = table.Column<DateTime>(type: "datetime2", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_YEU_CAU_DAT_LAI_MAT_KHAU", x => x.MaYeuCau);
                    table.CheckConstraint("CK_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai", "[SoDienThoai] LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'");
                    table.CheckConstraint("CK_YEU_CAU_DAT_LAI_MAT_KHAU_TrangThai", "[TrangThai] IN ('ChoXuLy','DaXuLy','TuChoi')");
                    table.ForeignKey(
                        name: "FK_YEU_CAU_DAT_LAI_MAT_KHAU_HOI_VIEN_MaHoiVien",
                        column: x => x.MaHoiVien,
                        principalTable: "HOI_VIEN",
                        principalColumn: "MaHoiVien",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_YEU_CAU_DAT_LAI_MAT_KHAU_NHAN_VIEN_MaNhanVienXuLy",
                        column: x => x.MaNhanVienXuLy,
                        principalTable: "NHAN_VIEN",
                        principalColumn: "MaNhanVien",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_HOI_VIEN_SoDienThoai",
                table: "HOI_VIEN",
                column: "SoDienThoai",
                unique: true,
                filter: "[LaHeThong] = 0");

            migrationBuilder.AddCheckConstraint(
                name: "CK_HOI_VIEN_SoDienThoai",
                table: "HOI_VIEN",
                sql: "[LaHeThong] = 1 OR [SoDienThoai] LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHECKIN_NGHI_NGOI_SucKhoe",
                table: "CHECKIN_NGHI_NGOI",
                sql: "[SucKhoe] IN ('Khoe','Met','Om')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHECKIN_NGHI_NGOI_TamTrang",
                table: "CHECKIN_NGHI_NGOI",
                sql: "[TamTrang] BETWEEN 1 AND 5");

            migrationBuilder.CreateIndex(
                name: "IX_CHECKIN_DAU_CO_MaCheckIn_NhomCo",
                table: "CHECKIN_DAU_CO",
                columns: new[] { "MaCheckIn", "NhomCo" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_YEU_CAU_DAT_LAI_MAT_KHAU_MaHoiVien",
                table: "YEU_CAU_DAT_LAI_MAT_KHAU",
                column: "MaHoiVien");

            migrationBuilder.CreateIndex(
                name: "IX_YEU_CAU_DAT_LAI_MAT_KHAU_MaNhanVienXuLy",
                table: "YEU_CAU_DAT_LAI_MAT_KHAU",
                column: "MaNhanVienXuLy");

            migrationBuilder.CreateIndex(
                name: "IX_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai_ChoXuLy",
                table: "YEU_CAU_DAT_LAI_MAT_KHAU",
                column: "SoDienThoai",
                unique: true,
                filter: "[TrangThai] = 'ChoXuLy'");

            migrationBuilder.CreateIndex(
                name: "IX_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai_NgayTao",
                table: "YEU_CAU_DAT_LAI_MAT_KHAU",
                columns: new[] { "SoDienThoai", "NgayTao" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CHECKIN_DAU_CO");

            migrationBuilder.DropTable(
                name: "YEU_CAU_DAT_LAI_MAT_KHAU");

            migrationBuilder.DropIndex(
                name: "IX_HOI_VIEN_SoDienThoai",
                table: "HOI_VIEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_HOI_VIEN_SoDienThoai",
                table: "HOI_VIEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CHECKIN_NGHI_NGOI_SucKhoe",
                table: "CHECKIN_NGHI_NGOI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CHECKIN_NGHI_NGOI_TamTrang",
                table: "CHECKIN_NGHI_NGOI");

            migrationBuilder.DropColumn(
                name: "SucKhoe",
                table: "CHECKIN_NGHI_NGOI");

            migrationBuilder.DropColumn(
                name: "TamTrang",
                table: "CHECKIN_NGHI_NGOI");

            migrationBuilder.DropColumn(
                name: "NgayHoanCheckIn",
                table: "CAI_DAT_HOI_VIEN");

            migrationBuilder.AlterColumn<string>(
                name: "SoDienThoai",
                table: "HOI_VIEN",
                type: "nvarchar(256)",
                maxLength: 256,
                nullable: false,
                oldClrType: typeof(string),
                oldType: "nvarchar(15)",
                oldMaxLength: 15);
        }
    }
}
