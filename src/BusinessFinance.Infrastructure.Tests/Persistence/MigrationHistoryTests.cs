using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Microsoft.EntityFrameworkCore.Migrations.Operations;
using BusinessFinance.Infrastructure.Persistence;

namespace BusinessFinance.Infrastructure.Tests.Persistence;

/// <summary>
/// Şema tek bir <c>InitialCreate</c> ile kuruldu (ADR 0012) ve o serbestlik bir
/// daha kullanılmıyor: <c>AddTransactionScope</c> zincirin ilk gerçek yükseltme
/// adımıdır. Bu test artık tekliği değil <b>zinciri</b> koruyor — sırasını,
/// yükseltme güvenliği kurallarına uyduğunu ve şemanın modelle birebir
/// örtüştüğünü.
/// </summary>
public sealed class MigrationHistoryTests
{
    /// <summary>
    /// Zincirin beklenen sırası. Yeni migration eklendiğinde bu liste büyür;
    /// araya bir ad sıkıştırmak veya bir adımı yeniden üretmek burayı kırar.
    /// </summary>
    private static readonly string[] ExpectedChain =
    [
        "InitialCreate",
        "AddTransactionScope",
        "AddUserProfile",
        "AddCounterparties",
        "LinkDebtsToCounterparties",
        "AddObligationsAndCounterpartyDueDates",
        "AddRecurringOccurrenceLimit",
        "AddCashCountsAndPosSettlements",
        "AddVatFields",
        "AddTaxDeductibility",
        "AddQuarterlyRecurrence",
        "AddSavingsGoalScope",
        "AddVerificationCodes",
        "AddCashCountExpectedSnapshot",
        "RemoveVatAndTaxDeductibility",
        "AddTaxPlans",
        "AddPosDefinitions",
        "AddPosDefinitionDefault",
        "AddPosDeposits",
        "AddEntryTimestamps",
        "AddDayCloses",
        "AddDayCloseCountedRecords",
        "AddCardCollections",
        "AddCounterpartyNameKey",
        "AddCashCountTransferAdjustment",
        "AddNameKeys",
        "AddDayCloseOverlaps",
        "AddCategoryRolesAndTransferFees",
        "MergeObligationsAndDebtAgreements",
        "AddDebtPartialPaymentsAndPlans",
        "AddCounterpartyDiscountsAndOpeningBalances",
        "BackfillUsernamesFromEmail",
        "AddCounterpartyScopeAndLoans",
        "AddCounterpartyPaidNow",
        "AddCounterpartyCardPayments",
        "AddCounterpartyWriteOffsAndRemainderDiscounts",
        "AddSubscriptionsAndPlanRetirement",
        "AdoptSubscriptionCategories",
        "AddRecurringStars",
        "AddCreditAndAdvanceMarks",
        "AddCashRegisterAndPosBank"
    ];

    [Fact]
    public void Migrations_FormTheExpectedChainAndMatchTheModel()
    {
        var migrations = LoadMigrations(out var context);
        using (context)
        {
            Assert.Equal(
                ExpectedChain,
                migrations.Select(entry => entry.Id.Split('_', 2)[1]).ToArray());

            // Sıra zaman damgasından okunur; EF migration'ları id sırasına göre
            // uygular ve bu id'ler artan olmak zorundadır.
            Assert.Equal(
                migrations.Select(entry => entry.Id).OrderBy(id => id, StringComparer.Ordinal).ToArray(),
                migrations.Select(entry => entry.Id).ToArray());

            // Asıl kapı: migration ile model arasında fark kalmamalı. Bir entity
            // değişip migration üretilmediğinde burası kırılır.
            Assert.False(context.Database.HasPendingModelChanges());
        }
    }

    [Fact]
    public void InitialCreate_BuildsTheWholeSchemaWithItsFinancialGuards()
    {
        var only = LoadMigrations(out var context).First();
        using (context)
        {
            var up = only.Migration.UpOperations;
            var tables = up.OfType<CreateTableOperation>().ToArray();

            Assert.Equal(27, tables.Length);
            Assert.Equal(65, up.OfType<CreateIndexOperation>().Count());
            Assert.Equal(27, only.Migration.DownOperations.OfType<DropTableOperation>().Count());
            Assert.Equal(81, tables.Sum(table => table.CheckConstraints.Count));
            Assert.Equal(58, tables.Sum(table => table.ForeignKeys.Count));
            Assert.Equal(11, tables.Sum(table => table.UniqueConstraints.Count));

            // Bakiye kalıcı kolon değildir; açılış bakiyesi kısıtla korunur.
            AssertCheck("Accounts", "CK_Accounts_OpeningBalance");

            // Transfer gelir/gider değildir: iki farklı hesap ve tek para birimi şart.
            AssertCheck("Transfers", "CK_Transfers_Amount");
            AssertCheck("Transfers", "CK_Transfers_Currency");
            AssertCheck("Transfers", "CK_Transfers_DifferentAccounts");

            AssertCheck("CreditCards", "CK_CreditCards_Limit");
            AssertCheck("CreditCards", "CK_CreditCards_StatementClosingDay");
            AssertCheck("SavingsGoals", "CK_SavingsGoals_ProgressSource");
            AssertCheck("ImportRows", "CK_ImportRows_Validation");
            AssertCheck("ImportRows", "CK_ImportRows_SignedAmountRange");
            AssertCheck("FinancialAttachments", "CK_FinancialAttachments_ContentType");

            // Tekrarlayan planın kaynağı hesap ya da karttır — tam olarak biri.
            AssertCheck("RecurringTransactions", "CK_RecurringTransactions_Source");

            // Borcun açılış kaynağı ve yönü SQL seviyesinde de bağlıdır.
            AssertCheck("DebtAgreements", "CK_DebtAgreements_Source");
            AssertCheck("DebtAgreements", "CK_DebtAgreements_DirectionalSource");

            // Ayrım kolonları nullable olmak zorunda: bu ayrımdan önce oluşmuş
            // taksitlerin anapara/faiz payı bilinmiyor ve uydurulamaz.
            var installments = tables.Single(table => table.Name == "DebtInstallments");
            Assert.All(
                installments.Columns.Where(column =>
                    column.Name is "PrincipalPortion" or "InterestPortion"),
                column => Assert.True(column.IsNullable, $"{column.Name} nullable olmalı."));
            AssertCheck("DebtInstallments", "CK_DebtInstallments_Split");

            // Eşzamanlı yazımı ayıran rowversion kolonları.
            Assert.Equal(
                3,
                tables.SelectMany(table => table.Columns)
                    .Count(column => column.ColumnType == "rowversion"));

            // Idempotency ve sahiplik izolasyonunu taşıyan tekil indeksler.
            AssertUniqueIndex("UX_InstallmentPlans_UserId_ClientRequestId");
            AssertUniqueIndex("UX_RecurringOccurrences_UserId_OccurrenceKey");
            AssertUniqueIndex("UX_ImportRows_UserId_BatchId_RowNumber");
            AssertUniqueIndex("UX_ImportBatches_UserId_FileFingerprint");

            // Bir occurrence en fazla bir kart harcaması üretir; filtre NULL'ları
            // kapsam dışında bırakır, yoksa gerçekleşmemiş satırlar çakışırdı.
            var chargeIndex = SingleIndex("UX_RecurringOccurrences_UserId_ChargeId");
            Assert.True(chargeIndex.IsUnique);
            Assert.NotNull(chargeIndex.Filter);

            // Occurrence'ın hareketi sahiplik kapsamıyla bağlanabilsin diye.
            Assert.Contains(
                tables.Single(table => table.Name == "BudgetTransactions").UniqueConstraints,
                constraint => constraint.Name == "AK_BudgetTransactions_UserId_Id");

            // Rapor sorgularının dayandığı indeksler.
            Assert.Equal(
                ["UserId", "Year", "Month"],
                SingleIndex("IX_MonthlyBudgets_UserId_Year_Month").Columns);
            AssertIndexExists("IX_RecurringTransactions_UserId_IsActive_NextDate");

            void AssertCheck(string table, string constraint) => Assert.Contains(
                tables.Single(item => item.Name == table).CheckConstraints,
                item => item.Name == constraint);

            CreateIndexOperation SingleIndex(string name) => Assert.Single(
                up.OfType<CreateIndexOperation>(),
                index => index.Name == name);

            void AssertIndexExists(string name) => Assert.Contains(
                up.OfType<CreateIndexOperation>(),
                index => index.Name == name);

            void AssertUniqueIndex(string name)
            {
                var index = SingleIndex(name);
                Assert.True(index.IsUnique, $"{name} tekil olmalı.");
            }
        }
    }

    /// <summary>
    /// Kapsam kolonlarını ekleyen adım yükseltme güvenliği kurallarına uyuyor mu:
    /// kolonlar kısıtlardan önce geliyor, zorunlu kolonlar kalıcı bir veritabanı
    /// varsayılanı bırakmıyor ve isteğe bağlı olanlar nullable.
    /// </summary>
    [Fact]
    public void AddTransactionScope_AddsColumnsBeforeConstraintsAndLeavesNoDefault()
    {
        var scopeMigration = LoadMigrations(out var context)
            .Single(entry => entry.Id.EndsWith("_AddTransactionScope", StringComparison.Ordinal));
        using (context)
        {
            var up = scopeMigration.Migration.UpOperations.ToList();

            var firstCheck = up.FindIndex(operation => operation is AddCheckConstraintOperation);
            var lastColumn = up.FindLastIndex(operation =>
                operation is AddColumnOperation or SqlOperation);
            Assert.True(
                lastColumn < firstCheck,
                "Kolonlar bütün CHECK kısıtlarından önce eklenmeli.");

            // Zorunlu kapsam kolonları ham SQL ile, varsayılansız ekleniyor:
            // tablolar Aşama 01 Grup 1'de boşaltıldı. Bir defaultValue bırakmak
            // hem kalıcı bir veritabanı varsayılanı hem de [Scope] IN (1, 2)
            // kısıtını ihlal eden bir değer bırakırdı.
            var scopeAdds = up.OfType<SqlOperation>()
                .Where(operation => operation.Sql.Contains("[Scope] tinyint NOT NULL", StringComparison.Ordinal))
                .ToArray();
            Assert.Equal(7, scopeAdds.Length);
            Assert.All(scopeAdds, operation =>
                Assert.DoesNotContain("DEFAULT", operation.Sql, StringComparison.OrdinalIgnoreCase));

            // Varsayılan kapsam boş bırakılabilir: tek hesabıyla her şeyi yöneten
            // esnaf için kapsam kategoriden türer.
            var defaultScopeColumns = up.OfType<AddColumnOperation>()
                .Where(operation => operation.Name == "DefaultScope")
                .ToArray();
            Assert.Equal(3, defaultScopeColumns.Length);
            Assert.All(defaultScopeColumns, operation =>
            {
                Assert.True(operation.IsNullable);
                Assert.Null(operation.DefaultValue);
                Assert.Null(operation.DefaultValueSql);
            });

            Assert.Equal(10, up.OfType<AddCheckConstraintOperation>().Count());
        }
    }

    /// <summary>
    /// Cari hesabın üç tablosu boş doğuyor: adım yalnız tablo kuruyor, mevcut
    /// bir tabloya dokunmuyor. Backfill kuralı bu yüzden devreye girmiyor —
    /// yorumlanacak bir geçmiş yok (AGENTS.md, "gerçekten boş tablo" istisnası).
    /// </summary>
    [Fact]
    public void AddCounterparties_OnlyCreatesEmptyTablesWithOwnerScopedKeys()
    {
        var migration = LoadMigrations(out var context)
            .Single(entry => entry.Id.EndsWith("_AddCounterparties", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            var tables = up.OfType<CreateTableOperation>().ToArray();

            Assert.Equal(
                ["Counterparties", "CounterpartyCharges", "CounterpartyPayments"],
                tables.Select(table => table.Name).OrderBy(name => name, StringComparer.Ordinal).ToArray());

            // Mevcut hiçbir tabloya kolon veya kısıt eklenmiyor.
            Assert.Empty(up.OfType<AddColumnOperation>());
            Assert.Empty(up.OfType<AddCheckConstraintOperation>());
            Assert.Equal(
                tables.Length + up.OfType<CreateIndexOperation>().Count(),
                up.Count);

            // Sahiplik izolasyonu foreign key'in kendisinde: hareketler karşı
            // tarafa (UserId, Id) ile bağlanır, başka kullanıcının karşı tarafı
            // veritabanı seviyesinde yazılamaz.
            foreach (var name in new[] { "CounterpartyCharges", "CounterpartyPayments" })
            {
                var ownerScoped = tables.Single(table => table.Name == name).ForeignKeys
                    .Single(key => key.PrincipalTable == "Counterparties");
                Assert.Equal(["UserId", "CounterpartyId"], ownerScoped.Columns);
                Assert.NotNull(ownerScoped.PrincipalColumns);
                Assert.Equal(["UserId", "Id"], ownerScoped.PrincipalColumns);
            }

            // Tahsilat parayı taşır, gelir/gider tanımaz: kategori ve kapsam
            // kolonu hiç yok (ADR 0014).
            var payments = tables.Single(table => table.Name == "CounterpartyPayments");
            Assert.DoesNotContain(payments.Columns, column => column.Name is "CategoryId" or "Scope");

            // Aynı kişi iki kez oluşamaz.
            Assert.Contains(
                up.OfType<CreateIndexOperation>(),
                index => index.Name == "UX_Counterparties_UserId_Name" && index.IsUnique);
        }
    }

    /// <summary>
    /// Eski cari hareketlerin vadesi bilinemez; kolon bu yüzden nullable ve
    /// varsayılansızdır. Yükümlülük tabloları ise bu adımda boş doğar, dolayısıyla
    /// kendi zorunlu alanları backfill gerektirmez.
    /// </summary>
    [Fact]
    public void AddObligationsAndCounterpartyDueDates_PreservesUnknownHistoryAndOwnerScope()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith(
                "_AddObligationsAndCounterpartyDueDates",
                StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            var dueDate = Assert.Single(up.OfType<AddColumnOperation>(), operation =>
                operation.Table == "CounterpartyCharges" && operation.Name == "DueDate");
            Assert.True(dueDate.IsNullable);
            Assert.Null(dueDate.DefaultValue);
            Assert.Null(dueDate.DefaultValueSql);

            var tables = up.OfType<CreateTableOperation>().ToArray();
            Assert.Equal(
                ["ObligationSettlements", "Obligations"],
                tables.Select(table => table.Name)
                    .OrderBy(name => name, StringComparer.Ordinal)
                    .ToArray());

            var obligations = tables.Single(table => table.Name == "Obligations");
            var settlements = tables.Single(table => table.Name == "ObligationSettlements");
            Assert.DoesNotContain(obligations.Columns, column => column.Name == "AccountId");
            Assert.DoesNotContain(
                settlements.Columns,
                column => column.Name is "CategoryId" or "Scope");

            var categoryKey = obligations.ForeignKeys.Single(key =>
                key.PrincipalTable == "Categories");
            var counterpartyKey = obligations.ForeignKeys.Single(key =>
                key.PrincipalTable == "Counterparties");
            var accountKey = settlements.ForeignKeys.Single(key =>
                key.PrincipalTable == "Accounts");
            var obligationKey = settlements.ForeignKeys.Single(key =>
                key.PrincipalTable == "Obligations");

            Assert.Equal(["UserId", "CategoryId"], categoryKey.Columns);
            Assert.Equal(["UserId", "CounterpartyId"], counterpartyKey.Columns);
            Assert.Equal(["UserId", "AccountId"], accountKey.Columns);
            Assert.Equal(["UserId", "ObligationId"], obligationKey.Columns);
            Assert.All(
                new[] { categoryKey, counterpartyKey, accountKey, obligationKey },
                key => Assert.Equal(ReferentialAction.Restrict, key.OnDelete));

            Assert.Contains(
                up.OfType<CreateIndexOperation>(),
                index => index.Name == "UX_ObligationSettlements_UserId_ObligationId" &&
                         index.IsUnique);
        }
    }

    [Fact]
    public void AddRecurringOccurrenceLimit_BackfillsBeforeChecksAndLeavesNoDefault()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddRecurringOccurrenceLimit", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            var generatedCount = Assert.Single(up.OfType<AddColumnOperation>(), operation =>
                operation.Table == "RecurringTransactions" &&
                operation.Name == "GeneratedOccurrenceCount");
            var occurrenceLimit = Assert.Single(up.OfType<AddColumnOperation>(), operation =>
                operation.Table == "RecurringTransactions" &&
                operation.Name == "OccurrenceLimit");
            Assert.True(generatedCount.IsNullable);
            Assert.True(occurrenceLimit.IsNullable);
            Assert.Null(generatedCount.DefaultValue);
            Assert.Null(generatedCount.DefaultValueSql);

            var backfillIndex = up.FindIndex(operation => operation is SqlOperation);
            var requiredIndex = up.FindIndex(operation =>
                operation is AlterColumnOperation alter &&
                alter.Name == "GeneratedOccurrenceCount" &&
                !alter.IsNullable);
            var firstCheckIndex = up.FindIndex(operation =>
                operation is AddCheckConstraintOperation);
            Assert.True(backfillIndex >= 0 && backfillIndex < requiredIndex);
            Assert.True(requiredIndex < firstCheckIndex);

            var backfill = Assert.IsType<SqlOperation>(up[backfillIndex]);
            Assert.Contains("COUNT(*)", backfill.Sql, StringComparison.Ordinal);
            Assert.Contains("RecurringTransactionOccurrences", backfill.Sql, StringComparison.Ordinal);
        }
    }

    /// <summary>
    /// İki tablo da bu adımda <b>boş doğar</b>: yorumlanacak bir geçmiş yoktur,
    /// bu yüzden zorunlu kolonlar backfill istemez ve kalıcı bir DEFAULT
    /// bırakılmaz. Dolu bir tabloda bu yol kullanılmaz.
    /// </summary>
    [Fact]
    public void AddCashCountsAndPosSettlements_CreatesEmptyTablesWithOwnerScopedGuards()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCashCountsAndPosSettlements", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();

            // Yeni tablo yaratılıyor; mevcut bir tabloya zorunlu kolon
            // eklenmiyor, yani backfill sorusu hiç doğmuyor.
            Assert.Empty(up.OfType<AddColumnOperation>());
            var cashCounts = Assert.Single(
                up.OfType<CreateTableOperation>(), table => table.Name == "CashCounts");
            var posSettlements = Assert.Single(
                up.OfType<CreateTableOperation>(), table => table.Name == "PosSettlements");
            Assert.All(
                cashCounts.Columns.Concat(posSettlements.Columns),
                column =>
                {
                    Assert.Null(column.DefaultValue);
                    Assert.Null(column.DefaultValueSql);
                });

            // Sahiplik kapısı SQL seviyesinde de duruyor: her iki tablo da
            // bileşik `(UserId, Id)` anahtarıyla bağlanıyor.
            Assert.All(
                new[] { cashCounts, posSettlements },
                table => Assert.Contains(
                    table.ForeignKeys,
                    key => key.Columns.SequenceEqual(new[] { "UserId", "AccountId" }) &&
                           key.PrincipalColumns!.SequenceEqual(new[] { "UserId", "Id" })));

            // Bir gün ve bir kasa için tek **açık** sayım: filtreli tekil indeks.
            var openCount = Assert.Single(
                up.OfType<CreateIndexOperation>(),
                index => index.Name == "UX_CashCounts_UserId_AccountId_CountDate_Open");
            Assert.True(openCount.IsUnique);
            Assert.Equal("[IsCancelled] = 0", openCount.Filter);

            // Yoldaki paranın türetilebilmesi için gereken alanlar kolon;
            // türetilenler (net tutar, oran) kolon değil.
            var posColumns = posSettlements.Columns.Select(column => column.Name).ToArray();
            Assert.Contains("GrossAmount", posColumns);
            Assert.Contains("CommissionAmount", posColumns);
            Assert.Contains("TransferredOn", posColumns);
            Assert.DoesNotContain("NetAmount", posColumns);
            Assert.DoesNotContain("CommissionRate", posColumns);
            Assert.DoesNotContain("IsInTransit", posColumns);

            // Sayımda beklenen tutar ve fark kolon değildir.
            var countColumns = cashCounts.Columns.Select(column => column.Name).ToArray();
            Assert.Contains("CountedAmount", countColumns);
            Assert.DoesNotContain("ExpectedBalance", countColumns);
            Assert.DoesNotContain("Difference", countColumns);
        }
    }

    /// <summary>
    /// Doğrulama kodları tablosu <b>boş doğar</b>: mevcut hiçbir tabloya kolon
    /// eklenmez, yorumlanacak bir geçmiş yoktur ve kalıcı bir DEFAULT
    /// bırakılmaz. Kod açık saklanmadığı için kolon da kodun kendisi değil
    /// hash'idir.
    /// </summary>
    [Fact]
    public void AddVerificationCodes_CreatesOneEmptyTableThatStoresOnlyTheHash()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddVerificationCodes", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();

            Assert.Empty(up.OfType<AddColumnOperation>());
            Assert.Empty(up.OfType<AlterColumnOperation>());
            Assert.Empty(up.OfType<SqlOperation>());

            var table = Assert.Single(up.OfType<CreateTableOperation>());
            Assert.Equal("VerificationCodes", table.Name);
            Assert.All(table.Columns, column =>
            {
                Assert.Null(column.DefaultValue);
                Assert.Null(column.DefaultValueSql);
            });

            // Kodun kendisi hiçbir kolonda durmaz.
            var columns = table.Columns.Select(column => column.Name).ToArray();
            Assert.Contains("CodeHash", columns);
            Assert.DoesNotContain("Code", columns);

            // Süre, tek kullanım ve deneme sayısı SQL seviyesinde de bağlı.
            var checks = table.CheckConstraints.Select(check => check.Name).ToArray();
            Assert.Contains("CK_VerificationCodes_Expiry", checks);
            Assert.Contains("CK_VerificationCodes_Consumption", checks);
            Assert.Contains("CK_VerificationCodes_FailedAttempts", checks);
            Assert.Contains("CK_VerificationCodes_Purpose", checks);

            var ownerKey = Assert.Single(table.ForeignKeys);
            Assert.Equal("AspNetUsers", ownerKey.PrincipalTable);
            Assert.Equal(ReferentialAction.Restrict, ownerKey.OnDelete);
        }
    }

    /// <summary>
    /// Sayım anındaki beklenen bakiye tarihsel bir gözlemdir: eski sayımlarda
    /// bilinmez, bu yüzden kolon nullable ve varsayılansızdır; backfill yoktur
    /// (bugünkü bakiyeden doldurmak olmamış bir geçmiş uydurmak olurdu).
    /// </summary>
    [Fact]
    public void AddCashCountExpectedSnapshot_AddsOneNullableColumnWithoutBackfill()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCashCountExpectedSnapshot", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            var column = Assert.IsType<AddColumnOperation>(Assert.Single(up));
            Assert.Equal("CashCounts", column.Table);
            Assert.Equal("ExpectedAtCount", column.Name);
            Assert.True(column.IsNullable);
            Assert.Null(column.DefaultValue);
            Assert.Null(column.DefaultValueSql);
            Assert.Equal("decimal(19,4)", column.ColumnType);
        }
    }

    /// <summary>
    /// POS tanımı yeni ve boş bir tablodur; mevcut tahsilatlara eklenen bağ
    /// <b>nullable</b>dır ve varsayılan taşımaz: tanımlar gelmeden önce yazılmış
    /// tahsilatın hangi POS'tan geldiği bilinmiyor ve uydurulmaz (ADR 0019 T4).
    /// </summary>
    [Fact]
    public void AddPosDefinitions_CreatesOneEmptyTableAndLinksSettlementsWithoutInventingHistory()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddPosDefinitions", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();

            var column = Assert.IsType<AddColumnOperation>(
                Assert.Single(up.OfType<AddColumnOperation>()));
            Assert.Equal("PosSettlements", column.Table);
            Assert.Equal("PosDefinitionId", column.Name);
            Assert.True(column.IsNullable);
            Assert.Null(column.DefaultValue);
            Assert.Null(column.DefaultValueSql);

            var table = Assert.Single(up.OfType<CreateTableOperation>());
            Assert.Equal("PosDefinitions", table.Name);
            // Sahiplik: hesap ve iki kategori (UserId, Id) çiftiyle bağlanır.
            Assert.Contains(table.UniqueConstraints, key =>
                key.Columns.SequenceEqual(["UserId", "Id"]));
            Assert.All(
                table.ForeignKeys.Where(key => key.PrincipalTable != "AspNetUsers"),
                key => Assert.Equal("UserId", key.Columns[0]));
            Assert.Equal(3, table.CheckConstraints.Count);

            // Tahsilatın tanıma bağı da sahiplik kapsamlıdır ve tablo
            // kurulduktan sonra eklenir.
            var link = Assert.Single(up.OfType<AddForeignKeyOperation>());
            Assert.Equal("PosSettlements", link.Table);
            Assert.Equal(["UserId", "PosDefinitionId"], link.Columns);
            Assert.Equal("PosDefinitions", link.PrincipalTable);
            Assert.True(up.IndexOf(link) > up.IndexOf(table));

            // Hiçbir şey silinmez, hiçbir veri taşınmaz.
            Assert.Empty(up.OfType<DropColumnOperation>());
            Assert.Empty(up.OfType<DropTableOperation>());
            Assert.Empty(up.OfType<SqlOperation>());
        }
    }

    /// <summary>
    /// Ana POS işareti dolu olabilecek bir tabloya eklenir: önce nullable,
    /// sonra backfill, en son zorunlu. Kalıcı bir DEFAULT bırakılmaz ve
    /// sunucu kimseye ana POS atamaz ("seçilmedi" bilinen değerdir).
    /// </summary>
    [Fact]
    public void AddPosDefinitionDefault_BackfillsBeforeRequiringAndLeavesNoDefault()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddPosDefinitionDefault", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.Equal(3, up.Count);

            var column = Assert.IsType<AddColumnOperation>(up[0]);
            Assert.Equal("PosDefinitions", column.Table);
            Assert.Equal("IsDefault", column.Name);
            Assert.True(column.IsNullable);
            Assert.Null(column.DefaultValue);
            Assert.Null(column.DefaultValueSql);

            var backfill = Assert.IsType<SqlOperation>(up[1]);
            Assert.Contains("[IsDefault] = 0", backfill.Sql, StringComparison.Ordinal);

            var required = Assert.IsType<AlterColumnOperation>(up[2]);
            Assert.Equal("IsDefault", required.Name);
            Assert.False(required.IsNullable);
            Assert.Null(required.DefaultValue);
            Assert.Null(required.DefaultValueSql);
        }
    }

    /// <summary>
    /// KDV ve indirilebilirlik kalkıyor (ADR 0018): veri kaybettiren bir adım,
    /// kullanıcı kararıyla. Kısıtlar kolonlardan önce düşer; geri dönüşte
    /// kolonlar kısıtlardan önce, nullable ve varsayılansız geri gelir.
    /// Başka hiçbir şeye dokunulmaz.
    /// </summary>
    [Fact]
    public void RemoveVatAndTaxDeductibility_DropsChecksBeforeColumnsAndTouchesNothingElse()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_RemoveVatAndTaxDeductibility", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.All(up, operation => Assert.True(
                operation is DropCheckConstraintOperation or DropColumnOperation));

            var dropped = up.OfType<DropColumnOperation>()
                .Select(operation => $"{operation.Table}.{operation.Name}")
                .OrderBy(name => name, StringComparer.Ordinal)
                .ToArray();
            Assert.Equal(
                [
                    "BudgetTransactions.IsTaxDeductible",
                    "BudgetTransactions.VatAmount",
                    "BudgetTransactions.VatRate",
                    "Categories.DefaultIsTaxDeductible",
                    "CounterpartyCharges.IsTaxDeductible",
                    "CounterpartyCharges.VatAmount",
                    "CounterpartyCharges.VatRate",
                    "CreditCardCharges.IsTaxDeductible",
                    "CreditCardCharges.VatAmount",
                    "CreditCardCharges.VatRate",
                    "Obligations.IsTaxDeductible",
                    "Obligations.VatAmount",
                    "Obligations.VatRate",
                    "PosSettlements.VatAmount",
                    "PosSettlements.VatRate",
                ],
                dropped);
            Assert.True(
                up.FindLastIndex(operation => operation is DropCheckConstraintOperation) <
                up.FindIndex(operation => operation is DropColumnOperation));

            var down = migration.Migration.DownOperations.ToList();
            Assert.True(
                down.FindLastIndex(operation => operation is AddColumnOperation) <
                down.FindIndex(operation => operation is AddCheckConstraintOperation));
            Assert.All(down.OfType<AddColumnOperation>(), column =>
            {
                Assert.True(column.IsNullable);
                Assert.Null(column.DefaultValue);
                Assert.Null(column.DefaultValueSql);
            });
        }
    }

    /// <summary>
    /// Vergi planı (ADR 0018): eski kısıtlar düşer, kolonlar eklenir ve gevşer,
    /// backfill çalışır, yeni kısıtlar en son eklenir. Geçmişi bilinmeyen her yeni
    /// kolon nullable'dır; <c>IsTax</c> dolduruluncaya kadar nullable kalır ve
    /// hiçbir kolon kalıcı bir DEFAULT bırakmaz. Hiçbir kolon düşmez.
    /// </summary>
    [Fact]
    public void AddTaxPlans_LoosensBeforeItConstrainsAndLosesNothing()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddTaxPlans", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.DoesNotContain(up, operation => operation is DropColumnOperation or DropTableOperation);

            var lastDrop = up.FindLastIndex(operation => operation is DropCheckConstraintOperation);
            var firstAdd = up.FindIndex(operation => operation is AddCheckConstraintOperation);
            var backfill = up.FindIndex(operation => operation is SqlOperation);
            var lastColumnChange = up.FindLastIndex(operation =>
                operation is AddColumnOperation or AlterColumnOperation);
            Assert.True(lastDrop < up.FindIndex(operation => operation is AddColumnOperation or AlterColumnOperation));
            Assert.True(backfill > up.FindIndex(operation =>
                operation is AddColumnOperation { Name: "IsTax" }));
            Assert.True(lastColumnChange < firstAdd);
            Assert.True(backfill < firstAdd);

            Assert.All(up.OfType<AddColumnOperation>(), column =>
            {
                Assert.True(column.IsNullable);
                Assert.Null(column.DefaultValue);
                Assert.Null(column.DefaultValueSql);
            });

            // Gevşeyen kolonlar: tutar ve kaynak yalnız vergi planında boş olabilir.
            var loosened = up.OfType<AlterColumnOperation>()
                .Where(operation => operation.IsNullable)
                .Select(operation => $"{operation.Table}.{operation.Name}")
                .OrderBy(name => name, StringComparer.Ordinal)
                .ToArray();
            Assert.Equal(
                [
                    "RecurringTransactionOccurrences.Amount",
                    "RecurringTransactionOccurrences.SourceType",
                    "RecurringTransactions.Amount",
                    "RecurringTransactions.SourceType",
                ],
                loosened);

            var tightened = Assert.Single(up.OfType<AlterColumnOperation>(), operation => !operation.IsNullable);
            Assert.Equal("Categories.IsTax", $"{tightened.Table}.{tightened.Name}");
            Assert.Null(tightened.DefaultValue);
        }
    }

    /// <summary>
    /// Yatış (ADR 0019 T5) dolu olabilecek bir tabloya bağlanır: önce yeni tablo
    /// ve kolonlar, sonra mevcut "hesaba geçti" verisinin yatışa taşınması, en
    /// son kısıtlar ve bağ. Kısıtlar backfill'den önce gelseydi geçmiş bir
    /// tahsilatı olan veritabanında yükseltme ilk satırda dururdu. Hiçbir kolon
    /// düşmez ve hiçbir kolon kalıcı bir DEFAULT bırakmaz.
    /// </summary>
    [Fact]
    public void AddPosDeposits_BackfillsBeforeItConstrainsAndLosesNothing()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddPosDeposits", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.DoesNotContain(up, operation => operation is DropColumnOperation or DropTableOperation);

            var table = Assert.Single(up.OfType<CreateTableOperation>());
            Assert.Equal("PosDeposits", table.Name);
            Assert.Equal(0, up.IndexOf(table));
            Assert.All(table.Columns, column =>
            {
                Assert.Null(column.DefaultValue);
                Assert.Null(column.DefaultValueSql);
            });
            // Beklenen tutar kolon değildir: yatan ile kesintinin toplamıdır.
            Assert.DoesNotContain(table.Columns, column => column.Name == "ExpectedAmount");
            // Sahiplik: hesap ve kesinti gideri (UserId, Id) çiftiyle bağlanır.
            Assert.All(
                table.ForeignKeys.Where(key => key.PrincipalTable != "AspNetUsers"),
                key =>
                {
                    Assert.Equal("UserId", key.Columns[0]);
                    Assert.Equal(ReferentialAction.Restrict, key.OnDelete);
                });
            Assert.Contains(table.CheckConstraints, check => check.Name == "CK_PosDeposits_Deduction");

            var columns = up.OfType<AddColumnOperation>().ToArray();
            Assert.Equal(
                ["PosDepositId", "Version"],
                columns.Select(column => column.Name).OrderBy(name => name, StringComparer.Ordinal));
            Assert.All(columns, column =>
            {
                Assert.Equal("PosSettlements", column.Table);
                Assert.Null(column.DefaultValue);
                Assert.Null(column.DefaultValueSql);
            });
            // Hangi yatışla geçtiği yeni bir bilgidir: kolon nullable doğar ve
            // yalnız geçmiş tahsilatlarda doldurulur.
            Assert.True(columns.Single(column => column.Name == "PosDepositId").IsNullable);
            Assert.True(columns.Single(column => column.Name == "Version").IsRowVersion);

            var lastColumn = up.FindLastIndex(operation => operation is AddColumnOperation);
            var firstBackfill = up.FindIndex(operation => operation is SqlOperation);
            var lastBackfill = up.FindLastIndex(operation => operation is SqlOperation);
            var firstCheck = up.FindIndex(operation => operation is AddCheckConstraintOperation);
            var link = Assert.Single(up.OfType<AddForeignKeyOperation>());
            Assert.True(lastColumn < firstBackfill);
            Assert.True(lastBackfill < firstCheck);
            Assert.True(lastBackfill < up.IndexOf(link));

            // Eski geçiş kısıtı backfill'den önce düşer, yenisi sonra eklenir.
            var dropped = Assert.Single(up.OfType<DropCheckConstraintOperation>());
            Assert.Equal("CK_PosSettlements_Transfer", dropped.Name);
            Assert.True(up.IndexOf(dropped) < firstBackfill);
            Assert.Equal(
                ["CK_PosSettlements_CancelledNotDeposited", "CK_PosSettlements_Transfer"],
                up.OfType<AddCheckConstraintOperation>()
                    .Select(check => check.Name).OrderBy(name => name, StringComparer.Ordinal));

            // Her geçiş bir yatıştır; iptal edilmiş tahsilat yatışa bağlı kalmaz.
            var backfill = up.OfType<SqlOperation>().Select(operation => operation.Sql).ToArray();
            Assert.Equal(2, backfill.Length);
            Assert.Contains("INSERT INTO [PosDeposits]", backfill[0], StringComparison.Ordinal);
            Assert.Contains("[GrossAmount] - [CommissionAmount]", backfill[0], StringComparison.Ordinal);
            Assert.Contains("[IsCancelled] = 1", backfill[1], StringComparison.Ordinal);

            // Tahsilat yatışa günüyle birlikte bağlanır: geçiş günü yatışın
            // gününden ayrışamaz.
            Assert.Equal("PosSettlements", link.Table);
            Assert.Equal(["UserId", "PosDepositId", "TransferredOn"], link.Columns);
            Assert.Equal("PosDeposits", link.PrincipalTable);
            Assert.NotNull(link.PrincipalColumns);
            Assert.Equal(["UserId", "Id", "DepositDate"], link.PrincipalColumns);
            Assert.Equal(ReferentialAction.Restrict, link.OnDelete);
        }
    }

    /// <summary>
    /// Giriş anı (İşlemler'de gün içi sıra ve "işlem sonrası bakiye") yedi dolu
    /// tabloya eklenir. Eski kayıtların ne zaman girildiği bilinmez: kolon
    /// nullable'dır, varsayılansızdır ve <b>backfill yoktur</b> — bugünün saatini
    /// yazmak bütün geçmişi aynı ana girilmiş gösterirdi.
    /// </summary>
    [Fact]
    public void AddEntryTimestamps_AddsNullableColumnsAndInventsNoHistory()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddEntryTimestamps", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            var columns = up.OfType<AddColumnOperation>().ToArray();
            Assert.Equal(up.Count, columns.Length);
            Assert.Equal(
                [
                    "BudgetTransactions",
                    "CounterpartyCharges",
                    "CounterpartyPayments",
                    "CreditCardCharges",
                    "CreditCardPayments",
                    "DebtAgreements",
                    "Transfers",
                ],
                columns.Select(column => column.Table).OrderBy(name => name, StringComparer.Ordinal));
            Assert.All(columns, column =>
            {
                Assert.Equal("CreatedAtUtc", column.Name);
                Assert.Equal("datetimeoffset", column.ColumnType);
                Assert.True(column.IsNullable);
                Assert.Null(column.DefaultValue);
                Assert.Null(column.DefaultValueSql);
            });
        }
    }

    /// <summary>
    /// Gün sonu kimliği dolu iki tabloya (gelir ve POS tahsilatı) eklenir.
    /// Eski kayıtlar hiçbir gün sonundan gelmedi: kolon nullable'dır,
    /// varsayılansızdır ve backfill yoktur. Kolonlar bağdan önce eklenir;
    /// hiçbir kolon ya da tablo düşmez. Yeni tablo tutar taşımaz
    /// (ADR 0019 İ3).
    /// </summary>
    [Fact]
    public void AddDayCloses_LinksExistingTablesWithNullableColumnsAndCarriesNoAmount()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddDayCloses", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.DoesNotContain(up, operation => operation is DropColumnOperation or DropTableOperation);

            var columns = up.OfType<AddColumnOperation>().ToArray();
            Assert.Equal(
                ["BudgetTransactions", "PosSettlements"],
                columns.Select(column => column.Table).OrderBy(name => name, StringComparer.Ordinal));
            Assert.All(columns, column =>
            {
                Assert.Equal("DayCloseId", column.Name);
                Assert.True(column.IsNullable);
                Assert.Null(column.DefaultValue);
                Assert.Null(column.DefaultValueSql);
            });

            var table = Assert.Single(up.OfType<CreateTableOperation>());
            Assert.Equal("DayCloses", table.Name);
            Assert.DoesNotContain(
                table.Columns,
                column => column.ColumnType?.StartsWith("decimal", StringComparison.Ordinal) == true);

            var lastColumn = columns.Max(column => up.IndexOf(column));
            var foreignKeys = up.OfType<AddForeignKeyOperation>().ToArray();
            Assert.Equal(2, foreignKeys.Length);
            Assert.All(foreignKeys, key =>
            {
                Assert.Equal("DayCloses", key.PrincipalTable);
                Assert.True(up.IndexOf(key) > lastColumn);
                Assert.True(up.IndexOf(key) > up.IndexOf(table));
            });
        }
    }

    /// <summary>
    /// Gün sonunun saydığı kayıtların bağı yeni, boş bir tablodur: mevcut
    /// hiçbir tabloya dokunmaz, tutar taşımaz ve bir kaydın iki gün sonunda
    /// sayılmasını tekil indeksle engeller.
    /// </summary>
    [Fact]
    public void AddDayCloseCountedRecords_AddsOnlyALinkTableWithNoAmount()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddDayCloseCountedRecords", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            var table = Assert.Single(up.OfType<CreateTableOperation>());
            Assert.Equal("DayCloseCountedRecords", table.Name);
            Assert.DoesNotContain(
                table.Columns,
                column => column.ColumnType?.StartsWith("decimal", StringComparison.Ordinal) == true);
            Assert.All(up, operation =>
                Assert.True(operation is CreateTableOperation or CreateIndexOperation));
            var unique = Assert.Single(up.OfType<CreateIndexOperation>(), index => index.IsUnique);
            Assert.Equal(["UserId", "Kind", "RecordId"], unique.Columns);
        }
    }

    /// <summary>
    /// Kartla tahsil (ADR 0019 T5): mevcut her POS tahsilatı satıştır ve öyle
    /// kalır. Tür nullable eklenir, satış olarak doldurulur, sonra zorunlu olur;
    /// kalıcı DEFAULT kalmaz. Yeni CHECK'ler kolonlardan ve backfill'den sonra
    /// gelir. Hiçbir kolon düşmez.
    /// </summary>
    [Fact]
    public void AddCardCollections_BackfillsTheKindBeforeItConstrainsAndLosesNothing()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCardCollections", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.Empty(up.OfType<DropColumnOperation>());
            Assert.Empty(up.OfType<DropTableOperation>());

            var kind = Assert.Single(
                up.OfType<AddColumnOperation>(), column => column.Name == "Kind");
            Assert.True(kind.IsNullable);
            Assert.Null(kind.DefaultValue);
            Assert.Null(kind.DefaultValueSql);

            var backfill = Assert.Single(up.OfType<SqlOperation>());
            Assert.Contains("SET [Kind] = 1", backfill.Sql, StringComparison.Ordinal);

            var required = Assert.Single(
                up.OfType<AlterColumnOperation>(), column => column.Name == "Kind");
            Assert.False(required.IsNullable);
            Assert.Null(required.DefaultValue);
            Assert.Null(required.DefaultValueSql);

            Assert.True(up.IndexOf(kind) < up.IndexOf(backfill));
            Assert.True(up.IndexOf(backfill) < up.IndexOf(required));
            var checks = up.OfType<AddCheckConstraintOperation>().ToList();
            Assert.Equal(3, checks.Count);
            Assert.All(checks, check => Assert.True(up.IndexOf(check) > up.IndexOf(required)));

            // Kategori ve kapsam yalnız gevşer; iki bağ kolonu nullable gelir.
            Assert.All(
                up.OfType<AlterColumnOperation>()
                    .Where(column => column.Name is "CategoryId" or "Scope"),
                column => Assert.True(column.IsNullable));
            Assert.All(
                up.OfType<AddColumnOperation>().Where(column => column.Name == "PosSettlementId"),
                column => Assert.True(column.IsNullable));
            Assert.Equal(
                2, up.OfType<AddColumnOperation>().Count(column => column.Name == "PosSettlementId"));
        }
    }

    /// <summary>
    /// Kişi adının anahtarı var olan satırlara eklenir: kolon önce boş
    /// bırakılabilir gelir, doldurulur, eski çakışmalar ayrılır, sonra zorunlu
    /// olur ve teklik en son kurulur. Hiçbir kişi silinmez ya da birleştirilmez.
    /// </summary>
    [Fact]
    public void AddCounterpartyNameKey_BackfillsAndSeparatesBeforeItConstrainsAndLosesNothing()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCounterpartyNameKey", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.Empty(up.OfType<DropColumnOperation>());
            Assert.Empty(up.OfType<DropTableOperation>());

            var key = Assert.Single(up.OfType<AddColumnOperation>());
            Assert.Equal("NameKey", key.Name);
            Assert.True(key.IsNullable);
            Assert.Null(key.DefaultValue);
            Assert.Null(key.DefaultValueSql);
            Assert.Equal("Latin1_General_100_BIN2", key.Collation);

            var sql = up.OfType<SqlOperation>().ToList();
            Assert.Equal(3, sql.Count);
            Assert.DoesNotContain(sql, statement =>
                statement.Sql.Contains("DELETE", StringComparison.OrdinalIgnoreCase));
            var separate = Assert.Single(sql, statement =>
                statement.Sql.Contains("ROW_NUMBER()", StringComparison.Ordinal));

            var required = Assert.Single(up.OfType<AlterColumnOperation>());
            Assert.False(required.IsNullable);
            Assert.Null(required.DefaultValue);

            var unique = Assert.Single(up.OfType<CreateIndexOperation>());
            Assert.True(unique.IsUnique);
            Assert.Equal(["UserId", "NameKey"], unique.Columns);

            Assert.True(up.IndexOf(key) < up.IndexOf(sql[0]));
            Assert.All(sql, statement => Assert.True(up.IndexOf(statement) < up.IndexOf(required)));
            Assert.Equal(sql[^1], separate);
            Assert.True(up.IndexOf(required) < up.IndexOf(unique));
        }
    }

    /// <summary>
    /// Sayımın aktarım bağı boş bırakılabilir gelir ve var olan sayımlara bir
    /// şey uydurulmaz; kolon, onu okuyan kısıttan önce eklenir.
    /// </summary>
    [Fact]
    public void AddCashCountTransferAdjustment_AddsANullableLinkBeforeItsConstraint()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCashCountTransferAdjustment", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.Empty(up.OfType<DropColumnOperation>());
            Assert.Empty(up.OfType<DropTableOperation>());
            Assert.Empty(up.OfType<SqlOperation>());

            var link = Assert.Single(up.OfType<AddColumnOperation>());
            Assert.Equal("AdjustmentTransferId", link.Name);
            Assert.True(link.IsNullable);
            Assert.Null(link.DefaultValue);
            Assert.Null(link.DefaultValueSql);

            var check = Assert.Single(up.OfType<AddCheckConstraintOperation>());
            Assert.Equal("CK_CashCounts_Adjustment", check.Name);
            Assert.Contains("[AdjustmentTransferId] IS NOT NULL", check.Sql, StringComparison.Ordinal);
            Assert.True(up.IndexOf(link) < up.IndexOf(check));

            var key = Assert.Single(up.OfType<AddUniqueConstraintOperation>());
            Assert.Equal("Transfers", key.Table);
            var foreignKey = Assert.Single(up.OfType<AddForeignKeyOperation>());
            Assert.Equal(["UserId", "AdjustmentTransferId"], foreignKey.Columns);
            Assert.Equal(ReferentialAction.Restrict, foreignKey.OnDelete);
            Assert.True(up.IndexOf(key) < up.IndexOf(foreignKey));
        }
    }

    /// <summary>
    /// Hesap, kart, kategori ve POS adının anahtarı var olan satırlara
    /// eklenir: dört kolon önce boş bırakılabilir gelir, beş tablo doldurulur
    /// ve eski çakışmalar ayrılır, sonra kolonlar zorunlu olur ve teklik en
    /// son kurulur. Hiçbir kayıt silinmez ya da birleştirilmez.
    /// </summary>
    [Fact]
    public void AddNameKeys_BackfillsAndSeparatesBeforeItConstrainsAndLosesNothing()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddNameKeys", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.Empty(up.OfType<DropColumnOperation>());
            Assert.Empty(up.OfType<DropTableOperation>());

            var keys = up.OfType<AddColumnOperation>().ToList();
            Assert.Equal(
                ["Accounts", "Categories", "CreditCards", "PosDefinitions"],
                keys.Select(key => key.Table).Order(StringComparer.Ordinal));
            Assert.All(keys, key =>
            {
                Assert.Equal("NameKey", key.Name);
                Assert.True(key.IsNullable);
                Assert.Null(key.DefaultValue);
                Assert.Null(key.DefaultValueSql);
                Assert.Equal("Latin1_General_100_BIN2", key.Collation);
            });

            // Beş tablo: her biri için bir doldurma ve bir ayırma.
            var sql = up.OfType<SqlOperation>().ToList();
            Assert.Equal(10, sql.Count);
            Assert.DoesNotContain(sql, statement =>
                statement.Sql.Contains("DELETE", StringComparison.OrdinalIgnoreCase));
            Assert.Equal(5, sql.Count(statement =>
                statement.Sql.Contains("ROW_NUMBER()", StringComparison.Ordinal)));
            foreach (var table in new[]
                     {
                         "Accounts", "Categories", "CreditCards", "PosDefinitions", "Counterparties"
                     })
            {
                Assert.Equal(2, sql.Count(statement =>
                    statement.Sql.Contains($"[{table}]", StringComparison.Ordinal)));
            }

            // Kategoride teklik türle birliktedir; ayırma da öyle.
            Assert.Single(sql, statement =>
                statement.Sql.Contains("[Categories]", StringComparison.Ordinal) &&
                statement.Sql.Contains("PARTITION BY [UserId], [Type], [NameKey]", StringComparison.Ordinal));

            var required = up.OfType<AlterColumnOperation>().ToList();
            Assert.Equal(4, required.Count);
            Assert.All(required, column =>
            {
                Assert.False(column.IsNullable);
                Assert.Null(column.DefaultValue);
            });

            var unique = up.OfType<CreateIndexOperation>().ToList();
            Assert.Equal(5, unique.Count);
            Assert.All(unique, index =>
            {
                Assert.True(index.IsUnique);
                Assert.Equal("NameKey", index.Columns[^1]);
            });
            Assert.Equal(
                ["UserId", "Type", "NameKey"],
                Assert.Single(unique, index => index.Table == "Categories").Columns);

            // Sıra: kolonlar, doldurma ve ayırma, zorunluluk, teklik.
            Assert.All(keys, key => Assert.All(sql, statement =>
                Assert.True(up.IndexOf(key) < up.IndexOf(statement))));
            Assert.All(sql, statement => Assert.All(required, column =>
                Assert.True(up.IndexOf(statement) < up.IndexOf(column))));
            Assert.All(required, column => Assert.All(unique, index =>
                Assert.True(up.IndexOf(column) < up.IndexOf(index))));

            // Kişilerin eski tekliği yeniden hesaplamadan önce düşer; ad
            // kolonundaki üç eski teklik, yenisi kurulmadan önce.
            var dropped = up.OfType<DropIndexOperation>().ToList();
            Assert.Equal(4, dropped.Count);
            var people = Assert.Single(dropped, index => index.Table == "Counterparties");
            Assert.All(sql, statement => Assert.True(up.IndexOf(people) < up.IndexOf(statement)));
            Assert.All(dropped, index => Assert.All(unique, created =>
                Assert.True(up.IndexOf(index) < up.IndexOf(created))));
        }
    }

    /// <summary>
    /// Gün sonunun ortak tutarı yeni ve boş bir tabloda başlar; sayılan
    /// kayıtların tür kısıtı yalnız genişler (iki yeni tür), var olan satırlar
    /// ona uyar. Hiçbir kolon ya da satır silinmez ve doldurma gerekmez.
    /// </summary>
    [Fact]
    public void AddDayCloseOverlaps_OnlyAddsAnEmptyTableAndWidensTheKindConstraint()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddDayCloseOverlaps", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.Empty(up.OfType<DropColumnOperation>());
            Assert.Empty(up.OfType<DropTableOperation>());
            Assert.Empty(up.OfType<AddColumnOperation>());
            Assert.Empty(up.OfType<SqlOperation>());

            var table = Assert.Single(up.OfType<CreateTableOperation>());
            Assert.Equal("DayCloseCountedOverlaps", table.Name);
            Assert.Equal(["DayCloseId", "GroupId"], table.PrimaryKey!.Columns);
            var amount = Assert.Single(table.Columns, column => column.Name == "Amount");
            Assert.Equal("decimal(19,4)", amount.ColumnType);
            Assert.False(amount.IsNullable);
            Assert.Equal("[Amount] > 0", Assert.Single(table.CheckConstraints).Sql);
            // Sahiplik gün sonunun bileşik anahtarıyla kurulur.
            var owner = Assert.Single(table.ForeignKeys);
            Assert.Equal(("DayCloses", ReferentialAction.Restrict), (owner.PrincipalTable, owner.OnDelete));
            Assert.Equal(["UserId", "DayCloseId"], owner.Columns);

            // Tür kısıtı düşer ve altı türle yeniden kurulur.
            var dropped = Assert.Single(up.OfType<DropCheckConstraintOperation>());
            var widened = Assert.Single(up.OfType<AddCheckConstraintOperation>());
            Assert.Equal("CK_DayCloseCountedRecords_Kind", dropped.Name);
            Assert.Equal(
                ("CK_DayCloseCountedRecords_Kind", "[Kind] IN (1, 2, 3, 4, 5, 6)"),
                (widened.Name, widened.Sql));
            Assert.True(up.IndexOf(dropped) < up.IndexOf(widened));
        }
    }

    /// <summary>
    /// Devreden bakiye önce boş eklenir, eski kişiler sıfırla doldurulur, sonra
    /// zorunlu olur ve kısıt en son gelir; DEFAULT kalmaz. İndirim boş bir
    /// tablodur. Geri dönüş, eski şemaya sığmayan veri varsa durur.
    /// </summary>
    [Fact]
    public void AddCounterpartyDiscountsAndOpeningBalances_BackfillsBeforeItConstrainsAndLosesNothing()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCounterpartyDiscountsAndOpeningBalances", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            Assert.Empty(up.OfType<DropColumnOperation>());
            Assert.Empty(up.OfType<DropTableOperation>());

            var added = up.OfType<AddColumnOperation>().ToArray();
            Assert.Equal(["OpeningPayable", "OpeningReceivable"], added.Select(column => column.Name).Order());
            Assert.All(added, column => Assert.True(column.IsNullable));
            Assert.All(added, column => Assert.Null(column.DefaultValue));
            var backfill = Assert.Single(up.OfType<SqlOperation>());
            var required = up.OfType<AlterColumnOperation>().ToArray();
            Assert.Equal(2, required.Length);
            Assert.All(required, column => Assert.False(column.IsNullable));
            var check = Assert.Single(up.OfType<AddCheckConstraintOperation>());
            Assert.Equal("CK_Counterparties_OpeningBalance", check.Name);
            Assert.True(added.Max(up.IndexOf) < up.IndexOf(backfill));
            Assert.True(up.IndexOf(backfill) < required.Min(up.IndexOf));
            Assert.True(required.Max(up.IndexOf) < up.IndexOf(check));

            var table = Assert.Single(up.OfType<CreateTableOperation>());
            Assert.Equal("CounterpartyChargeDiscounts", table.Name);
            Assert.Equal(
                ["Counterparties", "CounterpartyCharges"],
                table.ForeignKeys.Select(key => key.PrincipalTable).Order(StringComparer.Ordinal));
            Assert.All(table.ForeignKeys, key => Assert.Equal(ReferentialAction.Restrict, key.OnDelete));

            var down = migration.Migration.DownOperations.ToList();
            var guard = Assert.IsType<SqlOperation>(down[0]);
            Assert.Contains("THROW 50022", guard.Sql, StringComparison.Ordinal);
        }
    }

    /// <summary>
    /// Yalnız veri: e-postadan kullanıcı adı yazar, şemaya dokunmaz. Kolon ve
    /// benzersiz dizin InitialCreate'ten beri vardır. Geri dönüş de yalnız
    /// veridir.
    /// </summary>
    [Fact]
    public void BackfillUsernamesFromEmail_OnlyWritesData()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_BackfillUsernamesFromEmail", StringComparison.Ordinal));
        using (context)
        {
            var up = Assert.Single(migration.Migration.UpOperations);
            var backfill = Assert.IsType<SqlOperation>(up);
            Assert.Contains("[NormalizedUserName] = UPPER(@Candidate)", backfill.Sql, StringComparison.Ordinal);
            Assert.Contains("WHERE [UserName] LIKE N'%@%'", backfill.Sql, StringComparison.Ordinal);

            var down = Assert.Single(migration.Migration.DownOperations);
            Assert.IsType<SqlOperation>(down);
        }
    }

    /// <summary>
    /// Kişinin türü bu ayrımdan önce bilinmiyordu: kolon nullable eklenir ve
    /// uydurulmaz (backfill yok). Borç para tablosu yenidir ve boştur. Kişinin
    /// CHECK'i kolondan sonra gelir; hiçbir adım veri silmez.
    /// </summary>
    [Fact]
    public void AddCounterpartyScopeAndLoans_AddsANullableKindAndAnEmptyTable()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCounterpartyScopeAndLoans", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations;
            var scope = Assert.Single(up.OfType<AddColumnOperation>());
            Assert.Equal("Counterparties", scope.Table);
            Assert.Equal("Scope", scope.Name);
            Assert.True(scope.IsNullable);
            Assert.Null(scope.DefaultValue);
            Assert.Null(scope.DefaultValueSql);
            Assert.Empty(up.OfType<SqlOperation>());
            Assert.Empty(up.OfType<DropColumnOperation>());
            Assert.Empty(up.OfType<DropTableOperation>());

            var table = Assert.Single(up.OfType<CreateTableOperation>());
            Assert.Equal("CounterpartyLoans", table.Name);
            Assert.DoesNotContain(table.Columns, column => column.Name == "Kind");

            var check = Assert.Single(up.OfType<AddCheckConstraintOperation>());
            Assert.Equal("CK_Counterparties_Scope", check.Name);
            Assert.True(IndexOf(up, scope) < IndexOf(up, check));

            // Geri dönüş borç parayı ya da kişinin türünü sessizce silmez.
            var guard = Assert.IsType<SqlOperation>(migration.Migration.DownOperations[0]);
            Assert.Contains("THROW 50023", guard.Sql, StringComparison.Ordinal);
        }

        static int IndexOf(IReadOnlyList<MigrationOperation> operations, MigrationOperation operation) =>
            operations.ToList().IndexOf(operation);
    }

    /// <summary>
    /// Bağ yenidir; eski tahsilatın hangi satışla yazıldığı bilinmiyor: kolon
    /// nullable eklenir ve doldurulmaz. Geri dönüş bağ varsa durur.
    /// </summary>
    [Fact]
    public void AddCounterpartyPaidNow_AddsANullableLinkWithoutBackfill()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCounterpartyPaidNow", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations;
            var link = Assert.Single(up.OfType<AddColumnOperation>());
            Assert.Equal("CounterpartyPayments", link.Table);
            Assert.Equal("PaidWithChargeId", link.Name);
            Assert.True(link.IsNullable);
            Assert.Null(link.DefaultValue);
            Assert.Empty(up.OfType<SqlOperation>());
            Assert.Single(up.OfType<AddForeignKeyOperation>());

            var guard = Assert.IsType<SqlOperation>(migration.Migration.DownOperations[0]);
            Assert.Contains("THROW 50024", guard.Sql, StringComparison.Ordinal);
        }
    }

    /// <summary>
    /// Kişiye kartla ödeme: hesap kolonu boş olabilir hâle gelir, kart kolonu
    /// eklenir, "tam olarak biri" CHECK'i iki kolondan sonra gelir (var olan
    /// her ödemenin hesabı dolu, CHECK geçer). Geri dönüş kartla ödeme varsa
    /// durur ve hesap kolonuna uydurma varsayılan yazmaz.
    /// </summary>
    [Fact]
    public void AddCounterpartyCardPayments_RelaxesTheAccountBeforeItConstrains()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCounterpartyCardPayments", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations;
            var account = Assert.Single(up.OfType<AlterColumnOperation>());
            Assert.Equal("AccountId", account.Name);
            Assert.True(account.IsNullable);
            var card = Assert.Single(up.OfType<AddColumnOperation>());
            Assert.Equal("CreditCardId", card.Name);
            Assert.True(card.IsNullable);
            var check = Assert.Single(up.OfType<AddCheckConstraintOperation>());
            Assert.Equal("CK_CounterpartyPayments_Source", check.Name);
            var operations = up.ToList();
            Assert.True(operations.IndexOf(account) < operations.IndexOf(check));
            Assert.True(operations.IndexOf(card) < operations.IndexOf(check));

            var down = migration.Migration.DownOperations;
            var guard = Assert.IsType<SqlOperation>(down[0]);
            Assert.Contains("THROW 50025", guard.Sql, StringComparison.Ordinal);
            Assert.Null(Assert.Single(down.OfType<AlterColumnOperation>()).DefaultValue);
        }
    }

    /// <summary>
    /// Vazgeçme tablosu yeni ve boştur; indirimin ödeme bağı nullable eklenir
    /// ve doldurulmaz (eski indirim hiçbir ödemeyle yazılmadı). Geri dönüş
    /// veri varsa durur.
    /// </summary>
    [Fact]
    public void AddCounterpartyWriteOffsAndRemainderDiscounts_AddsAnEmptyTableAndANullableLink()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCounterpartyWriteOffsAndRemainderDiscounts", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations;
            var link = Assert.Single(up.OfType<AddColumnOperation>());
            Assert.Equal("CounterpartyChargeDiscounts", link.Table);
            Assert.Equal("PaymentId", link.Name);
            Assert.True(link.IsNullable);
            Assert.Null(link.DefaultValue);
            Assert.Equal("CounterpartyWriteOffs", Assert.Single(up.OfType<CreateTableOperation>()).Name);
            Assert.Empty(up.OfType<SqlOperation>());

            var guard = Assert.IsType<SqlOperation>(migration.Migration.DownOperations[0]);
            Assert.Contains("THROW 50026", guard.Sql, StringComparison.Ordinal);
        }
    }

    /// <summary>
    /// Abonelik ve deneme bilgisi, silinme anı yenidir: eski plan için
    /// bilinmez, kolonlar nullable eklenir ve doldurulmaz. CHECK'ler
    /// kolonlardan sonra gelir. Geri dönüş silinmiş ya da abonelik bilgisi
    /// taşıyan plan varsa durur.
    /// </summary>
    [Fact]
    public void AddSubscriptionsAndPlanRetirement_AddsNullableColumnsBeforeTheirChecks()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddSubscriptionsAndPlanRetirement", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            var columns = up.OfType<AddColumnOperation>().ToList();
            Assert.Equal(
                ["DeletedAtUtc", "ServiceKey", "TrialEndsOn", "TrialIntent", "TrialReminderDays"],
                columns.Select(column => column.Name).Order(StringComparer.Ordinal).ToArray());
            Assert.All(columns, column =>
            {
                Assert.Equal("RecurringTransactions", column.Table);
                Assert.True(column.IsNullable);
                Assert.Null(column.DefaultValue);
            });
            Assert.Empty(up.OfType<SqlOperation>());

            var lastColumn = columns.Max(column => up.IndexOf(column));
            Assert.All(up.OfType<AddCheckConstraintOperation>(), check =>
                Assert.True(lastColumn < up.IndexOf(check), check.Name));

            var guard = Assert.IsType<SqlOperation>(migration.Migration.DownOperations[0]);
            Assert.Contains("THROW 50027", guard.Sql, StringComparison.Ordinal);
        }
    }

    /// <summary>
    /// Varsayılan setin eski "Abonelikler" kategorisi abonelik rolünü alır;
    /// rolü olan kullanıcıya dokunulmaz, yalnız gider kategorisi seçilir.
    /// </summary>
    [Fact]
    public void AdoptSubscriptionCategories_OnlyAdoptsAnUnroledExpenseCategory()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AdoptSubscriptionCategories", StringComparison.Ordinal));
        using (context)
        {
            var sql = Assert.IsType<SqlOperation>(Assert.Single(migration.Migration.UpOperations)).Sql;
            Assert.Contains("[Type] = 2 AND c.[Role] IS NULL", sql, StringComparison.Ordinal);
            Assert.Contains("o.[Role] = 5", sql, StringComparison.Ordinal);
            Assert.Contains("[Rank] = 1", sql, StringComparison.Ordinal);
        }
    }

    /// <summary>
    /// İki yıldız kolonu önce boş olabilir eklenir, mevcut planlar yıldızsız
    /// doldurulur, sonra zorunlu yapılır; kalıcı DEFAULT bırakılmaz.
    /// </summary>
    [Fact]
    public void AddRecurringStars_BackfillsBeforeMakingTheColumnsRequired()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddRecurringStars", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            string[] columns = ["IsStarredInRecurring", "IsStarredInSubscriptions"];
            for (var i = 0; i < 2; i++)
            {
                var add = Assert.IsType<AddColumnOperation>(up[i]);
                Assert.Equal(columns[i], add.Name);
                Assert.True(add.IsNullable);
                Assert.Null(add.DefaultValue);
                var alter = Assert.IsType<AlterColumnOperation>(up[3 + i]);
                Assert.Equal(columns[i], alter.Name);
                Assert.False(alter.IsNullable);
                Assert.Null(alter.DefaultValue);
            }

            var sql = Assert.IsType<SqlOperation>(up[2]).Sql;
            Assert.Contains("[IsStarredInRecurring] = 0", sql, StringComparison.Ordinal);
            Assert.Contains("[IsStarredInSubscriptions] = 0", sql, StringComparison.Ordinal);
        }
    }

    /// <summary>
    /// Kredi işareti, açılış masrafı ve avans işareti eski kayıtta bilinmez:
    /// dört kolon da boş olabilir ve varsayılansız eklenir (geçmiş uydurulmaz),
    /// kısıtlar kolonlardan sonra gelir; işaretli kayıt varken geri dönüş durur.
    /// </summary>
    [Fact]
    public void AddCreditAndAdvanceMarks_AddsNullableColumnsBeforeConstraints()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCreditAndAdvanceMarks", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            var columns = up.OfType<AddColumnOperation>().ToList();
            Assert.Equal(
                ["IsAdvance", "IsCredit", "OpeningFee", "OpeningFeeCategoryId"],
                columns.Select(column => column.Name).Order(StringComparer.Ordinal).ToArray());
            Assert.All(columns, column =>
            {
                Assert.True(column.IsNullable, column.Name);
                Assert.Null(column.DefaultValue);
            });
            Assert.Empty(up.OfType<SqlOperation>());

            var lastColumn = columns.Max(column => up.IndexOf(column));
            Assert.All(up.OfType<AddCheckConstraintOperation>(), check =>
                Assert.True(lastColumn < up.IndexOf(check), check.Name));
            Assert.All(up.OfType<AddForeignKeyOperation>(), key =>
                Assert.True(lastColumn < up.IndexOf(key), key.Name));

            var guard = Assert.IsType<SqlOperation>(migration.Migration.DownOperations[0]);
            Assert.Contains("THROW 50028", guard.Sql, StringComparison.Ordinal);
        }
    }

    /// <summary>
    /// Kasa işareti önce boş olabilir eklenir, var olan hesaplar işaretsiz
    /// doldurulur, sonra zorunlu yapılır (kalıcı DEFAULT yok); kısıt ve tekil
    /// indeks kolondan sonra gelir. POS'un bankası boş kalır (uydurulmaz).
    /// İşaretli kasa ya da bankası olan POS varken geri dönüş durur.
    /// </summary>
    [Fact]
    public void AddCashRegisterAndPosBank_BackfillsTheMarkBeforeItsGuards()
    {
        var migration = LoadMigrations(out var context).Single(entry =>
            entry.Id.EndsWith("_AddCashRegisterAndPosBank", StringComparison.Ordinal));
        using (context)
        {
            var up = migration.Migration.UpOperations.ToList();
            var columns = up.OfType<AddColumnOperation>().ToList();
            Assert.Equal(
                ["BankKey", "IsCashRegister"],
                columns.Select(column => column.Name).Order(StringComparer.Ordinal).ToArray());
            Assert.All(columns, column =>
            {
                Assert.True(column.IsNullable, column.Name);
                Assert.Null(column.DefaultValue);
            });

            var mark = columns.Single(column => column.Name == "IsCashRegister");
            var backfill = Assert.Single(up.OfType<SqlOperation>());
            Assert.Contains("[IsCashRegister] = 0", backfill.Sql, StringComparison.Ordinal);
            var required = Assert.Single(up.OfType<AlterColumnOperation>());
            Assert.Equal("IsCashRegister", required.Name);
            Assert.False(required.IsNullable);
            Assert.Null(required.DefaultValue);
            Assert.True(up.IndexOf(mark) < up.IndexOf(backfill));
            Assert.True(up.IndexOf(backfill) < up.IndexOf(required));

            var check = Assert.Single(up.OfType<AddCheckConstraintOperation>());
            Assert.Equal("CK_Accounts_CashRegister", check.Name);
            var index = Assert.Single(up.OfType<CreateIndexOperation>());
            Assert.Equal("UX_Accounts_UserId_CashRegister", index.Name);
            Assert.True(index.IsUnique);
            Assert.Equal("[IsCashRegister] = 1", index.Filter);
            Assert.True(up.IndexOf(required) < up.IndexOf(check));
            Assert.True(up.IndexOf(required) < up.IndexOf(index));

            var guard = Assert.IsType<SqlOperation>(migration.Migration.DownOperations[0]);
            Assert.Contains("THROW 50029", guard.Sql, StringComparison.Ordinal);
        }
    }

    private static IReadOnlyList<MigrationEntry> LoadMigrations(out BusinessFinanceDbContext context)
    {
        var options = new DbContextOptionsBuilder<BusinessFinanceDbContext>()
            .UseSqlServer("Server=(local);Database=ModelOnly;Integrated Security=true")
            .Options;
        context = new BusinessFinanceDbContext(options);
        var migrationsAssembly = context.GetService<IMigrationsAssembly>();
        var providerName = context.Database.ProviderName!;
        return
        [
            .. migrationsAssembly.Migrations.Select(entry => new MigrationEntry(
                entry.Key,
                migrationsAssembly.CreateMigration(entry.Value, providerName)))
        ];
    }

    private sealed record MigrationEntry(string Id, Migration Migration);
}
