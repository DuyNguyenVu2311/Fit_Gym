using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class SquatRulesV14 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // luat-1.4: a rep counts from 140°; depth has two marks (fault past 120°, hint past 105°, both with the 5° margin);
            // the heel is a fault only when the shin also leans past 35°; knee forward is the shin angle; knee, pace, stance,
            // valgus and "deeper" are hints, which never fail a rep. Saved results keep their own version and are not touched.
            migrationBuilder.Sql("""
                UPDATE c SET PhienBanLuat = N'luat-1.4', GocXuong = 140
                FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
                WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.3';

                UPDATE l SET NguongMax = 115
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE l.MaLoi = 'SQ-DEPTH' AND c.PhienBanLuat = N'luat-1.4';

                UPDATE l SET NguongMax = 0.1200, MaLoiKem = 'SQ-KNEE-FORWARD', CauDat = N'Không thấy gót chân nhấc rõ.'
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE l.MaLoi = 'SQ-HEEL' AND c.PhienBanLuat = N'luat-1.4';

                UPDATE l SET TenLoi = N'Đầu gối đẩy tới trước nhiều', ChiSo = 'shinLeanDeg', DonVi = N'°', NguongMax = 30,
                    CauDat = N'Đầu gối không đẩy tới trước quá nhiều.',
                    NguonThamKhao = N'Góc ngả ống chân; ngưỡng chọn từ clip thử 12/2026, chưa được huấn luyện viên xác nhận'
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE l.MaLoi = 'SQ-KNEE-FORWARD' AND c.PhienBanLuat = N'luat-1.4';

                UPDATE l SET LaGoiY = 1
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE l.MaLoi IN ('SQ-TEMPO', 'SQ-KNEE-FORWARD', 'SQ-STANCE', 'SQ-VALGUS') AND c.PhienBanLuat = N'luat-1.4';

                INSERT INTO DANH_MUC_LOI_AI (MaLoi, MaBaiTap, ThuTu, TenLoi, ChiSo, DonVi, NguongMin, NguongMax, MucDo, LaGoiY, LoiKhuyen, CauDat, SoRepGop, SoRepToiThieu, NguonThamKhao)
                SELECT 'SQ-DEPTH-MORE', c.MaBaiTap, 9, N'Có thể xuống sâu hơn', 'minKneeDeg', N'°', NULL, 100, 1, 1,
                       N'Nếu gót vẫn chạm sàn và không đau, xuống thêm đến khi đùi gần song song với sàn.', N'Độ sâu đạt ở mọi lần.', 1, 2,
                       N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'
                FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
                WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.4'
                  AND NOT EXISTS (SELECT 1 FROM DANH_MUC_LOI_AI WHERE MaLoi = 'SQ-DEPTH-MORE');
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // SQ-DEPTH-MORE did not exist before, so what was saved under it goes with it.
            migrationBuilder.Sql("""
                DELETE FROM LOI_TUNG_LAN_AI WHERE MaLoi = 'SQ-DEPTH-MORE';
                DELETE FROM CHI_TIET_LOI_AI WHERE MaLoi = 'SQ-DEPTH-MORE';
                DELETE FROM DANH_MUC_LOI_AI WHERE MaLoi = 'SQ-DEPTH-MORE';

                UPDATE c SET PhienBanLuat = N'luat-1.3', GocXuong = 130
                FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
                WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.4';

                UPDATE l SET NguongMax = 100
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE l.MaLoi = 'SQ-DEPTH' AND c.PhienBanLuat = N'luat-1.3';

                UPDATE l SET NguongMax = 0.1500, MaLoiKem = NULL, CauDat = N'Gót chân giữ chạm sàn.'
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE l.MaLoi = 'SQ-HEEL' AND c.PhienBanLuat = N'luat-1.3';

                UPDATE l SET TenLoi = N'Đầu gối đẩy quá mũi chân', ChiSo = 'kneeOverToeRatio', DonVi = N'', NguongMax = 0.1200,
                    CauDat = N'Đầu gối giữ ổn định theo trục bàn chân.',
                    NguonThamKhao = N'NSCA Essentials of Strength Training and Conditioning; quy ước đồ án'
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE l.MaLoi = 'SQ-KNEE-FORWARD' AND c.PhienBanLuat = N'luat-1.3';

                UPDATE l SET LaGoiY = 0
                FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
                WHERE c.PhienBanLuat = N'luat-1.3';
                """);
        }
    }
}
