using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <summary>
    /// Squat is a barbell lift in the catalog (DungCu = Barbell), the biomechanics table and the muscle renders,
    /// but its guide still read "Không cần dụng cụ" with hands at the sides. Sets the barbell equipment and set-up step
    /// and cites ref 61 (NSCA, Back Squat); matches docs/exercise-guides/guides.json.
    /// </summary>
    public partial class ExerciseGuideSquatBarbell : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                UPDATE BAI_TAP SET HuongDan = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(HuongDan,
                    '$.equipment', N'Thanh đòn, giá đỡ'),
                    '$.setup[0].text', N'Đặt thanh đòn lên phần cơ thang phía trên lưng, hai tay nắm thanh rộng hơn vai; đứng hai chân rộng hơn hông một chút, mũi chân hơi xoay ra ngoài.'),
                    '$.setup[0].src', JSON_QUERY(N'[2,61]')),
                    'append $.refs', JSON_QUERY(N'{"n":61,"text":"G. G. Haff and N. T. Triplett, Eds., Essentials of Strength Training and Conditioning (Back Squat), 4th ed. Human Kinetics / NSCA, 2016."}'))
                WHERE TenBaiTap = N'Squat' AND JSON_VALUE(HuongDan, '$.equipment') = N'Không cần dụng cụ';
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                UPDATE BAI_TAP SET HuongDan = REPLACE(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(HuongDan,
                    '$.equipment', N'Không cần dụng cụ'),
                    '$.setup[0].text', N'Đứng hai chân rộng hơn hông một chút, mũi chân hơi xoay ra ngoài, tay để hai bên.'),
                    '$.setup[0].src', JSON_QUERY(N'[2]')),
                    N',{"n":61,"text":"G. G. Haff and N. T. Triplett, Eds., Essentials of Strength Training and Conditioning (Back Squat), 4th ed. Human Kinetics / NSCA, 2016."}', N'')
                WHERE TenBaiTap = N'Squat' AND JSON_VALUE(HuongDan, '$.equipment') = N'Thanh đòn, giá đỡ';
                """);
        }
    }
}
