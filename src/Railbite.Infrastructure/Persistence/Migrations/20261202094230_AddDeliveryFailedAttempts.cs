using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Railbite.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddDeliveryFailedAttempts : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "FailedAttempts",
                table: "Deliveries",
                type: "int",
                nullable: false,
                defaultValue: 0);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "FailedAttempts",
                table: "Deliveries");
        }
    }
}
