using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace BusinessFinance.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AdoptSubscriptionCategories : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // Varsayılan setin "Abonelikler" kategorisi abonelik rolünü alır ve
            // iki kapsama açılır (kategorinin tarafı yalnız genişler, ADR 0020
            // İ6). Rollerin ilk eklenişindeki eşlemenin aynısı: aynı adlı
            // kategorilerden aktif ve en eski kimlikli olan seçilir; rolü olan
            // kullanıcıya dokunulmaz. Kayıtların kapsamı değişmez.
            migrationBuilder.Sql("""
                WITH Ranked AS (
                    SELECT c.[Id], ROW_NUMBER() OVER (PARTITION BY c.[UserId] ORDER BY c.[IsActive] DESC, c.[Id]) AS [Rank]
                    FROM [Categories] c
                    WHERE c.[Type] = 2 AND c.[Role] IS NULL
                      AND (c.[NameKey] = N'abonelikler' OR c.[NameKey] LIKE N'abonelikler#%')
                      AND NOT EXISTS (
                          SELECT 1 FROM [Categories] o WHERE o.[UserId] = c.[UserId] AND o.[Role] = 5)
                )
                UPDATE c SET c.[Role] = 5, c.[DefaultScope] = NULL
                FROM [Categories] c INNER JOIN Ranked r ON c.[Id] = r.[Id]
                WHERE r.[Rank] = 1;
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // Rol kalkar; açılan kapsam geri daraltılmaz (geçmişi bilinmiyor).
            migrationBuilder.Sql("UPDATE [Categories] SET [Role] = NULL WHERE [Role] = 5;");
        }
    }
}
