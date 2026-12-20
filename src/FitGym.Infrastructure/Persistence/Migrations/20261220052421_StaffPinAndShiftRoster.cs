using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class StaffPinAndShiftRoster : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "CaPhuTrach",
                table: "NHAN_VIEN",
                type: "varchar(10)",
                unicode: false,
                maxLength: 10,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "MaPinHash",
                table: "AspNetUsers",
                type: "varchar(64)",
                unicode: false,
                maxLength: 64,
                nullable: true);

            migrationBuilder.CreateTable(
                name: "NHAN_SU",
                columns: table => new
                {
                    MaNhanSu = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    HoTen = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    SoDienThoai = table.Column<string>(type: "varchar(15)", unicode: false, maxLength: 15, nullable: false),
                    DangLam = table.Column<bool>(type: "bit", nullable: false, defaultValue: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_NHAN_SU", x => x.MaNhanSu);
                    table.CheckConstraint("CK_NHAN_SU_SoDienThoai", "[SoDienThoai] LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'");
                });

            migrationBuilder.CreateTable(
                name: "NHAT_KY_DANG_NHAP",
                columns: table => new
                {
                    Ma = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    ThoiDiem = table.Column<DateTime>(type: "datetime2", nullable: false),
                    DiaChiIp = table.Column<string>(type: "varchar(64)", unicode: false, maxLength: 64, nullable: false),
                    VaiTro = table.Column<string>(type: "varchar(20)", unicode: false, maxLength: 20, nullable: false),
                    KetQua = table.Column<string>(type: "varchar(20)", unicode: false, maxLength: 20, nullable: false),
                    MaTaiKhoan = table.Column<int>(type: "int", nullable: true),
                    NgoaiCa = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_NHAT_KY_DANG_NHAP", x => x.Ma);
                    table.CheckConstraint("CK_NHAT_KY_DANG_NHAP_KetQua", "[KetQua] IN ('ThanhCong','SaiMa','BiKhoa','DangXuat')");
                    table.CheckConstraint("CK_NHAT_KY_DANG_NHAP_VaiTro", "[VaiTro] IN ('QuanLy','NhanVien')");
                    table.ForeignKey(
                        name: "FK_NHAT_KY_DANG_NHAP_AspNetUsers_MaTaiKhoan",
                        column: x => x.MaTaiKhoan,
                        principalTable: "AspNetUsers",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "LICH_PHAN_CA",
                columns: table => new
                {
                    MaLich = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    Ngay = table.Column<DateTime>(type: "date", nullable: false),
                    Ca = table.Column<string>(type: "varchar(10)", unicode: false, maxLength: 10, nullable: false),
                    MaNhanSu = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_LICH_PHAN_CA", x => x.MaLich);
                    table.CheckConstraint("CK_LICH_PHAN_CA_Ca", "[Ca] IN ('Sang','Chieu')");
                    table.ForeignKey(
                        name: "FK_LICH_PHAN_CA_NHAN_SU_MaNhanSu",
                        column: x => x.MaNhanSu,
                        principalTable: "NHAN_SU",
                        principalColumn: "MaNhanSu",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_NHAN_VIEN_CaPhuTrach",
                table: "NHAN_VIEN",
                column: "CaPhuTrach",
                unique: true,
                filter: "[CaPhuTrach] IS NOT NULL");

            migrationBuilder.AddCheckConstraint(
                name: "CK_NHAN_VIEN_CaPhuTrach",
                table: "NHAN_VIEN",
                sql: "[CaPhuTrach] IS NULL OR [CaPhuTrach] IN ('Sang','Chieu')");

            migrationBuilder.CreateIndex(
                name: "IX_AspNetUsers_MaPinHash",
                table: "AspNetUsers",
                column: "MaPinHash",
                unique: true,
                filter: "[MaPinHash] IS NOT NULL");

            migrationBuilder.AddCheckConstraint(
                name: "CK_AspNetUsers_MaPinHash",
                table: "AspNetUsers",
                sql: "[MaPinHash] IS NULL OR (LEN([MaPinHash]) = 64 AND [MaPinHash] NOT LIKE '%[^0-9A-Fa-f]%')");

            migrationBuilder.CreateIndex(
                name: "IX_LICH_PHAN_CA_MaNhanSu",
                table: "LICH_PHAN_CA",
                column: "MaNhanSu");

            migrationBuilder.CreateIndex(
                name: "IX_LICH_PHAN_CA_Ngay_Ca",
                table: "LICH_PHAN_CA",
                columns: new[] { "Ngay", "Ca" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_NHAN_SU_SoDienThoai",
                table: "NHAN_SU",
                column: "SoDienThoai",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_NHAT_KY_DANG_NHAP_Ip_VaiTro_ThoiDiem",
                table: "NHAT_KY_DANG_NHAP",
                columns: new[] { "DiaChiIp", "VaiTro", "ThoiDiem" });

            migrationBuilder.CreateIndex(
                name: "IX_NHAT_KY_DANG_NHAP_MaTaiKhoan",
                table: "NHAT_KY_DANG_NHAP",
                column: "MaTaiKhoan");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "LICH_PHAN_CA");

            migrationBuilder.DropTable(
                name: "NHAT_KY_DANG_NHAP");

            migrationBuilder.DropTable(
                name: "NHAN_SU");

            migrationBuilder.DropIndex(
                name: "IX_NHAN_VIEN_CaPhuTrach",
                table: "NHAN_VIEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_NHAN_VIEN_CaPhuTrach",
                table: "NHAN_VIEN");

            migrationBuilder.DropIndex(
                name: "IX_AspNetUsers_MaPinHash",
                table: "AspNetUsers");

            migrationBuilder.DropCheckConstraint(
                name: "CK_AspNetUsers_MaPinHash",
                table: "AspNetUsers");

            migrationBuilder.DropColumn(
                name: "CaPhuTrach",
                table: "NHAN_VIEN");

            migrationBuilder.DropColumn(
                name: "MaPinHash",
                table: "AspNetUsers");
        }
    }
}
