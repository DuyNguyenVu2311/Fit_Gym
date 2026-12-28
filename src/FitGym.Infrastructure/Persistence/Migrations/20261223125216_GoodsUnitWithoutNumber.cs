using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class GoodsUnitWithoutNumber : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // "1 chai" -> "chai"; phiếu và biên lai đã ghép số lượng vào trước đơn vị.
            migrationBuilder.Sql("UPDATE [HANG_HOA] SET [DonViTinh] = LTRIM(STUFF([DonViTinh], 1, 2, N'')) WHERE [DonViTinh] LIKE N'1 _%';");

            migrationBuilder.AddCheckConstraint(
                name: "CK_HANG_HOA_DonViTinh",
                table: "HANG_HOA",
                sql: "[DonViTinh] NOT LIKE N'[0-9]%'");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_HANG_HOA_DonViTinh",
                table: "HANG_HOA");
        }
    }
}
