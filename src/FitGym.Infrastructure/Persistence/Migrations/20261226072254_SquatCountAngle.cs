using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class SquatCountAngle : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // luat-1.2: a rep counts from 130° so a half squat gets SQ-DEPTH instead of not being counted.
            migrationBuilder.Sql("""
                UPDATE c SET PhienBanLuat = N'luat-1.2', GocXuong = 130
                FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
                WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.1';
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                UPDATE c SET PhienBanLuat = N'luat-1.1', GocXuong = 110
                FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
                WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.2';
                """);
        }
    }
}
