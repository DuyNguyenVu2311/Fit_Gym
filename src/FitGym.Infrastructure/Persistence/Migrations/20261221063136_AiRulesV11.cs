using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AiRulesV11 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                DECLARE @SquatId int = (SELECT TOP 1 MaBaiTap FROM BAI_TAP WHERE TenBaiTap = N'Squat');
                IF @SquatId IS NOT NULL
                BEGIN
                    UPDATE CAU_HINH_AI_BAI_TAP
                    SET PhienBanLuat = N'luat-1.1',
                        HuongDanDatMay = N'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng hoặc chéo 45° so với camera, thấy cả người từ đầu đến bàn chân, đủ sáng.',
                        NhacThuLai = N'Chưa đếm được lần nào. Đứng nghiêng hoặc chéo 45°, thấy toàn thân từ đầu đến bàn chân rồi thử lại.'
                    WHERE MaBaiTap = @SquatId;

                    UPDATE DANH_MUC_LOI_AI
                    SET NguongMax = 0.0450
                    WHERE MaLoi = 'SQ-HEEL';

                    INSERT INTO DANH_MUC_LOI_AI
                        (MaLoi, MaBaiTap, ThuTu, TenLoi, ChiSo, DonVi, NguongMin, NguongMax, MucDo, LoiKhuyen, CauDat, ChiSoGoc, SoRepGop, SoRepToiThieu, NguonThamKhao)
                    SELECT v.MaLoi, @SquatId, v.ThuTu, v.TenLoi, v.ChiSo, v.DonVi, v.NguongMin, v.NguongMax, v.MucDo, v.LoiKhuyen, v.CauDat, NULL, 1, 2, v.NguonThamKhao
                    FROM (VALUES
                        ('SQ-KNEE-FORWARD', 6, N'Đầu gối đẩy quá mũi chân', 'kneeOverToeRatio', N'', CAST(NULL AS decimal(9,4)), CAST(0.1200 AS decimal(9,4)), 1,
                         N'Đẩy hông ra sau trước khi gập gối, giữ trọng tâm ở giữa bàn chân.',
                         N'Đầu gối giữ ổn định theo trục bàn chân.',
                         N'NSCA Essentials of Strength Training and Conditioning; quy ước đồ án'),
                        ('SQ-STANCE', 7, N'Chân chưa rộng bằng vai', 'stanceWidthRatio', N'', CAST(0.8500 AS decimal(9,4)), CAST(NULL AS decimal(9,4)), 1,
                         N'Mở hai bàn chân rộng bằng hoặc nhỉnh hơn vai một chút, mũi chân hơi chếch ra ngoài.',
                         N'Khoảng cách hai bàn chân ổn định.',
                         N'NSCA Squat technique guidelines; quy ước đồ án'),
                        ('SQ-VALGUS', 8, N'Đầu gối chụm vào trong', 'kneeValgusRatio', N'', CAST(0.8200 AS decimal(9,4)), CAST(NULL AS decimal(9,4)), 2,
                         N'Chủ động mở gối theo hướng mũi chân khi xuống và đẩy lên.',
                         N'Đầu gối giữ thẳng trục, không chụm vào trong.',
                         N'NASM Overhead Squat Assessment (knee valgus); quy ước đồ án')
                    ) v(MaLoi, ThuTu, TenLoi, ChiSo, DonVi, NguongMin, NguongMax, MucDo, LoiKhuyen, CauDat, NguonThamKhao)
                    WHERE NOT EXISTS (SELECT 1 FROM DANH_MUC_LOI_AI d WHERE d.MaLoi = v.MaLoi);
                END
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                DECLARE @SquatId int = (SELECT TOP 1 MaBaiTap FROM BAI_TAP WHERE TenBaiTap = N'Squat');
                IF @SquatId IS NOT NULL
                BEGIN
                    UPDATE CAU_HINH_AI_BAI_TAP
                    SET PhienBanLuat = N'luat-1.0',
                        HuongDanDatMay = N'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng so với camera, thấy cả người từ đầu đến bàn chân, đủ sáng.',
                        NhacThuLai = N'Chưa đếm được lần nào. Đứng nghiêng, thấy toàn thân từ đầu đến bàn chân rồi thử lại.'
                    WHERE MaBaiTap = @SquatId;

                    UPDATE DANH_MUC_LOI_AI
                    SET NguongMax = 0.0150
                    WHERE MaLoi = 'SQ-HEEL';
                END
                """);
        }
    }
}
