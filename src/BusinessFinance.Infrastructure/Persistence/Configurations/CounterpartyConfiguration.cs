using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using BusinessFinance.Domain;
using BusinessFinance.Infrastructure.Identity;

namespace BusinessFinance.Infrastructure.Persistence.Configurations;

internal sealed class CounterpartyConfiguration : IEntityTypeConfiguration<Counterparty>
{
    public void Configure(EntityTypeBuilder<Counterparty> builder)
    {
        builder.ToTable("Counterparties", table =>
        {
            table.HasCheckConstraint(
                "CK_Counterparties_OpeningBalance", "[OpeningReceivable] >= 0 AND [OpeningPayable] >= 0");
            // Tür boş olabilir: bu ayrımdan önce açılmış kişinin türü bilinmez
            // ve uydurulmaz (ADR 0022 İ5).
            table.HasCheckConstraint("CK_Counterparties_Scope", "[Scope] IS NULL OR [Scope] IN (1, 2)");
        });

        builder.HasKey(counterparty => counterparty.Id);

        // Hareketler karşı tarafa (UserId, Id) ile bağlanır; başka kullanıcının
        // karşı tarafına yazılan bir hareket veritabanı seviyesinde reddedilir.
        builder.HasAlternateKey(counterparty => new { counterparty.UserId, counterparty.Id });

        builder.Property(counterparty => counterparty.Name)
            .HasMaxLength(Counterparty.MaximumNameLength)
            .IsRequired();
        builder.Property(counterparty => counterparty.Note)
            .HasMaxLength(Counterparty.MaximumNoteLength);
        builder.Property(counterparty => counterparty.IsActive).IsRequired();
        builder.Property(counterparty => counterparty.Scope).HasConversion<byte?>().HasColumnType("tinyint");
        builder.Property(counterparty => counterparty.OpeningReceivable).HasPrecision(19, 4);
        builder.Property(counterparty => counterparty.OpeningPayable).HasPrecision(19, 4);

        // Anahtar uygulamada hesaplanır (`Counterparty.NameKeyOf`) ve ikili
        // karşılaştırılır: veritabanının harf kuralı uygulamanınkinden
        // ayrışamaz. Uzunluk, kural sıkılaşmadan önce açılmış aynı adlı ikinci
        // kişinin ayırt edici ekini ("#" + kimlik) de taşır.
        builder.Property(counterparty => counterparty.NameKey)
            .HasMaxLength(Counterparty.MaximumNameLength + 40)
            .UseCollation("Latin1_General_100_BIN2")
            .IsRequired();

        // Aynı kişinin iki kez oluşmasını engelleyen teklik. Müşteri/tedarikçi
        // ayrımı yok: aynı ad tek kayıttır, yön hareketin kendisinde durur.
        // Ad kolonunun kendisi üzerindeki teklik yetmiyordu: veritabanının
        // harf kuralı Türkçe İ/i ve I/ı çiftlerini ayrı sayıyor, "ÖRNEK
        // ELEKTRİK" ile "Örnek Elektrik" iki ayrı kişi olarak açılıyordu.
        builder.HasIndex(counterparty => new { counterparty.UserId, counterparty.NameKey })
            .IsUnique()
            .HasDatabaseName("UX_Counterparties_UserId_NameKey");
        builder.HasIndex(counterparty => new { counterparty.UserId, counterparty.IsActive, counterparty.Name })
            .HasDatabaseName("IX_Counterparties_UserId_IsActive_Name");

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(counterparty => counterparty.UserId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}

internal sealed class CounterpartyChargeConfiguration : IEntityTypeConfiguration<CounterpartyCharge>
{
    public void Configure(EntityTypeBuilder<CounterpartyCharge> builder)
    {
        builder.ToTable("CounterpartyCharges", table =>
        {
            table.HasCheckConstraint("CK_CounterpartyCharges_Amount", "[Amount] > 0");
            table.HasCheckConstraint("CK_CounterpartyCharges_Currency", "[Currency] = 1");
            table.HasCheckConstraint("CK_CounterpartyCharges_Direction", "[Direction] IN (1, 2)");

            // Borçlandırma gelir/gider tanır, bu yüzden kapsam taşır (ADR 0013).
            table.HasCheckConstraint("CK_CounterpartyCharges_Scope", "[Scope] IN (1, 2)");
        });

        builder.HasKey(charge => charge.Id);
        builder.HasAlternateKey(charge => new { charge.UserId, charge.Id });
        builder.Property(charge => charge.Direction).HasConversion<byte>().HasColumnType("tinyint");
        builder.Property(charge => charge.Scope).HasConversion<byte>().HasColumnType("tinyint");
        builder.Property(charge => charge.ChargeDate).HasColumnType("date");
        builder.Property(charge => charge.DueDate).HasColumnType("date");
        builder.Property(charge => charge.Description)
            .HasMaxLength(CounterpartyCharge.MaximumDescriptionLength);
        builder.Property(charge => charge.IsCancelled).IsRequired();
        builder.Property(charge => charge.CancelledAtUtc).HasColumnType("datetimeoffset");
        builder.OwnsOne(charge => charge.Amount, money =>
        {
            money.Property(value => value.Amount).HasColumnName("Amount").HasPrecision(19, 4);
            money.Property(value => value.Currency)
                .HasColumnName("Currency").HasConversion<byte>().HasColumnType("tinyint");
        });

        // Cari bakiye sorgusunun okuduğu indeks: karşı taraf başına, iptal
        // edilmemiş satırlar. Yön sütunu indekste olduğu için alacak/borç
        // toplamları aynı taramadan çıkar.
        builder.HasIndex(charge => new
        { charge.UserId, charge.CounterpartyId, charge.IsCancelled, charge.Direction, charge.DueDate })
            .HasDatabaseName("IX_CounterpartyCharges_UserId_CounterpartyId_Cancelled_Direction");
        builder.HasIndex(charge => new { charge.UserId, charge.CategoryId, charge.ChargeDate })
            .HasDatabaseName("IX_CounterpartyCharges_UserId_CategoryId_Date");

        builder.HasOne<ApplicationUser>().WithMany().HasForeignKey(charge => charge.UserId)
            .OnDelete(DeleteBehavior.Restrict);
        builder.HasOne<Counterparty>().WithMany()
            .HasForeignKey(charge => new { charge.UserId, charge.CounterpartyId })
            .HasPrincipalKey(counterparty => new { counterparty.UserId, counterparty.Id })
            .OnDelete(DeleteBehavior.Restrict);
        builder.HasOne<Category>().WithMany()
            .HasForeignKey(charge => new { charge.UserId, charge.CategoryId })
            .HasPrincipalKey(category => new { category.UserId, category.Id })
            .OnDelete(DeleteBehavior.Restrict);
        builder.Ignore(charge => charge.NetAmount);
        builder.HasMany(charge => charge.Discounts).WithOne()
            .HasForeignKey(discount => new { discount.UserId, discount.ChargeId })
            .HasPrincipalKey(charge => new { charge.UserId, charge.Id })
            .OnDelete(DeleteBehavior.Restrict);
        builder.Navigation(charge => charge.Discounts).UsePropertyAccessMode(PropertyAccessMode.Field);
    }
}

/// <summary>
/// Cari alımın indirimi. Karşı taraf ve yön alımınkinin kopyasıdır; bakiye
/// sorgusu indirimi kişi ve yönle doğrudan düşer.
/// </summary>
internal sealed class CounterpartyChargeDiscountConfiguration : IEntityTypeConfiguration<CounterpartyChargeDiscount>
{
    public void Configure(EntityTypeBuilder<CounterpartyChargeDiscount> builder)
    {
        builder.ToTable("CounterpartyChargeDiscounts", table =>
        {
            table.HasCheckConstraint("CK_CounterpartyChargeDiscounts_Amount", "[Amount] > 0");
            table.HasCheckConstraint("CK_CounterpartyChargeDiscounts_Direction", "[Direction] IN (1, 2)");
        });

        builder.HasKey(discount => discount.Id);
        builder.Property(discount => discount.Id).ValueGeneratedNever();
        builder.Property(discount => discount.Direction).HasConversion<byte>().HasColumnType("tinyint");
        builder.Property(discount => discount.Amount).HasPrecision(19, 4);
        builder.Property(discount => discount.DiscountDate).HasColumnType("date");
        builder.Property(discount => discount.RecordedAtUtc).HasColumnType("datetimeoffset");
        builder.Property(discount => discount.CancelledAtUtc).HasColumnType("datetimeoffset");
        builder.HasOne<Counterparty>().WithMany()
            .HasForeignKey(discount => new { discount.UserId, discount.CounterpartyId })
            .HasPrincipalKey(counterparty => new { counterparty.UserId, counterparty.Id })
            .OnDelete(DeleteBehavior.Restrict);
        builder.HasIndex(discount => new { discount.UserId, discount.CounterpartyId, discount.IsCancelled, discount.Direction })
            .HasDatabaseName("IX_CounterpartyChargeDiscounts_UserId_CounterpartyId_Cancelled_Direction");
        // "Kalanı indirim say" ile ödemeyle birlikte yazılan indirimde o ödeme.
        builder.HasOne<CounterpartyPayment>().WithMany()
            .HasForeignKey(discount => new { discount.UserId, discount.PaymentId })
            .HasPrincipalKey(payment => new { payment.UserId, payment.Id })
            .OnDelete(DeleteBehavior.Restrict)
            .IsRequired(false);
        builder.HasIndex(discount => new { discount.UserId, discount.PaymentId })
            .HasFilter("[PaymentId] IS NOT NULL")
            .HasDatabaseName("IX_CounterpartyChargeDiscounts_UserId_PaymentId");
    }
}

internal sealed class CounterpartyPaymentConfiguration : IEntityTypeConfiguration<CounterpartyPayment>
{
    public void Configure(EntityTypeBuilder<CounterpartyPayment> builder)
    {
        builder.ToTable("CounterpartyPayments", table =>
        {
            table.HasCheckConstraint("CK_CounterpartyPayments_Amount", "[Amount] > 0");
            table.HasCheckConstraint("CK_CounterpartyPayments_Currency", "[Currency] = 1");
            table.HasCheckConstraint("CK_CounterpartyPayments_Direction", "[Direction] IN (1, 2)");
            // Para ya bir hesaptan çıkar/girer ya da kişiye kredi kartıyla
            // ödenir; tam olarak biri. Kart yalnız ödemede (borç yönü, 1).
            table.HasCheckConstraint(
                "CK_CounterpartyPayments_Source",
                "([AccountId] IS NULL AND [CreditCardId] IS NOT NULL AND [Direction] = 1 AND [PosSettlementId] IS NULL) OR " +
                "([AccountId] IS NOT NULL AND [CreditCardId] IS NULL)");
        });

        // Tahsilat yalnız parayı taşır: ne kategori ne kapsam kolonu var
        // (ADR 0014). Kolonu eklemek, gelir/gider raporuna hiç girmeyen bir
        // kaydı bölünebilir gibi göstermek olurdu.
        builder.HasKey(payment => payment.Id);
        builder.HasAlternateKey(payment => new { payment.UserId, payment.Id });
        builder.Property(payment => payment.Direction).HasConversion<byte>().HasColumnType("tinyint");
        builder.Property(payment => payment.PaymentDate).HasColumnType("date");
        builder.Property(payment => payment.Description)
            .HasMaxLength(CounterpartyPayment.MaximumDescriptionLength);
        builder.Property(payment => payment.IsCancelled).IsRequired();
        builder.Property(payment => payment.CancelledAtUtc).HasColumnType("datetimeoffset");
        builder.Property(payment => payment.IsAdvance);
        builder.OwnsOne(payment => payment.Amount, money =>
        {
            money.Property(value => value.Amount).HasColumnName("Amount").HasPrecision(19, 4);
            money.Property(value => value.Currency)
                .HasColumnName("Currency").HasConversion<byte>().HasColumnType("tinyint");
        });

        builder.HasIndex(payment => new { payment.UserId, payment.CounterpartyId, payment.IsCancelled, payment.Direction })
            .HasDatabaseName("IX_CounterpartyPayments_UserId_CounterpartyId_Cancelled_Direction");
        builder.HasIndex(payment => new { payment.UserId, payment.AccountId, payment.PaymentDate })
            .HasDatabaseName("IX_CounterpartyPayments_UserId_AccountId_Date");
        // Bir kartla tahsil kaydı tek bir tahsilatın yoldaki parasıdır.
        builder.HasIndex(payment => new { payment.UserId, payment.PosSettlementId })
            .IsUnique()
            .HasFilter("[PosSettlementId] IS NOT NULL")
            .HasDatabaseName("UX_CounterpartyPayments_UserId_PosSettlementId");
        builder.HasIndex(payment => new { payment.UserId, payment.PaidWithChargeId })
            .HasFilter("[PaidWithChargeId] IS NOT NULL")
            .HasDatabaseName("IX_CounterpartyPayments_UserId_PaidWithChargeId");

        builder.HasOne<ApplicationUser>().WithMany().HasForeignKey(payment => payment.UserId)
            .OnDelete(DeleteBehavior.Restrict);
        builder.HasOne<Counterparty>().WithMany()
            .HasForeignKey(payment => new { payment.UserId, payment.CounterpartyId })
            .HasPrincipalKey(counterparty => new { counterparty.UserId, counterparty.Id })
            .OnDelete(DeleteBehavior.Restrict);
        builder.HasOne<Account>().WithMany()
            .HasForeignKey(payment => new { payment.UserId, payment.AccountId })
            .HasPrincipalKey(account => new { account.UserId, account.Id })
            .OnDelete(DeleteBehavior.Restrict)
            .IsRequired(false);
        // Kişiye kredi kartıyla ödemede kart; kart borcunu artırır (S2).
        builder.HasOne<CreditCard>().WithMany()
            .HasForeignKey(payment => new { payment.UserId, payment.CreditCardId })
            .HasPrincipalKey(card => new { card.UserId, card.Id })
            .OnDelete(DeleteBehavior.Restrict)
            .IsRequired(false);
        builder.HasIndex(payment => new { payment.UserId, payment.CreditCardId, payment.PaymentDate })
            .HasFilter("[CreditCardId] IS NOT NULL")
            .HasDatabaseName("IX_CounterpartyPayments_UserId_CreditCardId_Date");
        // Kartla tahsilde paranın yoldaki kaydı (ADR 0019 T5); değilse boş.
        builder.HasOne<PosSettlement>().WithMany()
            .HasForeignKey(payment => new { payment.UserId, payment.PosSettlementId })
            .HasPrincipalKey(settlement => new { settlement.UserId, settlement.Id })
            .OnDelete(DeleteBehavior.Restrict)
            .IsRequired(false);
        // Satışla birlikte yazılan peşin ya da avans tutarında o satış.
        builder.HasOne<CounterpartyCharge>().WithMany()
            .HasForeignKey(payment => new { payment.UserId, payment.PaidWithChargeId })
            .HasPrincipalKey(charge => new { charge.UserId, charge.Id })
            .OnDelete(DeleteBehavior.Restrict)
            .IsRequired(false);
    }
}

/// <summary>
/// Borç para: para taşır, gelir/gider yazmaz (ADR 0022 İ3).
/// Borçlandırmadan ayrı tablodadır; kategori ve kapsam kolonu yoktur.
/// </summary>
internal sealed class CounterpartyLoanConfiguration : IEntityTypeConfiguration<CounterpartyLoan>
{
    public void Configure(EntityTypeBuilder<CounterpartyLoan> builder)
    {
        builder.ToTable("CounterpartyLoans", table =>
        {
            table.HasCheckConstraint("CK_CounterpartyLoans_Amount", "[Amount] > 0");
            table.HasCheckConstraint("CK_CounterpartyLoans_Currency", "[Currency] = 1");
            table.HasCheckConstraint("CK_CounterpartyLoans_Direction", "[Direction] IN (1, 2)");
            table.HasCheckConstraint(
                "CK_CounterpartyLoans_DueDate", "[DueDate] IS NULL OR [DueDate] >= [LoanDate]");
        });
        builder.HasKey(loan => loan.Id);
        builder.Property(loan => loan.Id).ValueGeneratedNever();
        builder.HasAlternateKey(loan => new { loan.UserId, loan.Id });
        builder.Property(loan => loan.Direction).HasConversion<byte>().HasColumnType("tinyint");
        builder.Property(loan => loan.LoanDate).HasColumnType("date");
        builder.Property(loan => loan.DueDate).HasColumnType("date");
        builder.Property(loan => loan.Description)
            .HasMaxLength(CounterpartyLoan.MaximumDescriptionLength);
        builder.Property(loan => loan.IsCancelled).IsRequired();
        builder.Property(loan => loan.CancelledAtUtc).HasColumnType("datetimeoffset");
        builder.OwnsOne(loan => loan.Amount, money =>
        {
            money.Property(value => value.Amount).HasColumnName("Amount").HasPrecision(19, 4);
            money.Property(value => value.Currency)
                .HasColumnName("Currency").HasConversion<byte>().HasColumnType("tinyint");
        });
        builder.Ignore(loan => loan.SignedAccountEffect);

        builder.HasIndex(loan => new
        { loan.UserId, loan.CounterpartyId, loan.IsCancelled, loan.Direction, loan.DueDate })
            .HasDatabaseName("IX_CounterpartyLoans_UserId_CounterpartyId_Cancelled_Direction");
        builder.HasIndex(loan => new { loan.UserId, loan.AccountId, loan.LoanDate })
            .HasDatabaseName("IX_CounterpartyLoans_UserId_AccountId_Date");

        builder.HasOne<ApplicationUser>().WithMany().HasForeignKey(loan => loan.UserId)
            .OnDelete(DeleteBehavior.Restrict);
        builder.HasOne<Counterparty>().WithMany()
            .HasForeignKey(loan => new { loan.UserId, loan.CounterpartyId })
            .HasPrincipalKey(counterparty => new { counterparty.UserId, counterparty.Id })
            .OnDelete(DeleteBehavior.Restrict);
        builder.HasOne<Account>().WithMany()
            .HasForeignKey(loan => new { loan.UserId, loan.AccountId })
            .HasPrincipalKey(account => new { account.UserId, account.Id })
            .OnDelete(DeleteBehavior.Restrict);
    }
}

/// <summary>
/// Vazgeçme: tanır (gelir ya da gider), para taşımaz (ADR 0021 İ4).
/// </summary>
internal sealed class CounterpartyWriteOffConfiguration : IEntityTypeConfiguration<CounterpartyWriteOff>
{
    public void Configure(EntityTypeBuilder<CounterpartyWriteOff> builder)
    {
        builder.ToTable("CounterpartyWriteOffs", table =>
        {
            table.HasCheckConstraint("CK_CounterpartyWriteOffs_Amount", "[Amount] > 0");
            table.HasCheckConstraint("CK_CounterpartyWriteOffs_Currency", "[Currency] = 1");
            table.HasCheckConstraint("CK_CounterpartyWriteOffs_Direction", "[Direction] IN (1, 2)");
            table.HasCheckConstraint("CK_CounterpartyWriteOffs_Scope", "[Scope] IN (1, 2)");
        });

        builder.HasKey(writeOff => writeOff.Id);
        builder.Property(writeOff => writeOff.Id).ValueGeneratedNever();
        builder.HasAlternateKey(writeOff => new { writeOff.UserId, writeOff.Id });
        builder.Property(writeOff => writeOff.Direction).HasConversion<byte>().HasColumnType("tinyint");
        builder.Property(writeOff => writeOff.Scope).HasConversion<byte>().HasColumnType("tinyint");
        builder.Property(writeOff => writeOff.WriteOffDate).HasColumnType("date");
        builder.Property(writeOff => writeOff.Description)
            .HasMaxLength(CounterpartyWriteOff.MaximumDescriptionLength);
        builder.Property(writeOff => writeOff.IsCancelled).IsRequired();
        builder.Property(writeOff => writeOff.CancelledAtUtc).HasColumnType("datetimeoffset");
        builder.OwnsOne(writeOff => writeOff.Amount, money =>
        {
            money.Property(value => value.Amount).HasColumnName("Amount").HasPrecision(19, 4);
            money.Property(value => value.Currency).HasColumnName("Currency")
                .HasConversion<byte>().HasColumnType("tinyint");
        });

        builder.HasIndex(writeOff => new
        { writeOff.UserId, writeOff.CounterpartyId, writeOff.IsCancelled, writeOff.Direction })
            .HasDatabaseName("IX_CounterpartyWriteOffs_UserId_CounterpartyId_Cancelled_Direction");
        builder.HasIndex(writeOff => new { writeOff.UserId, writeOff.WriteOffDate })
            .HasDatabaseName("IX_CounterpartyWriteOffs_UserId_Date");

        builder.HasOne<ApplicationUser>().WithMany().HasForeignKey(writeOff => writeOff.UserId)
            .OnDelete(DeleteBehavior.Restrict);
        builder.HasOne<Counterparty>().WithMany()
            .HasForeignKey(writeOff => new { writeOff.UserId, writeOff.CounterpartyId })
            .HasPrincipalKey(counterparty => new { counterparty.UserId, counterparty.Id })
            .OnDelete(DeleteBehavior.Restrict);
        builder.HasOne<Category>().WithMany()
            .HasForeignKey(writeOff => new { writeOff.UserId, writeOff.CategoryId })
            .HasPrincipalKey(category => new { category.UserId, category.Id })
            .OnDelete(DeleteBehavior.Restrict);
    }
}
