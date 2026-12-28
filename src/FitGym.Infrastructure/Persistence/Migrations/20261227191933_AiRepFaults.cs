using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AiRepFaults : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "LaGoiY",
                table: "DANH_MUC_LOI_AI",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<string>(
                name: "MaLoiKem",
                table: "DANH_MUC_LOI_AI",
                type: "varchar(50)",
                unicode: false,
                maxLength: 50,
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "GocOngChan",
                table: "CHI_TIET_LAN_TAP_AI",
                type: "decimal(4,1)",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "LOI_TUNG_LAN_AI",
                columns: table => new
                {
                    MaPhanTich = table.Column<int>(type: "int", nullable: false),
                    LanThu = table.Column<int>(type: "int", nullable: false),
                    MaLoi = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_LOI_TUNG_LAN_AI", x => new { x.MaPhanTich, x.LanThu, x.MaLoi });
                    table.ForeignKey(
                        name: "FK_LOI_TUNG_LAN_AI_CHI_TIET_LAN_TAP_AI_MaPhanTich_LanThu",
                        columns: x => new { x.MaPhanTich, x.LanThu },
                        principalTable: "CHI_TIET_LAN_TAP_AI",
                        principalColumns: new[] { "MaPhanTich", "LanThu" },
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_LOI_TUNG_LAN_AI_DANH_MUC_LOI_AI_MaLoi",
                        column: x => x.MaLoi,
                        principalTable: "DANH_MUC_LOI_AI",
                        principalColumn: "MaLoi",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_DANH_MUC_LOI_AI_MaLoiKem",
                table: "DANH_MUC_LOI_AI",
                column: "MaLoiKem");

            migrationBuilder.AddCheckConstraint(
                name: "CK_DANH_MUC_LOI_AI_MaLoiKem",
                table: "DANH_MUC_LOI_AI",
                sql: "[MaLoiKem] IS NULL OR [MaLoiKem] <> [MaLoi]");

            migrationBuilder.AddCheckConstraint(
                name: "CK_LAN_TAP_AI_GocOngChan",
                table: "CHI_TIET_LAN_TAP_AI",
                sql: "[GocOngChan] IS NULL OR [GocOngChan] BETWEEN 0 AND 90");

            migrationBuilder.CreateIndex(
                name: "IX_LOI_TUNG_LAN_AI_MaLoi",
                table: "LOI_TUNG_LAN_AI",
                column: "MaLoi");

            migrationBuilder.AddForeignKey(
                name: "FK_DANH_MUC_LOI_AI_DANH_MUC_LOI_AI_MaLoiKem",
                table: "DANH_MUC_LOI_AI",
                column: "MaLoiKem",
                principalTable: "DANH_MUC_LOI_AI",
                principalColumn: "MaLoi",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_DANH_MUC_LOI_AI_DANH_MUC_LOI_AI_MaLoiKem",
                table: "DANH_MUC_LOI_AI");

            migrationBuilder.DropTable(
                name: "LOI_TUNG_LAN_AI");

            migrationBuilder.DropIndex(
                name: "IX_DANH_MUC_LOI_AI_MaLoiKem",
                table: "DANH_MUC_LOI_AI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_DANH_MUC_LOI_AI_MaLoiKem",
                table: "DANH_MUC_LOI_AI");

            migrationBuilder.DropCheckConstraint(
                name: "CK_LAN_TAP_AI_GocOngChan",
                table: "CHI_TIET_LAN_TAP_AI");

            migrationBuilder.DropColumn(
                name: "LaGoiY",
                table: "DANH_MUC_LOI_AI");

            migrationBuilder.DropColumn(
                name: "MaLoiKem",
                table: "DANH_MUC_LOI_AI");

            migrationBuilder.DropColumn(
                name: "GocOngChan",
                table: "CHI_TIET_LAN_TAP_AI");
        }
    }
}
