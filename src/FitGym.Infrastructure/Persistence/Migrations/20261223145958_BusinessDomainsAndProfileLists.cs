using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class BusinessDomainsAndProfileLists : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "LyDoVaoLai",
                table: "LICH_SU_CHECKIN",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "DaKhaiBaoDungCu",
                table: "HO_SO_TAP_LUYEN",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AlterColumn<decimal>(
                name: "ChenhLech",
                table: "CA_LAM",
                type: "decimal(18,2)",
                nullable: false,
                computedColumnSql: "[TienMatThucDem] - [TienMatHeThong]",
                stored: true,
                oldClrType: typeof(decimal),
                oldType: "decimal(18,2)");

            migrationBuilder.CreateTable(
                name: "HO_SO_DUNG_CU",
                columns: table => new
                {
                    MaHoSo = table.Column<int>(type: "int", nullable: false),
                    MaDungCu = table.Column<string>(type: "nvarchar(30)", maxLength: 30, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_HO_SO_DUNG_CU", x => new { x.MaHoSo, x.MaDungCu });
                    table.CheckConstraint("CK_HO_SO_DUNG_CU_MaDungCu", "[MaDungCu] IN (N'Dumbbell', N'Barbell', N'Machine', N'Cable', N'PullUpBar')");
                    table.ForeignKey(
                        name: "FK_HO_SO_DUNG_CU_HO_SO_TAP_LUYEN_MaHoSo",
                        column: x => x.MaHoSo,
                        principalTable: "HO_SO_TAP_LUYEN",
                        principalColumn: "MaHoSo",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "HO_SO_NHOM_CO_UU_TIEN",
                columns: table => new
                {
                    MaHoSo = table.Column<int>(type: "int", nullable: false),
                    NhomCo = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_HO_SO_NHOM_CO_UU_TIEN", x => new { x.MaHoSo, x.NhomCo });
                    table.CheckConstraint("CK_HO_SO_NHOM_CO_NhomCo", "[NhomCo] IN (N'Ngực', N'Lưng', N'Vai', N'Tay trước', N'Tay sau', N'Bụng', N'Mông', N'Đùi trước', N'Đùi sau', N'Bắp chân')");
                    table.ForeignKey(
                        name: "FK_HO_SO_NHOM_CO_UU_TIEN_HO_SO_TAP_LUYEN_MaHoSo",
                        column: x => x.MaHoSo,
                        principalTable: "HO_SO_TAP_LUYEN",
                        principalColumn: "MaHoSo",
                        onDelete: ReferentialAction.Cascade);
                });

            // The sample generator wrote two shifts with a negative counted drawer; a count cannot be below zero.
            migrationBuilder.Sql("UPDATE CA_LAM SET TienMatThucDem = 0, GhiChu = N'Dữ liệu mẫu' WHERE TienMatThucDem < 0 AND GhiChu LIKE N'Dữ liệu mẫu%';");

            // Split the two comma-separated columns into rows; NULL equipment meant "not answered yet".
            migrationBuilder.Sql("""
                UPDATE HO_SO_TAP_LUYEN SET DaKhaiBaoDungCu = 1 WHERE DungCu IS NOT NULL;
                INSERT HO_SO_DUNG_CU (MaHoSo, MaDungCu)
                SELECT DISTINCT h.MaHoSo, LTRIM(RTRIM(s.value)) FROM HO_SO_TAP_LUYEN h CROSS APPLY STRING_SPLIT(h.DungCu, ',') s WHERE LTRIM(RTRIM(s.value)) <> '';
                INSERT HO_SO_NHOM_CO_UU_TIEN (MaHoSo, NhomCo)
                SELECT DISTINCT h.MaHoSo, LTRIM(RTRIM(s.value)) FROM HO_SO_TAP_LUYEN h CROSS APPLY STRING_SPLIT(h.NhomCoUuTien, ',') s WHERE LTRIM(RTRIM(s.value)) <> '';
                """);

            migrationBuilder.DropColumn(
                name: "DungCu",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.DropColumn(
                name: "NhomCoUuTien",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.AddCheckConstraint(
                name: "CK_THIET_BI_TrangThai",
                table: "THIET_BI",
                sql: "[TrangThai] IN (N'HoatDong', N'DangBaoTri', N'NgungSuDung')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_THANH_TOAN_PhuongThuc",
                table: "THANH_TOAN",
                sql: "[PhuongThuc] IN (N'TienMat', N'QR')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_THANH_TOAN_TrangThai",
                table: "THANH_TOAN",
                sql: "[TrangThai] IN (N'ChoThanhToan', N'ThanhCong', N'ThatBai')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_PHIEU_KHO_LoaiPhieu",
                table: "PHIEU_NHAP_XUAT_KHO",
                sql: "[LoaiPhieu] IN (N'Nhap', N'Xuat', N'Ban')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_PHIEU_KHO_TrangThai",
                table: "PHIEU_NHAP_XUAT_KHO",
                sql: "[TrangThai] IN (N'BanNhap', N'DangXacNhan', N'DaXacNhan', N'ChoThanhToan', N'DaHuy')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_NHAN_VIEN_TrangThai",
                table: "NHAN_VIEN",
                sql: "[TrangThai] IN (N'HoatDong', N'NgungHoatDong')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHECKIN_LyDoVaoLai",
                table: "LICH_SU_CHECKIN",
                sql: "[LyDoVaoLai] IS NULL OR ([PhuongThuc] = N'ThuCong' AND LEN([LyDoVaoLai]) > 0)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHECKIN_NhanDienThatBai",
                table: "LICH_SU_CHECKIN",
                sql: "[TrangThai] <> N'NhanDienThatBai' OR [PhuongThuc] = N'KhuonMat'");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHECKIN_PhuongThuc",
                table: "LICH_SU_CHECKIN",
                sql: "[PhuongThuc] IN (N'ThuCong', N'MaQR', N'KhuonMat')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHECKIN_TrangThai",
                table: "LICH_SU_CHECKIN",
                sql: "[TrangThai] IN (N'ThanhCong', N'NhanDienThatBai')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_KHUYEN_MAI_TrangThai",
                table: "KHUYEN_MAI",
                sql: "[TrangThai] IN (N'HoatDong', N'DaDung')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_KE_HOACH_TrangThai",
                table: "KE_HOACH_TAP_LUYEN",
                sql: "[TrangThai] IN (N'DeXuat', N'DangApDung', N'DaKetThuc')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_HOI_VIEN_GioiTinh",
                table: "HOI_VIEN",
                sql: "[GioiTinh] IN (N'Nam', N'Nữ', N'Khác')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_HOI_VIEN_TrangThai",
                table: "HOI_VIEN",
                sql: "[TrangThai] IN (N'HoatDong', N'NgungHoatDong')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_HO_SO_NoiTap",
                table: "HO_SO_TAP_LUYEN",
                sql: "[NoiTap] IN (N'PhongGym', N'TaiNha')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_HO_SO_TrinhDo",
                table: "HO_SO_TAP_LUYEN",
                sql: "[TrinhDo] IN (N'Mới bắt đầu', N'Trung bình', N'Nâng cao')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_HANG_HOA_TrangThai",
                table: "HANG_HOA",
                sql: "[TrangThai] IN (N'HoatDong', N'NgungHoatDong')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_GOI_TAP_TrangThai",
                table: "GOI_TAP",
                sql: "[TrangThai] IN (N'HoatDong', N'NgungHoatDong')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_DANG_KY_TrangThai",
                table: "DANG_KY_GOI_TAP",
                sql: "[TrangThai] IN (N'ChoThanhToan', N'HieuLuc', N'DaHuy')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CA_LAM_GhiChu",
                table: "CA_LAM",
                sql: "[TienMatThucDem] = [TienMatHeThong] OR LEN(ISNULL([GhiChu], N'')) > 0");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CA_LAM_SoTien",
                table: "CA_LAM",
                sql: "[TienMatHeThong] >= 0 AND [TienMatThucDem] >= 0 AND [QrHeThong] >= 0");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CA_LAM_ThoiGian",
                table: "CA_LAM",
                sql: "[DenLuc] > [TuLuc]");

            migrationBuilder.AddCheckConstraint(
                name: "CK_BUOI_TAP_TrangThai",
                table: "BUOI_TAP",
                sql: "[TrangThai] IN (N'DaLenLich', N'HoanThanh')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_BAO_LUU_TrangThai",
                table: "BAO_LUU",
                sql: "[TrangThai] IN (N'ChoDuyet', N'DaDuyet', N'TuChoi')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_BAI_TAP_DungCu",
                table: "BAI_TAP",
                sql: "[DungCu] IN (N'Dumbbell', N'Barbell', N'Machine', N'Cable', N'PullUpBar')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_BAI_TAP_NhomCoChinh",
                table: "BAI_TAP",
                sql: "[NhomCoChinh] IN (N'Ngực', N'Lưng', N'Vai', N'Tay trước', N'Tay sau', N'Bụng', N'Mông', N'Đùi trước', N'Đùi sau', N'Bắp chân')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_AspNetUsers_TrangThai",
                table: "AspNetUsers",
                sql: "[TrangThai] IN (N'HoatDong', N'NgungHoatDong')");

            // Only Squat keeps AI form check (lecturer feedback 22/12/2026); the Push-up code stays for later work.
            migrationBuilder.Sql("UPDATE BAI_TAP SET HoTroAI = 0 WHERE TenBaiTap = N'Push-up';");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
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

            migrationBuilder.Sql("""
                UPDATE h SET DungCu = CASE WHEN h.DaKhaiBaoDungCu = 1 THEN ISNULL((SELECT STRING_AGG(d.MaDungCu, ',') FROM HO_SO_DUNG_CU d WHERE d.MaHoSo = h.MaHoSo), '') END,
                             NhomCoUuTien = (SELECT STRING_AGG(n.NhomCo, ',') FROM HO_SO_NHOM_CO_UU_TIEN n WHERE n.MaHoSo = h.MaHoSo)
                FROM HO_SO_TAP_LUYEN h;
                UPDATE BAI_TAP SET HoTroAI = 1 WHERE TenBaiTap = N'Push-up';
                """);

            migrationBuilder.DropTable(
                name: "HO_SO_DUNG_CU");

            migrationBuilder.DropTable(
                name: "HO_SO_NHOM_CO_UU_TIEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_THIET_BI_TrangThai",
                table: "THIET_BI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_THANH_TOAN_PhuongThuc",
                table: "THANH_TOAN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_THANH_TOAN_TrangThai",
                table: "THANH_TOAN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_PHIEU_KHO_LoaiPhieu",
                table: "PHIEU_NHAP_XUAT_KHO");

            migrationBuilder.DropCheckConstraint(
                name: "CK_PHIEU_KHO_TrangThai",
                table: "PHIEU_NHAP_XUAT_KHO");

            migrationBuilder.DropCheckConstraint(
                name: "CK_NHAN_VIEN_TrangThai",
                table: "NHAN_VIEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CHECKIN_LyDoVaoLai",
                table: "LICH_SU_CHECKIN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CHECKIN_NhanDienThatBai",
                table: "LICH_SU_CHECKIN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CHECKIN_PhuongThuc",
                table: "LICH_SU_CHECKIN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CHECKIN_TrangThai",
                table: "LICH_SU_CHECKIN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_KHUYEN_MAI_TrangThai",
                table: "KHUYEN_MAI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_KE_HOACH_TrangThai",
                table: "KE_HOACH_TAP_LUYEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_HOI_VIEN_GioiTinh",
                table: "HOI_VIEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_HOI_VIEN_TrangThai",
                table: "HOI_VIEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_HO_SO_NoiTap",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_HO_SO_TrinhDo",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_HANG_HOA_TrangThai",
                table: "HANG_HOA");

            migrationBuilder.DropCheckConstraint(
                name: "CK_GOI_TAP_TrangThai",
                table: "GOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_DANG_KY_TrangThai",
                table: "DANG_KY_GOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CA_LAM_GhiChu",
                table: "CA_LAM");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CA_LAM_SoTien",
                table: "CA_LAM");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CA_LAM_ThoiGian",
                table: "CA_LAM");

            migrationBuilder.DropCheckConstraint(
                name: "CK_BUOI_TAP_TrangThai",
                table: "BUOI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_BAO_LUU_TrangThai",
                table: "BAO_LUU");

            migrationBuilder.DropCheckConstraint(
                name: "CK_BAI_TAP_DungCu",
                table: "BAI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_BAI_TAP_NhomCoChinh",
                table: "BAI_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_AspNetUsers_TrangThai",
                table: "AspNetUsers");

            migrationBuilder.DropColumn(
                name: "LyDoVaoLai",
                table: "LICH_SU_CHECKIN");

            migrationBuilder.DropColumn(
                name: "DaKhaiBaoDungCu",
                table: "HO_SO_TAP_LUYEN");

            // A computed column cannot be altered back into a stored one: replace it and refill it.
            migrationBuilder.DropColumn(name: "ChenhLech", table: "CA_LAM");
            migrationBuilder.AddColumn<decimal>(name: "ChenhLech", table: "CA_LAM", type: "decimal(18,2)", nullable: false, defaultValue: 0m);
            migrationBuilder.Sql("UPDATE CA_LAM SET ChenhLech = TienMatThucDem - TienMatHeThong;");
        }
    }
}
