using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AiRepDetailsAndGoalDeadline : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "NoiDau",
                table: "KET_QUA_PHAN_TICH_AI",
                type: "nvarchar(30)",
                maxLength: 30,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "NoiMoi",
                table: "KET_QUA_PHAN_TICH_AI",
                type: "nvarchar(30)",
                maxLength: 30,
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "HanMucTieu",
                table: "HO_SO_TAP_LUYEN",
                type: "date",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "CHI_TIET_LAN_TAP_AI",
                columns: table => new
                {
                    MaPhanTich = table.Column<int>(type: "int", nullable: false),
                    LanThu = table.Column<int>(type: "int", nullable: false),
                    GocGoi = table.Column<decimal>(type: "decimal(4,1)", nullable: false),
                    GocThan = table.Column<decimal>(type: "decimal(4,1)", nullable: true),
                    TiLeNhacGot = table.Column<decimal>(type: "decimal(5,4)", nullable: true),
                    GiayXuong = table.Column<decimal>(type: "decimal(5,2)", nullable: false),
                    Dat = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CHI_TIET_LAN_TAP_AI", x => new { x.MaPhanTich, x.LanThu });
                    table.CheckConstraint("CK_LAN_TAP_AI_GiayXuong", "[GiayXuong] >= 0");
                    table.CheckConstraint("CK_LAN_TAP_AI_GocGoi", "[GocGoi] BETWEEN 0 AND 180");
                    table.CheckConstraint("CK_LAN_TAP_AI_GocThan", "[GocThan] IS NULL OR [GocThan] BETWEEN 0 AND 180");
                    table.CheckConstraint("CK_LAN_TAP_AI_LanThu", "[LanThu] BETWEEN 1 AND 500");
                    table.CheckConstraint("CK_LAN_TAP_AI_TiLeNhacGot", "[TiLeNhacGot] IS NULL OR [TiLeNhacGot] >= 0");
                    table.ForeignKey(
                        name: "FK_CHI_TIET_LAN_TAP_AI_KET_QUA_PHAN_TICH_AI_MaPhanTich",
                        column: x => x.MaPhanTich,
                        principalTable: "KET_QUA_PHAN_TICH_AI",
                        principalColumn: "MaPhanTich",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.AddCheckConstraint(
                name: "CK_AI_NoiDau",
                table: "KET_QUA_PHAN_TICH_AI",
                sql: "[NoiDau] IS NULL OR [NoiDau] IN (N'Không đau', N'Đầu gối', N'Lưng dưới', N'Hông', N'Cổ chân', N'Nơi khác')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_AI_NoiMoi",
                table: "KET_QUA_PHAN_TICH_AI",
                sql: "[NoiMoi] IS NULL OR [NoiMoi] IN (N'Đùi trước', N'Mông', N'Lưng dưới', N'Chưa thấy mỏi')");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CHI_TIET_LAN_TAP_AI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_AI_NoiDau",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_AI_NoiMoi",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropColumn(
                name: "NoiDau",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropColumn(
                name: "NoiMoi",
                table: "KET_QUA_PHAN_TICH_AI");

            migrationBuilder.DropColumn(
                name: "HanMucTieu",
                table: "HO_SO_TAP_LUYEN");
        }
    }
}
