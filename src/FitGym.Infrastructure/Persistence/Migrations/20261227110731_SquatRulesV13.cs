using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class SquatRulesV13 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // luat-1.3: people who never lock their knees are counted; the heel is measured against the toes,
            // in leg lengths (0.15), so a moving camera is not a lifted heel; only a side view is asked for.
            migrationBuilder.Sql("""
                UPDATE c
                SET PhienBanLuat = N'luat-1.3', GocDung = 150,
                    HuongDanDatMay = N'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng so với camera, thấy cả người từ đầu đến bàn chân, đủ sáng.',
                    NhacThuLai = N'Chưa đếm được lần nào. Đứng nghiêng, thấy toàn thân từ đầu đến bàn chân rồi thử lại.'
                FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
                WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.2';
                UPDATE l SET NguongMax = 0.1500
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE l.MaLoi = 'SQ-HEEL' AND c.PhienBanLuat = N'luat-1.3';
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                UPDATE c
                SET PhienBanLuat = N'luat-1.2', GocDung = 160,
                    HuongDanDatMay = N'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng hoặc chéo 45° so với camera, thấy cả người từ đầu đến bàn chân, đủ sáng.',
                    NhacThuLai = N'Chưa đếm được lần nào. Đứng nghiêng hoặc chéo 45°, thấy toàn thân từ đầu đến bàn chân rồi thử lại.'
                FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
                WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.3';
                UPDATE l SET NguongMax = 0.0450
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE l.MaLoi = 'SQ-HEEL' AND c.PhienBanLuat = N'luat-1.2';
                """);
        }
    }
}
