using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FitGym.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class MealPortion : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<decimal>(
                name: "SoPhan",
                table: "BUA_AN_GOI_Y",
                type: "decimal(3,1)",
                precision: 3,
                scale: 1,
                nullable: false,
                defaultValue: 1m);

            migrationBuilder.AddCheckConstraint(
                name: "CK_BUA_AN_GOI_Y_SoPhan",
                table: "BUA_AN_GOI_Y",
                sql: "[SoPhan] BETWEEN 0.5 AND 3");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_BUA_AN_GOI_Y_SoPhan",
                table: "BUA_AN_GOI_Y");

            migrationBuilder.DropColumn(
                name: "SoPhan",
                table: "BUA_AN_GOI_Y");
        }
    }
}
