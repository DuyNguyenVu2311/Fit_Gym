using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <summary>
    /// Push-up gets the on-device form check (assets/ai/pushup_rules.json in the member app).
    /// </summary>
    public partial class ExercisePushupAi : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("UPDATE BAI_TAP SET HoTroAI = 1 WHERE TenBaiTap = N'Push-up';");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("UPDATE BAI_TAP SET HoTroAI = 0 WHERE TenBaiTap = N'Push-up';");
        }
    }
}
