using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace BusinessFinance.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddSubscriptionsAndPlanRetirement : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_RecurringTransactions_Amount",
                table: "RecurringTransactions");

            migrationBuilder.DropCheckConstraint(
                name: "CK_RecurringTransactions_Source",
                table: "RecurringTransactions");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Categories_Role",
                table: "Categories");

            migrationBuilder.AddColumn<DateTime>(
                name: "DeletedAtUtc",
                table: "RecurringTransactions",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ServiceKey",
                table: "RecurringTransactions",
                type: "varchar(40)",
                unicode: false,
                maxLength: 40,
                nullable: true);

            migrationBuilder.AddColumn<DateOnly>(
                name: "TrialEndsOn",
                table: "RecurringTransactions",
                type: "date",
                nullable: true);

            migrationBuilder.AddColumn<byte>(
                name: "TrialIntent",
                table: "RecurringTransactions",
                type: "tinyint",
                nullable: true);

            migrationBuilder.AddColumn<byte>(
                name: "TrialReminderDays",
                table: "RecurringTransactions",
                type: "tinyint",
                nullable: true);

            migrationBuilder.AddCheckConstraint(
                name: "CK_RecurringTransactions_Amount",
                table: "RecurringTransactions",
                sql: "([Amount] IS NULL AND ([TaxKind] IS NOT NULL OR ([TrialIntent] IS NOT NULL AND [TrialIntent] = 2))) OR ([Amount] IS NOT NULL AND [Amount] > 0)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_RecurringTransactions_Source",
                table: "RecurringTransactions",
                sql: "([SourceType] IS NOT NULL AND [SourceType] = 1 AND [AccountId] IS NOT NULL AND [CreditCardId] IS NULL) OR ([SourceType] IS NOT NULL AND [SourceType] = 2 AND [AccountId] IS NULL AND [CreditCardId] IS NOT NULL) OR ([SourceType] IS NULL AND ([TaxKind] IS NOT NULL OR ([TrialIntent] IS NOT NULL AND [TrialIntent] = 2)) AND [AccountId] IS NULL AND [CreditCardId] IS NULL)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_RecurringTransactions_Subscription",
                table: "RecurringTransactions",
                sql: "[ServiceKey] IS NULL OR ([Kind] = 2 AND [TaxKind] IS NULL)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_RecurringTransactions_Trial",
                table: "RecurringTransactions",
                sql: "([TrialEndsOn] IS NULL AND [TrialIntent] IS NULL AND [TrialReminderDays] IS NULL) OR ([TrialEndsOn] IS NOT NULL AND [TrialIntent] IS NOT NULL AND [TrialIntent] IN (1, 2) AND [ServiceKey] IS NOT NULL AND ([TrialReminderDays] IS NULL OR [TrialReminderDays] BETWEEN 0 AND 7))");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Categories_Role",
                table: "Categories",
                sql: "[Role] IS NULL OR ([Role] IN (1, 2, 3, 4, 5) AND [DefaultScope] IS NULL AND (([Role] = 2 AND [Type] = 1) OR ([Role] <> 2 AND [Type] = 2)))");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // Silinmiş plan listelere geri döner, abonelik ve deneme bilgisi
            // kaybolur, ücreti girilmemiş deneme eski CHECK'e uymaz: geri
            // dönüş veri kaybettirmek yerine durur.
            migrationBuilder.Sql(
                """
                IF EXISTS (SELECT 1 FROM [RecurringTransactions]
                           WHERE [DeletedAtUtc] IS NOT NULL OR [ServiceKey] IS NOT NULL OR [TrialEndsOn] IS NOT NULL)
                    THROW 50027, 'Recurring plans carry subscriptions or deletions; the downgrade would lose them.', 1;
                """);

            migrationBuilder.DropCheckConstraint(
                name: "CK_RecurringTransactions_Amount",
                table: "RecurringTransactions");

            migrationBuilder.DropCheckConstraint(
                name: "CK_RecurringTransactions_Source",
                table: "RecurringTransactions");

            migrationBuilder.DropCheckConstraint(
                name: "CK_RecurringTransactions_Subscription",
                table: "RecurringTransactions");

            migrationBuilder.DropCheckConstraint(
                name: "CK_RecurringTransactions_Trial",
                table: "RecurringTransactions");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Categories_Role",
                table: "Categories");

            migrationBuilder.DropColumn(
                name: "DeletedAtUtc",
                table: "RecurringTransactions");

            migrationBuilder.DropColumn(
                name: "ServiceKey",
                table: "RecurringTransactions");

            migrationBuilder.DropColumn(
                name: "TrialEndsOn",
                table: "RecurringTransactions");

            migrationBuilder.DropColumn(
                name: "TrialIntent",
                table: "RecurringTransactions");

            migrationBuilder.DropColumn(
                name: "TrialReminderDays",
                table: "RecurringTransactions");

            migrationBuilder.AddCheckConstraint(
                name: "CK_RecurringTransactions_Amount",
                table: "RecurringTransactions",
                sql: "([Amount] IS NULL AND [TaxKind] IS NOT NULL) OR ([Amount] IS NOT NULL AND [Amount] > 0)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_RecurringTransactions_Source",
                table: "RecurringTransactions",
                sql: "([SourceType] IS NOT NULL AND [SourceType] = 1 AND [AccountId] IS NOT NULL AND [CreditCardId] IS NULL) OR ([SourceType] IS NOT NULL AND [SourceType] = 2 AND [AccountId] IS NULL AND [CreditCardId] IS NOT NULL) OR ([SourceType] IS NULL AND [TaxKind] IS NOT NULL AND [AccountId] IS NULL AND [CreditCardId] IS NULL)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Categories_Role",
                table: "Categories",
                sql: "[Role] IS NULL OR ([Role] IN (1, 2, 3, 4) AND [DefaultScope] IS NULL AND (([Role] = 2 AND [Type] = 1) OR ([Role] <> 2 AND [Type] = 2)))");
        }
    }
}
