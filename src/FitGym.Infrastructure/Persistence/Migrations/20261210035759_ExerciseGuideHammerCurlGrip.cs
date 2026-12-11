using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <summary>
    /// Hammer Curl gets its own figure motion (palms facing each other) instead of the biceps
    /// curl's; matches docs/exercise-guides/guides.json.
    /// </summary>
    public partial class ExerciseGuideHammerCurlGrip : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                UPDATE BAI_TAP SET HuongDan = REPLACE(HuongDan, N'"motion":"bicepsCurl"', N'"motion":"hammerCurl"')
                WHERE TenBaiTap = N'Hammer Curl';
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                UPDATE BAI_TAP SET HuongDan = REPLACE(HuongDan, N'"motion":"hammerCurl"', N'"motion":"bicepsCurl"')
                WHERE TenBaiTap = N'Hammer Curl';
                """);
        }
    }
}
