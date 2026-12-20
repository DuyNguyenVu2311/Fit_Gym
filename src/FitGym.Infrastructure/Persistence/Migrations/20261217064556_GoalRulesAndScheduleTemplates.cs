using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    /// <summary>
    /// Goal rules (MUC_TIEU_TAP, FK from HO_SO_TAP_LUYEN.MucTieu), weekly schedules (MAU_LICH_TAP, MAU_BUOI_TAP, MAU_BAI_TAP),
    /// rep range (CHI_TIET_KE_HOACH.SoLanToiDa) and cardio minutes per session (KE_HOACH_TAP_LUYEN.PhutCardioMoiBuoi).
    /// </summary>
    public partial class GoalRulesAndScheduleTemplates : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "PhutCardioMoiBuoi",
                table: "KE_HOACH_TAP_LUYEN",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AlterColumn<string>(
                name: "MucTieu",
                table: "HO_SO_TAP_LUYEN",
                type: "nvarchar(50)",
                maxLength: 50,
                nullable: false,
                oldClrType: typeof(string),
                oldType: "nvarchar(256)",
                oldMaxLength: 256);

            migrationBuilder.AddColumn<int>(
                name: "SoLanToiDa",
                table: "CHI_TIET_KE_HOACH",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.CreateTable(
                name: "MAU_LICH_TAP",
                columns: table => new
                {
                    MaMau = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    SoBuoiTuan = table.Column<int>(type: "int", nullable: false),
                    TenLich = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_MAU_LICH_TAP", x => x.MaMau);
                    table.CheckConstraint("CK_MAU_LICH_TAP_SoBuoi", "[SoBuoiTuan] BETWEEN 1 AND 6");
                });

            migrationBuilder.CreateTable(
                name: "MUC_TIEU_TAP",
                columns: table => new
                {
                    TenMucTieu = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    SoLanChinhToiThieu = table.Column<int>(type: "int", nullable: false),
                    SoLanChinhToiDa = table.Column<int>(type: "int", nullable: false),
                    SoLanPhuToiThieu = table.Column<int>(type: "int", nullable: false),
                    SoLanPhuToiDa = table.Column<int>(type: "int", nullable: false),
                    SoHiepToiDa = table.Column<int>(type: "int", nullable: false),
                    SoBaiToiDa = table.Column<int>(type: "int", nullable: false),
                    NghiChinhGiay = table.Column<int>(type: "int", nullable: false),
                    NghiPhuGiay = table.Column<int>(type: "int", nullable: false),
                    TyLeCardio = table.Column<int>(type: "int", nullable: false),
                    PhutCardioToiThieu = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_MUC_TIEU_TAP", x => x.TenMucTieu);
                    table.CheckConstraint("CK_MUC_TIEU_TAP_Cardio", "[TyLeCardio] BETWEEN 0 AND 60 AND [PhutCardioToiThieu] BETWEEN 0 AND 60");
                    table.CheckConstraint("CK_MUC_TIEU_TAP_Nghi", "[NghiChinhGiay] BETWEEN 0 AND 600 AND [NghiPhuGiay] BETWEEN 0 AND 600");
                    table.CheckConstraint("CK_MUC_TIEU_TAP_SoBai", "[SoBaiToiDa] BETWEEN 1 AND 12");
                    table.CheckConstraint("CK_MUC_TIEU_TAP_SoHiep", "[SoHiepToiDa] BETWEEN 1 AND 6");
                    table.CheckConstraint("CK_MUC_TIEU_TAP_SoLanChinh", "[SoLanChinhToiThieu] >= 1 AND [SoLanChinhToiThieu] <= [SoLanChinhToiDa] AND [SoLanChinhToiDa] <= 50");
                    table.CheckConstraint("CK_MUC_TIEU_TAP_SoLanPhu", "[SoLanPhuToiThieu] >= 1 AND [SoLanPhuToiThieu] <= [SoLanPhuToiDa] AND [SoLanPhuToiDa] <= 50");
                });

            migrationBuilder.CreateTable(
                name: "MAU_BUOI_TAP",
                columns: table => new
                {
                    MaMau = table.Column<int>(type: "int", nullable: false),
                    ThuTrongTuan = table.Column<int>(type: "int", nullable: false),
                    TenBuoi = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_MAU_BUOI_TAP", x => new { x.MaMau, x.ThuTrongTuan });
                    table.CheckConstraint("CK_MAU_BUOI_TAP_Thu", "[ThuTrongTuan] BETWEEN 1 AND 7");
                    table.ForeignKey(
                        name: "FK_MAU_BUOI_TAP_MAU_LICH_TAP_MaMau",
                        column: x => x.MaMau,
                        principalTable: "MAU_LICH_TAP",
                        principalColumn: "MaMau",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "MAU_BAI_TAP",
                columns: table => new
                {
                    MaMau = table.Column<int>(type: "int", nullable: false),
                    ThuTrongTuan = table.Column<int>(type: "int", nullable: false),
                    ThuTu = table.Column<int>(type: "int", nullable: false),
                    MaBaiTap = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_MAU_BAI_TAP", x => new { x.MaMau, x.ThuTrongTuan, x.ThuTu });
                    table.CheckConstraint("CK_MAU_BAI_TAP_ThuTu", "[ThuTu] >= 1");
                    table.ForeignKey(
                        name: "FK_MAU_BAI_TAP_BAI_TAP_MaBaiTap",
                        column: x => x.MaBaiTap,
                        principalTable: "BAI_TAP",
                        principalColumn: "MaBaiTap",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_MAU_BAI_TAP_MAU_BUOI_TAP_MaMau_ThuTrongTuan",
                        columns: x => new { x.MaMau, x.ThuTrongTuan },
                        principalTable: "MAU_BUOI_TAP",
                        principalColumns: new[] { "MaMau", "ThuTrongTuan" },
                        onDelete: ReferentialAction.Cascade);
                });

            // Old plan rows keep their single rep target as the range (SoLanToiDa = SoLan) before the CHECK is added.
            migrationBuilder.Sql("UPDATE CHI_TIET_KE_HOACH SET SoLanToiDa = SoLan;");
            // Goal rules: WHO 2020, ACSM 2009 (weight loss), ACSM 2026 (resistance training), user decisions 17/12/2026.
            migrationBuilder.Sql("""
                INSERT INTO MUC_TIEU_TAP (TenMucTieu, SoLanChinhToiThieu, SoLanChinhToiDa, SoLanPhuToiThieu, SoLanPhuToiDa, SoHiepToiDa, SoBaiToiDa, NghiChinhGiay, NghiPhuGiay, TyLeCardio, PhutCardioToiThieu) VALUES
                (N'Tăng cơ', 6, 8, 10, 12, 3, 8, 120, 60, 0, 0),
                (N'Giảm mỡ', 12, 15, 12, 15, 3, 4, 45, 45, 40, 20),
                (N'Duy trì sức khỏe', 8, 12, 8, 12, 2, 5, 90, 60, 30, 15);
                """);
            // "Tăng sức bền" and "Duy trì thể lực" merge into "Duy trì sức khỏe" (user decision 17/12/2026); not undone by Down.
            migrationBuilder.Sql("UPDATE HO_SO_TAP_LUYEN SET MucTieu = N'Duy trì sức khỏe' WHERE MucTieu NOT IN (N'Tăng cơ', N'Giảm mỡ');");
            // Weekly schedules are seeded by database/FitGym_danh_muc.sql: 9 of their lifts exist only there, not in migrations.

            migrationBuilder.AddCheckConstraint(
                name: "CK_KE_HOACH_PhutCardio",
                table: "KE_HOACH_TAP_LUYEN",
                sql: "[PhutCardioMoiBuoi] BETWEEN 0 AND 120");

            migrationBuilder.CreateIndex(
                name: "IX_HO_SO_TAP_LUYEN_MucTieu",
                table: "HO_SO_TAP_LUYEN",
                column: "MucTieu");

            migrationBuilder.AddCheckConstraint(
                name: "CK_CHI_TIET_KE_HOACH_SoLanToiDa",
                table: "CHI_TIET_KE_HOACH",
                sql: "[SoLanToiDa] >= [SoLan] AND [SoLanToiDa] <= 100");

            migrationBuilder.CreateIndex(
                name: "IX_MAU_BAI_TAP_MaBaiTap",
                table: "MAU_BAI_TAP",
                column: "MaBaiTap");

            migrationBuilder.CreateIndex(
                name: "IX_MAU_LICH_TAP_SoBuoiTuan",
                table: "MAU_LICH_TAP",
                column: "SoBuoiTuan",
                unique: true);

            migrationBuilder.AddForeignKey(
                name: "FK_HO_SO_TAP_LUYEN_MUC_TIEU_TAP_MucTieu",
                table: "HO_SO_TAP_LUYEN",
                column: "MucTieu",
                principalTable: "MUC_TIEU_TAP",
                principalColumn: "TenMucTieu",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_HO_SO_TAP_LUYEN_MUC_TIEU_TAP_MucTieu",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.DropTable(
                name: "MAU_BAI_TAP");

            migrationBuilder.DropTable(
                name: "MUC_TIEU_TAP");

            migrationBuilder.DropTable(
                name: "MAU_BUOI_TAP");

            migrationBuilder.DropTable(
                name: "MAU_LICH_TAP");

            migrationBuilder.DropCheckConstraint(
                name: "CK_KE_HOACH_PhutCardio",
                table: "KE_HOACH_TAP_LUYEN");

            migrationBuilder.DropIndex(
                name: "IX_HO_SO_TAP_LUYEN_MucTieu",
                table: "HO_SO_TAP_LUYEN");

            migrationBuilder.DropCheckConstraint(
                name: "CK_CHI_TIET_KE_HOACH_SoLanToiDa",
                table: "CHI_TIET_KE_HOACH");

            migrationBuilder.DropColumn(
                name: "PhutCardioMoiBuoi",
                table: "KE_HOACH_TAP_LUYEN");

            migrationBuilder.DropColumn(
                name: "SoLanToiDa",
                table: "CHI_TIET_KE_HOACH");

            migrationBuilder.AlterColumn<string>(
                name: "MucTieu",
                table: "HO_SO_TAP_LUYEN",
                type: "nvarchar(256)",
                maxLength: 256,
                nullable: false,
                oldClrType: typeof(string),
                oldType: "nvarchar(50)",
                oldMaxLength: 50);
        }
    }
}
