using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using BusinessFinance.Domain;
using BusinessFinance.Infrastructure.Identity;

namespace BusinessFinance.Infrastructure.Persistence.Configurations;

internal sealed class CategoryConfiguration : IEntityTypeConfiguration<Category>
{
    public void Configure(EntityTypeBuilder<Category> builder)
    {
        builder.ToTable("Categories", table =>
        {
            table.HasCheckConstraint("CK_Categories_Type", "[Type] IN (1, 2)");
            table.HasCheckConstraint(
                "CK_Categories_DefaultScope",
                "[DefaultScope] IS NULL OR [DefaultScope] IN (1, 2)");

            // Vergi bir nakit çıkışıdır; yalnız gider kategorisi işaretlenir.
            table.HasCheckConstraint("CK_Categories_IsTax", "[IsTax] = 0 OR [Type] = 2");
            table.HasCheckConstraint("CK_Categories_Role",
                "[Role] IS NULL OR ([Role] IN (1, 2, 3, 4, 5) AND [DefaultScope] IS NULL AND (([Role] = 2 AND [Type] = 1) OR ([Role] <> 2 AND [Type] = 2)))");
        });

        builder.HasKey(category => category.Id);
        builder.HasAlternateKey(category => new { category.UserId, category.Id });

        builder.Property(category => category.Name)
            .HasMaxLength(Category.MaximumNameLength)
            .IsRequired();
        builder.Property(category => category.Type).HasConversion<byte>().HasColumnType("tinyint");
        builder.Property(category => category.DefaultScope).HasConversion<byte?>().HasColumnType("tinyint");
        builder.Property(category => category.IsActive).IsRequired();
        builder.Property(category => category.IsTax).IsRequired();
        builder.Property(category => category.Role).HasConversion<byte?>().HasColumnType("tinyint");
        builder.HasIndex(category => new { category.UserId, category.Role })
            .IsUnique().HasFilter("[Role] IS NOT NULL")
            .HasDatabaseName("UX_Categories_UserId_Role");

        // Ad anahtarı uygulamada hesaplanır (`NameKeys`) ve ikili
        // karşılaştırılır; veritabanının harf kuralı (Türkçe İ/i ve I/ı
        // çiftlerini ayrı sayıyordu) teklik kararına karışmaz. Uzunluk, eski
        // aynı adlı ikinci kaydın ayırt edici ekini de taşır.
        builder.Property(category => category.NameKey)
            .HasMaxLength(Category.MaximumNameLength + NameKeys.ApartSuffixAllowance)
            .UseCollation("Latin1_General_100_BIN2")
            .IsRequired();

        // Teklik türle birlikte: gelir `Diğer` ile gider `Diğer` ikisi de durur.
        builder.HasIndex(category => new { category.UserId, category.Type, category.NameKey })
            .IsUnique()
            .HasDatabaseName("UX_Categories_UserId_Type_NameKey");
        builder.HasIndex(category => new { category.UserId, category.IsActive, category.Type, category.Name })
            .HasDatabaseName("IX_Categories_UserId_IsActive_Type_Name");

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(category => category.UserId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}
