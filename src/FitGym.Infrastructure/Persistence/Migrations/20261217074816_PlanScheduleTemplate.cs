using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// Links a plan to the schedule template it was built from, so each day shows its session name
    /// (Push, Upper A...) from MAU_BUOI_TAP. Plans from before templates keep MaMau NULL.
    public partial class PlanScheduleTemplate : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "MaMau",
                table: "KE_HOACH_TAP_LUYEN",
                type: "int",
                nullable: true);

            // Plans suggested from templates are named "Kế hoạch {goal} · {TenLich}".
            migrationBuilder.Sql(@"UPDATE p SET MaMau = l.MaMau FROM KE_HOACH_TAP_LUYEN p JOIN MAU_LICH_TAP l ON p.TenKeHoach LIKE N'% · ' + l.TenLich;");

            migrationBuilder.CreateIndex(
                name: "IX_KE_HOACH_TAP_LUYEN_MaMau",
                table: "KE_HOACH_TAP_LUYEN",
                column: "MaMau");

            migrationBuilder.AddForeignKey(
                name: "FK_KE_HOACH_TAP_LUYEN_MAU_LICH_TAP_MaMau",
                table: "KE_HOACH_TAP_LUYEN",
                column: "MaMau",
                principalTable: "MAU_LICH_TAP",
                principalColumn: "MaMau",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_KE_HOACH_TAP_LUYEN_MAU_LICH_TAP_MaMau",
                table: "KE_HOACH_TAP_LUYEN");

            migrationBuilder.DropIndex(
                name: "IX_KE_HOACH_TAP_LUYEN_MaMau",
                table: "KE_HOACH_TAP_LUYEN");

            migrationBuilder.DropColumn(
                name: "MaMau",
                table: "KE_HOACH_TAP_LUYEN");
        }
    }
}
