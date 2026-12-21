using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class NutritionFoodCategory : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "NhomThucPham",
                table: "THUC_PHAM",
                type: "varchar(30)",
                unicode: false,
                maxLength: 30,
                nullable: false,
                defaultValue: "ThitCa");

            migrationBuilder.AddCheckConstraint(
                name: "CK_THUC_PHAM_Nhom",
                table: "THUC_PHAM",
                sql: "[NhomThucPham] IN ('ThitCa','TrungSuaDau','TinhBot','RauCu','TraiCay','ChatBeoHat')");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_THUC_PHAM_Nhom",
                table: "THUC_PHAM");

            migrationBuilder.DropColumn(
                name: "NhomThucPham",
                table: "THUC_PHAM");
        }
    }
}
