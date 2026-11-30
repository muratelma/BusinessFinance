using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace BusinessFinance.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddCashRegisterAndPosBank : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // POS'un bankası logo içindir; eski POS'ta bilinmiyor ve boş kalır
            // (uydurulmaz).
            migrationBuilder.AddColumn<string>(
                name: "BankKey",
                table: "PosDefinitions",
                type: "varchar(32)",
                unicode: false,
                maxLength: 32,
                nullable: true);

            // Kasa işareti bu migration'la geldi: var olan hesapların hiçbiri
            // kasa olarak işaretlenmemiştir (Kasa D1-a). Bu bilinen bir
            // değerdir, uydurma değil. Kolon önce nullable eklenir ve
            // doldurulur, sonra zorunlu yapılır: `defaultValue` kalıcı bir
            // DEFAULT kısıtı bırakır ve şema modelden ayrışırdı. Kısıt ve
            // indeks kolon dolduktan sonra gelir.
            migrationBuilder.AddColumn<bool>(
                name: "IsCashRegister",
                table: "Accounts",
                type: "bit",
                nullable: true);

            migrationBuilder.Sql("UPDATE [Accounts] SET [IsCashRegister] = 0;");

            migrationBuilder.AlterColumn<bool>(
                name: "IsCashRegister",
                table: "Accounts",
                type: "bit",
                nullable: false,
                oldClrType: typeof(bool),
                oldType: "bit",
                oldNullable: true);

            migrationBuilder.CreateIndex(
                name: "UX_Accounts_UserId_CashRegister",
                table: "Accounts",
                column: "UserId",
                unique: true,
                filter: "[IsCashRegister] = 1");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Accounts_CashRegister",
                table: "Accounts",
                sql: "[IsCashRegister] = 0 OR ([Type] = 1 AND [IsActive] = 1 AND ([DefaultScope] IS NULL OR [DefaultScope] = 1))");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // Geri dönüş kasanın işaretini ve POS'ların bankasını siler; gün
            // sonu kasasız kalırdı. Veri kaybettirmek yerine durur.
            migrationBuilder.Sql(
                """
                IF EXISTS (SELECT 1 FROM [Accounts] WHERE [IsCashRegister] = 1)
                    OR EXISTS (SELECT 1 FROM [PosDefinitions] WHERE [BankKey] IS NOT NULL)
                    THROW 50029, 'An account is marked as the cash register or a pos has a bank; the downgrade would lose them.', 1;
                """);

            migrationBuilder.DropIndex(
                name: "UX_Accounts_UserId_CashRegister",
                table: "Accounts");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Accounts_CashRegister",
                table: "Accounts");

            migrationBuilder.DropColumn(
                name: "BankKey",
                table: "PosDefinitions");

            migrationBuilder.DropColumn(
                name: "IsCashRegister",
                table: "Accounts");
        }
    }
}
