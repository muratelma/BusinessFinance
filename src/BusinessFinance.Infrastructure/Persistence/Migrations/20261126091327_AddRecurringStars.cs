using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace BusinessFinance.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddRecurringStars : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // Kolonlar önce nullable eklenir, mevcut planlar doldurulur, sonra
            // zorunlu yapılır: `defaultValue` tabloda kalıcı bir DEFAULT kısıtı
            // bırakır ve şema modelden sessizce ayrışırdı.
            foreach (var column in Columns)
            {
                migrationBuilder.AddColumn<bool>(
                    name: column,
                    table: "RecurringTransactions",
                    type: "bit",
                    nullable: true);
            }

            // Yıldız bu migration'la geldi: mevcut planlar iki şeritte de
            // yıldızsızdır. Bu bilinen bir değerdir, uydurma değil.
            migrationBuilder.Sql(
                "UPDATE [RecurringTransactions] SET [IsStarredInRecurring] = 0, [IsStarredInSubscriptions] = 0;");

            foreach (var column in Columns)
            {
                migrationBuilder.AlterColumn<bool>(
                    name: column,
                    table: "RecurringTransactions",
                    type: "bit",
                    nullable: false,
                    oldClrType: typeof(bool),
                    oldType: "bit",
                    oldNullable: true);
            }
        }

        private static readonly string[] Columns = ["IsStarredInRecurring", "IsStarredInSubscriptions"];

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "IsStarredInRecurring",
                table: "RecurringTransactions");

            migrationBuilder.DropColumn(
                name: "IsStarredInSubscriptions",
                table: "RecurringTransactions");
        }
    }
}
