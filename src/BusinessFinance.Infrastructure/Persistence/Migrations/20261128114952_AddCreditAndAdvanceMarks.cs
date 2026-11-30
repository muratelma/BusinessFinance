using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace BusinessFinance.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddCreditAndAdvanceMarks : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "IsCredit",
                table: "Debts",
                type: "bit",
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "OpeningFee",
                table: "Debts",
                type: "decimal(19,4)",
                precision: 19,
                scale: 4,
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "OpeningFeeCategoryId",
                table: "Debts",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "IsAdvance",
                table: "CounterpartyPayments",
                type: "bit",
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_Debts_UserId_OpeningFeeCategoryId",
                table: "Debts",
                columns: new[] { "UserId", "OpeningFeeCategoryId" });

            migrationBuilder.AddCheckConstraint(
                name: "CK_Debts_Credit",
                table: "Debts",
                sql: "[IsCredit] IS NULL OR ([IsCredit] = 1 AND [Direction] = 1 AND [SourceType] = 1)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Debts_OpeningFee",
                table: "Debts",
                sql: "([OpeningFee] IS NULL AND [OpeningFeeCategoryId] IS NULL) OR ([OpeningFee] > 0 AND [OpeningFee] < [Principal] AND [OpeningFeeCategoryId] IS NOT NULL AND [IsCredit] = 1 AND [IsCarriedOver] = 0)");

            migrationBuilder.AddForeignKey(
                name: "FK_Debts_Categories_UserId_OpeningFeeCategoryId",
                table: "Debts",
                columns: new[] { "UserId", "OpeningFeeCategoryId" },
                principalTable: "Categories",
                principalColumns: new[] { "UserId", "Id" },
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // Kredi işareti, açılış masrafı ya da avans işareti varsa geri dönüş
            // onları siler (masraf hesabın bakiyesini ve gideri değiştirir);
            // veri kaybettirmek yerine durur.
            migrationBuilder.Sql(
                """
                IF EXISTS (SELECT 1 FROM [Debts] WHERE [IsCredit] IS NOT NULL OR [OpeningFee] IS NOT NULL)
                    OR EXISTS (SELECT 1 FROM [CounterpartyPayments] WHERE [IsAdvance] IS NOT NULL)
                    THROW 50028, 'Debts are marked as credits or payments as advances; the downgrade would lose them.', 1;
                """);

            migrationBuilder.DropForeignKey(
                name: "FK_Debts_Categories_UserId_OpeningFeeCategoryId",
                table: "Debts");

            migrationBuilder.DropIndex(
                name: "IX_Debts_UserId_OpeningFeeCategoryId",
                table: "Debts");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Debts_Credit",
                table: "Debts");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Debts_OpeningFee",
                table: "Debts");

            migrationBuilder.DropColumn(
                name: "IsCredit",
                table: "Debts");

            migrationBuilder.DropColumn(
                name: "OpeningFee",
                table: "Debts");

            migrationBuilder.DropColumn(
                name: "OpeningFeeCategoryId",
                table: "Debts");

            migrationBuilder.DropColumn(
                name: "IsAdvance",
                table: "CounterpartyPayments");
        }
    }
}
