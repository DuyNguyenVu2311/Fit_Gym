using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class NutritionTables : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "HO_SO_DINH_DUONG",
                columns: table => new
                {
                    MaHoiVien = table.Column<int>(type: "int", nullable: false),
                    MucTieu = table.Column<string>(type: "nvarchar(30)", maxLength: 30, nullable: false),
                    HeSoVanDong = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    NganSachNgayVnd = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    BenhThan = table.Column<bool>(type: "bit", nullable: false),
                    MangThai = table.Column<bool>(type: "bit", nullable: false),
                    ChoConBu = table.Column<bool>(type: "bit", nullable: false),
                    BenhNenKhac = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_HO_SO_DINH_DUONG", x => x.MaHoiVien);
                    table.CheckConstraint("CK_HO_SO_DINH_DUONG_HeSoVanDong", "[HeSoVanDong] BETWEEN 1.2 AND 1.9");
                    table.CheckConstraint("CK_HO_SO_DINH_DUONG_MucTieu", "[MucTieu] IN (N'Giảm cân',N'Tăng cân',N'Duy trì',N'Tăng cơ giảm mỡ')");
                    table.CheckConstraint("CK_HO_SO_DINH_DUONG_NganSach", "[NganSachNgayVnd] > 0");
                    table.ForeignKey(
                        name: "FK_HO_SO_DINH_DUONG_HOI_VIEN_MaHoiVien",
                        column: x => x.MaHoiVien,
                        principalTable: "HOI_VIEN",
                        principalColumn: "MaHoiVien",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "MON_AN",
                columns: table => new
                {
                    MaMonAn = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    TenMon = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    LoaiBua = table.Column<string>(type: "varchar(12)", unicode: false, maxLength: 12, nullable: false),
                    CachCheBien = table.Column<string>(type: "varchar(30)", unicode: false, maxLength: 30, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_MON_AN", x => x.MaMonAn);
                    table.CheckConstraint("CK_MON_AN_CachCheBien", "[CachCheBien] IN ('Luoc','Hap','ApChao','Canh','NoiChienKhongDau','Song')");
                    table.CheckConstraint("CK_MON_AN_LoaiBua", "[LoaiBua] IN ('Sang','Trua','Toi')");
                });

            migrationBuilder.CreateTable(
                name: "NGUONG_AN_TOAN",
                columns: table => new
                {
                    MaNguong = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false),
                    GiaTri = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    DonVi = table.Column<string>(type: "nvarchar(40)", maxLength: 40, nullable: false),
                    MucCanhBao = table.Column<string>(type: "varchar(20)", unicode: false, maxLength: 20, nullable: false),
                    DieuKienApDung = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false),
                    Nguon = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_NGUONG_AN_TOAN", x => x.MaNguong);
                    table.CheckConstraint("CK_NGUONG_AN_TOAN_GiaTri", "[GiaTri] >= 0");
                    table.CheckConstraint("CK_NGUONG_AN_TOAN_MucCanhBao", "[MucCanhBao] IN ('Reminder','Red','Info')");
                });

            migrationBuilder.CreateTable(
                name: "NOI_BAN",
                columns: table => new
                {
                    MaNoiBan = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    TenNoiBan = table.Column<string>(type: "nvarchar(120)", maxLength: 120, nullable: false),
                    LoaiNoiBan = table.Column<string>(type: "varchar(20)", unicode: false, maxLength: 20, nullable: false),
                    KhuVuc = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_NOI_BAN", x => x.MaNoiBan);
                    table.CheckConstraint("CK_NOI_BAN_Loai", "[LoaiNoiBan] IN ('SieuThi','TienLoi','BachHoa','Cho')");
                });

            migrationBuilder.CreateTable(
                name: "THUC_PHAM",
                columns: table => new
                {
                    MaThucPham = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    TenThucPham = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    NhomNOVA = table.Column<int>(type: "int", nullable: false),
                    KcalMoi100G = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    ProteinGMoi100G = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    ChatBeoGMoi100G = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    ChatBeoBaoHoaGMoi100G = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    DuongTuDoGMoi100G = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    MuoiGMoi100G = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    LaThitDo = table.Column<bool>(type: "bit", nullable: false),
                    LaThitCheBien = table.Column<bool>(type: "bit", nullable: false),
                    LaCaNhieuThuyNgan = table.Column<bool>(type: "bit", nullable: false),
                    Nguon = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_THUC_PHAM", x => x.MaThucPham);
                    table.CheckConstraint("CK_THUC_PHAM_DinhDuong", "[KcalMoi100G] >= 0 AND [ProteinGMoi100G] >= 0 AND [ChatBeoGMoi100G] >= 0 AND [ChatBeoBaoHoaGMoi100G] >= 0 AND [DuongTuDoGMoi100G] >= 0 AND [MuoiGMoi100G] >= 0");
                    table.CheckConstraint("CK_THUC_PHAM_NhomNOVA", "[NhomNOVA] BETWEEN 1 AND 4");
                });

            migrationBuilder.CreateTable(
                name: "BUA_AN_GOI_Y",
                columns: table => new
                {
                    MaBuaAn = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaHoiVien = table.Column<int>(type: "int", nullable: false),
                    Ngay = table.Column<DateTime>(type: "date", nullable: false),
                    LoaiBua = table.Column<string>(type: "varchar(12)", unicode: false, maxLength: 12, nullable: false),
                    MaMonAn = table.Column<int>(type: "int", nullable: false),
                    TrangThai = table.Column<string>(type: "varchar(12)", unicode: false, maxLength: 12, nullable: false, defaultValue: "GoiY")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_BUA_AN_GOI_Y", x => x.MaBuaAn);
                    table.CheckConstraint("CK_BUA_AN_GOI_Y_LoaiBua", "[LoaiBua] IN ('Sang','Trua','Toi')");
                    table.CheckConstraint("CK_BUA_AN_GOI_Y_TrangThai", "[TrangThai] IN ('GoiY','DaAn','AnKhac')");
                    table.ForeignKey(
                        name: "FK_BUA_AN_GOI_Y_HOI_VIEN_MaHoiVien",
                        column: x => x.MaHoiVien,
                        principalTable: "HOI_VIEN",
                        principalColumn: "MaHoiVien",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_BUA_AN_GOI_Y_MON_AN_MaMonAn",
                        column: x => x.MaMonAn,
                        principalTable: "MON_AN",
                        principalColumn: "MaMonAn",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "CONG_THUC_MON",
                columns: table => new
                {
                    MaMonAn = table.Column<int>(type: "int", nullable: false),
                    MaThucPham = table.Column<int>(type: "int", nullable: false),
                    SoGram = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    SoTrung = table.Column<decimal>(type: "decimal(18,2)", nullable: true),
                    SoPhanCaNhieuThuyNgan = table.Column<decimal>(type: "decimal(18,2)", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CONG_THUC_MON", x => new { x.MaMonAn, x.MaThucPham });
                    table.CheckConstraint("CK_CONG_THUC_MON_SoGram", "[SoGram] > 0");
                    table.CheckConstraint("CK_CONG_THUC_MON_SoPhanCa", "[SoPhanCaNhieuThuyNgan] IS NULL OR [SoPhanCaNhieuThuyNgan] >= 0");
                    table.CheckConstraint("CK_CONG_THUC_MON_SoTrung", "[SoTrung] IS NULL OR [SoTrung] >= 0");
                    table.ForeignKey(
                        name: "FK_CONG_THUC_MON_MON_AN_MaMonAn",
                        column: x => x.MaMonAn,
                        principalTable: "MON_AN",
                        principalColumn: "MaMonAn",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_CONG_THUC_MON_THUC_PHAM_MaThucPham",
                        column: x => x.MaThucPham,
                        principalTable: "THUC_PHAM",
                        principalColumn: "MaThucPham",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "GIA_RIENG_HOI_VIEN",
                columns: table => new
                {
                    MaHoiVien = table.Column<int>(type: "int", nullable: false),
                    MaThucPham = table.Column<int>(type: "int", nullable: false),
                    GiaVnd = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    KhoiLuongGram = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    NgayCapNhat = table.Column<DateTime>(type: "date", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_GIA_RIENG_HOI_VIEN", x => new { x.MaHoiVien, x.MaThucPham });
                    table.CheckConstraint("CK_GIA_RIENG_HOI_VIEN_Gia", "[GiaVnd] > 0");
                    table.CheckConstraint("CK_GIA_RIENG_HOI_VIEN_KhoiLuong", "[KhoiLuongGram] > 0");
                    table.ForeignKey(
                        name: "FK_GIA_RIENG_HOI_VIEN_HOI_VIEN_MaHoiVien",
                        column: x => x.MaHoiVien,
                        principalTable: "HOI_VIEN",
                        principalColumn: "MaHoiVien",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_GIA_RIENG_HOI_VIEN_THUC_PHAM_MaThucPham",
                        column: x => x.MaThucPham,
                        principalTable: "THUC_PHAM",
                        principalColumn: "MaThucPham",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "GIA_THUC_PHAM",
                columns: table => new
                {
                    MaGia = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    MaThucPham = table.Column<int>(type: "int", nullable: false),
                    MaNoiBan = table.Column<int>(type: "int", nullable: false),
                    GiaVnd = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    KhoiLuongGram = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    NgayGhiNhan = table.Column<DateTime>(type: "date", nullable: false),
                    LaKhuyenMai = table.Column<bool>(type: "bit", nullable: false),
                    LaDuLieuMau = table.Column<bool>(type: "bit", nullable: false),
                    NguonUrl = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_GIA_THUC_PHAM", x => x.MaGia);
                    table.CheckConstraint("CK_GIA_THUC_PHAM_Gia", "[GiaVnd] > 0");
                    table.CheckConstraint("CK_GIA_THUC_PHAM_KhoiLuong", "[KhoiLuongGram] > 0");
                    table.ForeignKey(
                        name: "FK_GIA_THUC_PHAM_NOI_BAN_MaNoiBan",
                        column: x => x.MaNoiBan,
                        principalTable: "NOI_BAN",
                        principalColumn: "MaNoiBan",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_GIA_THUC_PHAM_THUC_PHAM_MaThucPham",
                        column: x => x.MaThucPham,
                        principalTable: "THUC_PHAM",
                        principalColumn: "MaThucPham",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_BUA_AN_GOI_Y_MaHoiVien_Ngay_LoaiBua",
                table: "BUA_AN_GOI_Y",
                columns: new[] { "MaHoiVien", "Ngay", "LoaiBua" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_BUA_AN_GOI_Y_MaMonAn",
                table: "BUA_AN_GOI_Y",
                column: "MaMonAn");

            migrationBuilder.CreateIndex(
                name: "IX_CONG_THUC_MON_MaThucPham",
                table: "CONG_THUC_MON",
                column: "MaThucPham");

            migrationBuilder.CreateIndex(
                name: "IX_GIA_RIENG_HOI_VIEN_MaThucPham",
                table: "GIA_RIENG_HOI_VIEN",
                column: "MaThucPham");

            migrationBuilder.CreateIndex(
                name: "IX_GIA_THUC_PHAM_MaNoiBan",
                table: "GIA_THUC_PHAM",
                column: "MaNoiBan");

            migrationBuilder.CreateIndex(
                name: "IX_GIA_THUC_PHAM_MaThucPham_MaNoiBan_NgayGhiNhan",
                table: "GIA_THUC_PHAM",
                columns: new[] { "MaThucPham", "MaNoiBan", "NgayGhiNhan" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_GIA_THUC_PHAM_MaThucPham_NgayGhiNhan",
                table: "GIA_THUC_PHAM",
                columns: new[] { "MaThucPham", "NgayGhiNhan" });

            migrationBuilder.CreateIndex(
                name: "IX_MON_AN_TenMon_LoaiBua",
                table: "MON_AN",
                columns: new[] { "TenMon", "LoaiBua" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_NOI_BAN_TenNoiBan",
                table: "NOI_BAN",
                column: "TenNoiBan",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_THUC_PHAM_TenThucPham",
                table: "THUC_PHAM",
                column: "TenThucPham",
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "BUA_AN_GOI_Y");

            migrationBuilder.DropTable(
                name: "CONG_THUC_MON");

            migrationBuilder.DropTable(
                name: "GIA_RIENG_HOI_VIEN");

            migrationBuilder.DropTable(
                name: "GIA_THUC_PHAM");

            migrationBuilder.DropTable(
                name: "HO_SO_DINH_DUONG");

            migrationBuilder.DropTable(
                name: "NGUONG_AN_TOAN");

            migrationBuilder.DropTable(
                name: "MON_AN");

            migrationBuilder.DropTable(
                name: "NOI_BAN");

            migrationBuilder.DropTable(
                name: "THUC_PHAM");
        }
    }
}
