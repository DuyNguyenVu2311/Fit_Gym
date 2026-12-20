using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class ProgressRecovery : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "LaKhoiDong",
                table: "CHI_TIET_BUOI_TAP",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.CreateTable(
                name: "CAI_DAT_HOI_VIEN",
                columns: table => new
                {
                    MaHoiVien = table.Column<int>(type: "int", nullable: false),
                    GioNhacNghiNgoi = table.Column<TimeOnly>(type: "time", nullable: false, defaultValue: new TimeOnly(7, 0, 0)),
                    BatNhacNghiNgoi = table.Column<bool>(type: "bit", nullable: false, defaultValue: true),
                    BatDinhDuong = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CAI_DAT_HOI_VIEN", x => x.MaHoiVien);
                    table.ForeignKey(
                        name: "FK_CAI_DAT_HOI_VIEN_HOI_VIEN_MaHoiVien",
                        column: x => x.MaHoiVien,
                        principalTable: "HOI_VIEN",
                        principalColumn: "MaHoiVien",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "CHECKIN_NGHI_NGOI",
                columns: table => new
                {
                    MaCheckIn = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaHoiVien = table.Column<int>(type: "int", nullable: false),
                    Ngay = table.Column<DateTime>(type: "date", nullable: false),
                    GioNgu = table.Column<decimal>(type: "decimal(3,1)", nullable: false),
                    NangLuong = table.Column<int>(type: "int", nullable: false),
                    DauCo = table.Column<int>(type: "int", nullable: false),
                    ThoiDiem = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CHECKIN_NGHI_NGOI", x => x.MaCheckIn);
                    table.CheckConstraint("CK_CHECKIN_NGHI_NGOI_GioNgu", "[GioNgu] BETWEEN 0 AND 16");
                    table.CheckConstraint("CK_CHECKIN_NGHI_NGOI_ThangDiem", "[NangLuong] BETWEEN 1 AND 5 AND [DauCo] BETWEEN 1 AND 5");
                    table.ForeignKey(
                        name: "FK_CHECKIN_NGHI_NGOI_HOI_VIEN_MaHoiVien",
                        column: x => x.MaHoiVien,
                        principalTable: "HOI_VIEN",
                        principalColumn: "MaHoiVien",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "THAM_SO_HE_THONG",
                columns: table => new
                {
                    MaThamSo = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false),
                    GiaTri = table.Column<decimal>(type: "decimal(9,3)", nullable: false),
                    DonVi = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    MoTa = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: false),
                    NguonThamKhao = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_THAM_SO_HE_THONG", x => x.MaThamSo);
                });

            migrationBuilder.CreateIndex(
                name: "IX_CHECKIN_NGHI_NGOI_MaHoiVien_Ngay",
                table: "CHECKIN_NGHI_NGOI",
                columns: new[] { "MaHoiVien", "Ngay" },
                unique: true);

            migrationBuilder.Sql(SeedSql);
        }

        /// Rule values for progress and rest check-in; reruns add nothing twice.
        internal const string SeedSql = """
            INSERT INTO THAM_SO_HE_THONG (MaThamSo, GiaTri, DonVi, MoTa, NguonThamKhao)
            SELECT v.MaThamSo, v.GiaTri, v.DonVi, v.MoTa, v.NguonThamKhao
            FROM (VALUES
                ('HE_SO_HIEP_GIAN_TIEP', 0.5, N'hiệp', N'Một hiệp tính cho nhóm cơ phụ của bài khi đếm số hiệp mỗi tuần',
                 N'Pelland và cộng sự 2025, cách đếm "fractional" (preprint SportRxiv, chưa bình duyệt)'),
                ('NGU_IT_GIO', 6, N'giờ', N'Ngủ dưới mức này thì gợi ý tập nhẹ hơn', N'Quy ước đồ án'),
                ('DAU_CO_CAO', 4, N'điểm 1-5', N'Đau cơ từ mức này thì gợi ý tập nhẹ hơn', N'Quy ước đồ án'),
                ('HE_SO_LAM_MUOT_CAN_NANG', 0.3, N'hệ số', N'Hệ số làm mượt hàm mũ cho đường xu hướng cân nặng', N'Quy ước đồ án')
            ) v(MaThamSo, GiaTri, DonVi, MoTa, NguonThamKhao)
            WHERE NOT EXISTS (SELECT 1 FROM THAM_SO_HE_THONG t WHERE t.MaThamSo = v.MaThamSo);
            """;

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CAI_DAT_HOI_VIEN");

            migrationBuilder.DropTable(
                name: "CHECKIN_NGHI_NGOI");

            migrationBuilder.DropTable(
                name: "THAM_SO_HE_THONG");

            migrationBuilder.DropColumn(
                name: "LaKhoiDong",
                table: "CHI_TIET_BUOI_TAP");
        }
    }
}
