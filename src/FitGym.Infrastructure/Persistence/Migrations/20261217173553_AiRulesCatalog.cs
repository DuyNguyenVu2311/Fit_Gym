using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AiRulesCatalog : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "CAU_HINH_AI_BAI_TAP",
                columns: table => new
                {
                    MaBaiTap = table.Column<int>(type: "int", nullable: false),
                    PhienBanLuat = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    HuongDanDatMay = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    NhacThuLai = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    DoRoToiThieu = table.Column<decimal>(type: "decimal(3,2)", nullable: false),
                    CuaSoLamMuot = table.Column<int>(type: "int", nullable: false),
                    GiayMatKhung = table.Column<decimal>(type: "decimal(4,1)", nullable: false),
                    GocDung = table.Column<decimal>(type: "decimal(5,1)", nullable: false),
                    GocXuong = table.Column<decimal>(type: "decimal(5,1)", nullable: false),
                    SoRepLoiToiThieu = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CAU_HINH_AI_BAI_TAP", x => x.MaBaiTap);
                    table.CheckConstraint("CK_CAU_HINH_AI_DoRo", "[DoRoToiThieu] > 0 AND [DoRoToiThieu] <= 1");
                    table.CheckConstraint("CK_CAU_HINH_AI_Goc", "[GocXuong] > 0 AND [GocXuong] < [GocDung] AND [GocDung] <= 180");
                    table.CheckConstraint("CK_CAU_HINH_AI_SoNguyen", "[CuaSoLamMuot] >= 1 AND [SoRepLoiToiThieu] >= 1 AND [GiayMatKhung] > 0");
                    table.ForeignKey(
                        name: "FK_CAU_HINH_AI_BAI_TAP_BAI_TAP_MaBaiTap",
                        column: x => x.MaBaiTap,
                        principalTable: "BAI_TAP",
                        principalColumn: "MaBaiTap",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "DANH_MUC_LOI_AI",
                columns: table => new
                {
                    MaLoi = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false),
                    MaBaiTap = table.Column<int>(type: "int", nullable: false),
                    ThuTu = table.Column<int>(type: "int", nullable: false),
                    TenLoi = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    ChiSo = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false),
                    DonVi = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    NguongMin = table.Column<decimal>(type: "decimal(9,4)", nullable: true),
                    NguongMax = table.Column<decimal>(type: "decimal(9,4)", nullable: true),
                    MucDo = table.Column<int>(type: "int", nullable: false),
                    LoiKhuyen = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    CauDat = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    ChiSoGoc = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: true),
                    SoRepGop = table.Column<int>(type: "int", nullable: false),
                    SoRepToiThieu = table.Column<int>(type: "int", nullable: false),
                    NguonThamKhao = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_DANH_MUC_LOI_AI", x => x.MaLoi);
                    table.CheckConstraint("CK_DANH_MUC_LOI_AI_MucDo", "[MucDo] BETWEEN 1 AND 3");
                    table.CheckConstraint("CK_DANH_MUC_LOI_AI_Nguong", "([NguongMin] IS NOT NULL OR [NguongMax] IS NOT NULL) AND ([NguongMin] IS NULL OR [NguongMax] IS NULL OR [NguongMin] <= [NguongMax])");
                    table.CheckConstraint("CK_DANH_MUC_LOI_AI_SoRep", "[SoRepGop] >= 1 AND [SoRepToiThieu] >= 1 AND [ThuTu] >= 1");
                    table.ForeignKey(
                        name: "FK_DANH_MUC_LOI_AI_BAI_TAP_MaBaiTap",
                        column: x => x.MaBaiTap,
                        principalTable: "BAI_TAP",
                        principalColumn: "MaBaiTap",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "BAI_SUA_LOI",
                columns: table => new
                {
                    MaLoi = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false),
                    MaBaiTapSua = table.Column<int>(type: "int", nullable: false),
                    ThuTu = table.Column<int>(type: "int", nullable: false),
                    SoHiep = table.Column<int>(type: "int", nullable: false),
                    SoLan = table.Column<int>(type: "int", nullable: false),
                    NguonThamKhao = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_BAI_SUA_LOI", x => new { x.MaLoi, x.MaBaiTapSua });
                    table.CheckConstraint("CK_BAI_SUA_LOI_SoLuong", "[SoHiep] BETWEEN 1 AND 10 AND [SoLan] BETWEEN 1 AND 100 AND [ThuTu] >= 1");
                    table.ForeignKey(
                        name: "FK_BAI_SUA_LOI_BAI_TAP_MaBaiTapSua",
                        column: x => x.MaBaiTapSua,
                        principalTable: "BAI_TAP",
                        principalColumn: "MaBaiTap",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_BAI_SUA_LOI_DANH_MUC_LOI_AI_MaLoi",
                        column: x => x.MaLoi,
                        principalTable: "DANH_MUC_LOI_AI",
                        principalColumn: "MaLoi",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "BAI_THEM_BUOI_TAP",
                columns: table => new
                {
                    MaBuoiTap = table.Column<int>(type: "int", nullable: false),
                    MaBaiTap = table.Column<int>(type: "int", nullable: false),
                    SoHiep = table.Column<int>(type: "int", nullable: false),
                    SoLan = table.Column<int>(type: "int", nullable: false),
                    MaLoiNguon = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: true),
                    NgayThem = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_BAI_THEM_BUOI_TAP", x => new { x.MaBuoiTap, x.MaBaiTap });
                    table.CheckConstraint("CK_BAI_THEM_BUOI_TAP_SoLuong", "[SoHiep] BETWEEN 1 AND 10 AND [SoLan] BETWEEN 1 AND 100");
                    table.ForeignKey(
                        name: "FK_BAI_THEM_BUOI_TAP_BAI_TAP_MaBaiTap",
                        column: x => x.MaBaiTap,
                        principalTable: "BAI_TAP",
                        principalColumn: "MaBaiTap",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_BAI_THEM_BUOI_TAP_BUOI_TAP_MaBuoiTap",
                        column: x => x.MaBuoiTap,
                        principalTable: "BUOI_TAP",
                        principalColumn: "MaBuoiTap",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_BAI_THEM_BUOI_TAP_DANH_MUC_LOI_AI_MaLoiNguon",
                        column: x => x.MaLoiNguon,
                        principalTable: "DANH_MUC_LOI_AI",
                        principalColumn: "MaLoi",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_CHI_TIET_LOI_AI_MaLoi",
                table: "CHI_TIET_LOI_AI",
                column: "MaLoi");

            migrationBuilder.CreateIndex(
                name: "IX_BAI_SUA_LOI_MaBaiTapSua",
                table: "BAI_SUA_LOI",
                column: "MaBaiTapSua");

            migrationBuilder.CreateIndex(
                name: "IX_BAI_THEM_BUOI_TAP_MaBaiTap",
                table: "BAI_THEM_BUOI_TAP",
                column: "MaBaiTap");

            migrationBuilder.CreateIndex(
                name: "IX_BAI_THEM_BUOI_TAP_MaLoiNguon",
                table: "BAI_THEM_BUOI_TAP",
                column: "MaLoiNguon");

            migrationBuilder.CreateIndex(
                name: "IX_DANH_MUC_LOI_AI_MaBaiTap_ThuTu",
                table: "DANH_MUC_LOI_AI",
                columns: new[] { "MaBaiTap", "ThuTu" },
                unique: true);

            // luat-1.0 from assets/ai/*_rules.json; must land before the FK because CHI_TIET_LOI_AI already holds these codes.
            // Same block at the end of database/FitGym_danh_muc.sql for a new database, where Squat and Push-up come from that script.
            migrationBuilder.Sql(SeedSql);

            migrationBuilder.AddForeignKey(
                name: "FK_CHI_TIET_LOI_AI_DANH_MUC_LOI_AI_MaLoi",
                table: "CHI_TIET_LOI_AI",
                column: "MaLoi",
                principalTable: "DANH_MUC_LOI_AI",
                principalColumn: "MaLoi",
                onDelete: ReferentialAction.Restrict);
        }

        internal const string SeedSql = """
            INSERT INTO CAU_HINH_AI_BAI_TAP (MaBaiTap, PhienBanLuat, HuongDanDatMay, NhacThuLai, DoRoToiThieu, CuaSoLamMuot, GiayMatKhung, GocDung, GocXuong, SoRepLoiToiThieu)
            SELECT b.MaBaiTap, v.PB, v.HD, v.NT, v.DR, v.CS, v.GM, v.GD, v.GX, v.SR
            FROM (VALUES
              (N'Squat', N'luat-1.0', N'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng so với camera, thấy cả người từ đầu đến bàn chân, đủ sáng.',
               N'Chưa đếm được lần nào. Đứng nghiêng, thấy toàn thân từ đầu đến bàn chân rồi thử lại.', 0.5, 3, 1.0, 160, 110, 2),
              (N'Push-up', N'luat-1.0', N'Đặt máy sát sàn (cao khoảng 20 đến 40 cm), cách khoảng 2 mét. Nằm nghiêng ngang so với camera, thấy rõ toàn thân từ vai, khuỷu tay, hông đến cổ chân, đủ sáng.',
               N'Chưa đếm được lần nào. Đặt máy sát sàn nhìn ngang người, thấy rõ từ vai đến cổ chân rồi thử lại.', 0.5, 3, 1.0, 155, 110, 2)
            ) v(Ten, PB, HD, NT, DR, CS, GM, GD, GX, SR)
            JOIN BAI_TAP b ON b.TenBaiTap = v.Ten
            WHERE NOT EXISTS (SELECT 1 FROM CAU_HINH_AI_BAI_TAP c WHERE c.MaBaiTap = b.MaBaiTap);

            INSERT INTO DANH_MUC_LOI_AI (MaLoi, MaBaiTap, ThuTu, TenLoi, ChiSo, DonVi, NguongMin, NguongMax, MucDo, LoiKhuyen, CauDat, ChiSoGoc, SoRepGop, SoRepToiThieu, NguonThamKhao)
            SELECT v.Ma, b.MaBaiTap, v.TT, v.TenLoi, v.ChiSo, v.DonVi, v.Mn, v.Mx, v.MD, v.LK, v.CD, v.Goc, v.Gop, v.TT2, v.Nguon
            FROM (VALUES
              (N'Squat', 'SQ-DEPTH', 1, N'Xuống chưa đủ sâu', 'minKneeDeg', N'°', NULL, 100, 2, N'Ngồi hông ra sau, xuống đến khi đùi gần song song với sàn.', N'Độ sâu đạt ở mọi lần.', NULL, 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
              (N'Squat', 'SQ-TORSO', 2, N'Thân người đổ về trước', 'torsoAtBottomDeg', N'°', NULL, 50, 2, N'Ưỡn ngực, nhìn thẳng phía trước, siết bụng trước khi xuống.', N'Thân người giữ thẳng tốt.', NULL, 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
              (N'Squat', 'SQ-HEEL', 3, N'Gót chân nhấc lên', 'heelRiseRatio', N'', NULL, 0.015, 1, N'Dồn lực qua gót chân, giữ cả bàn chân chạm sàn.', N'Gót chân giữ chạm sàn.', NULL, 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
              (N'Squat', 'SQ-TEMPO', 4, N'Xuống quá nhanh', 'descentSeconds', N' giây', 0.8, NULL, 1, N'Xuống chậm hơn, kiểm soát nhịp trong khoảng 2 giây.', N'Nhịp xuống có kiểm soát.', NULL, 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
              (N'Squat', 'SQ-FATIGUE', 5, N'Độ sâu giảm dần', 'depthLossDeg', N'°', NULL, 15, 1, N'Nghỉ lâu hơn hoặc giảm số lần mỗi hiệp.', N'Độ sâu đều trong cả hiệp.', 'minKneeDeg', 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
              (N'Push-up', 'PU-DEPTH', 1, N'Xuống chưa đủ sâu', 'minElbowDeg', N'°', NULL, 100, 2, N'Hạ ngực đến gần sàn, khuỷu tay gập khoảng 90 độ.', N'Độ sâu đạt ở mọi lần.', NULL, 1, 2, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận'),
              (N'Push-up', 'PU-SAG', 2, N'Hông võng xuống', 'sagLineDeg', N'°', 160, NULL, 2, N'Siết bụng và mông, giữ vai, hông, cổ chân trên một đường thẳng.', N'Thân người giữ thẳng, hông không võng.', NULL, 1, 2, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận'),
              (N'Push-up', 'PU-PIKE', 3, N'Mông đẩy cao', 'pikeLineDeg', N'°', 160, NULL, 2, N'Hạ hông xuống ngang vai, giữ thân thẳng như tấm ván.', N'Hông không đẩy cao.', NULL, 1, 2, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận'),
              (N'Push-up', 'PU-TEMPO', 4, N'Hạ người quá nhanh', 'descentSeconds', N' giây', 0.7, NULL, 1, N'Hạ người chậm hơn, kiểm soát nhịp khoảng 1 đến 2 giây.', N'Nhịp hạ người có kiểm soát.', NULL, 1, 2, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận'),
              (N'Push-up', 'PU-FATIGUE', 5, N'Độ sâu giảm dần', 'depthLossDeg', N'°', NULL, 12, 1, N'Nghỉ lâu hơn hoặc giảm số lần mỗi hiệp.', N'Độ sâu đều trong cả hiệp.', 'minElbowDeg', 2, 6, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận')
            ) v(Ten, Ma, TT, TenLoi, ChiSo, DonVi, Mn, Mx, MD, LK, CD, Goc, Gop, TT2, Nguon)
            JOIN BAI_TAP b ON b.TenBaiTap = v.Ten
            WHERE NOT EXISTS (SELECT 1 FROM DANH_MUC_LOI_AI d WHERE d.MaLoi = v.Ma);

            -- Corrective picks are a project convention among exercises already in BAI_TAP; the fault-to-muscle link follows the sources named.
            INSERT INTO BAI_SUA_LOI (MaLoi, MaBaiTapSua, ThuTu, SoHiep, SoLan, NguonThamKhao)
            SELECT v.Ma, b.MaBaiTap, v.TT, v.SH, v.SL, v.Nguon
            FROM (VALUES
              ('SQ-DEPTH', N'Leg Press', 1, 3, 12, N'NASM Overhead Squat Assessment; chọn bài: quy ước đồ án'),
              ('SQ-DEPTH', N'Lunge', 2, 2, 10, N'NASM Overhead Squat Assessment; chọn bài: quy ước đồ án'),
              ('SQ-TORSO', N'Romanian Deadlift', 1, 3, 10, N'NASM Overhead Squat Assessment (thân đổ trước: mông, cơ dựng sống, core); chọn bài: quy ước đồ án'),
              ('SQ-TORSO', N'Cable Crunch', 2, 3, 12, N'NASM Overhead Squat Assessment (thân đổ trước: mông, cơ dựng sống, core); chọn bài: quy ước đồ án'),
              ('SQ-HEEL', N'Standing Calf Raise', 1, 3, 15, N'NASM Overhead Squat Assessment (gót nhấc: bắp chân); chọn bài: quy ước đồ án'),
              ('PU-DEPTH', N'Incline Dumbbell Press', 1, 3, 10, N'ACE push-up progression; chọn bài: quy ước đồ án'),
              ('PU-DEPTH', N'Dumbbell Bench Press', 2, 3, 10, N'ACE push-up progression; chọn bài: quy ước đồ án'),
              ('PU-SAG', N'Cable Crunch', 1, 3, 12, N'ACE (giữ thân thẳng: core); chọn bài: quy ước đồ án'),
              ('PU-PIKE', N'Cable Crunch', 1, 3, 12, N'ACE (giữ thân thẳng: core); chọn bài: quy ước đồ án')
            ) v(Ma, Ten, TT, SH, SL, Nguon)
            JOIN BAI_TAP b ON b.TenBaiTap = v.Ten
            WHERE EXISTS (SELECT 1 FROM DANH_MUC_LOI_AI d WHERE d.MaLoi = v.Ma)
              AND NOT EXISTS (SELECT 1 FROM BAI_SUA_LOI s WHERE s.MaLoi = v.Ma AND s.MaBaiTapSua = b.MaBaiTap);
            """;

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_CHI_TIET_LOI_AI_DANH_MUC_LOI_AI_MaLoi",
                table: "CHI_TIET_LOI_AI");

            migrationBuilder.DropTable(
                name: "BAI_SUA_LOI");

            migrationBuilder.DropTable(
                name: "BAI_THEM_BUOI_TAP");

            migrationBuilder.DropTable(
                name: "CAU_HINH_AI_BAI_TAP");

            migrationBuilder.DropTable(
                name: "DANH_MUC_LOI_AI");

            migrationBuilder.DropIndex(
                name: "IX_CHI_TIET_LOI_AI_MaLoi",
                table: "CHI_TIET_LOI_AI");
        }
    }
}
