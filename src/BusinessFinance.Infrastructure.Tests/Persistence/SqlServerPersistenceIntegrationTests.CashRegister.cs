using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using BusinessFinance.Application.Cash;
using BusinessFinance.Application.CashRegister;
using BusinessFinance.Domain;

namespace BusinessFinance.Infrastructure.Tests.Persistence;

/// <summary>
/// Kasa (Aşama 06.3 Kasa K1), gerçek SQL Server'da: işaretin yükseltme yolu,
/// kullanıcı başına tek kasa ve kasanın okumaları.
/// </summary>
public sealed partial class SqlServerPersistenceIntegrationTests
{
    /// <summary>
    /// Var olan hesaplar yükseltmeden işaretsiz çıkar (geçmiş uydurulmaz),
    /// kolonda kalıcı DEFAULT kalmaz; POS'un bankası boştur.
    /// </summary>
    [SqlServerFact]
    public async Task AddCashRegisterAndPosBank_LeavesExistingAccountsUnmarked()
    {
        await using var database = await SqlTestDatabase.CreateAsync(
            GetConnectionString(), "AddCreditAndAdvanceMarks");
        var user = CreateUser("cash-register-upgrade@example.test");
        await database.SeedUsersAsync(user);
        var accountId = Guid.NewGuid();
        await database.ExecuteAsync(
            "INSERT INTO [Accounts] ([Id], [UserId], [Name], [NameKey], [Type], [Currency], " +
            "[OpeningBalance], [IsActive], [DefaultScope]) " +
            "VALUES ({0}, {1}, N'Kasa', N'kasa', {2}, {3}, 100, 1, NULL)",
            accountId, user.Id, (byte)AccountType.Cash, (byte)CurrencyCode.TRY);

        await database.MigrateToLatestAsync();

        await using var context = database.CreateContext();
        var account = await context.Accounts.AsNoTracking().SingleAsync(item => item.Id == accountId);
        Assert.False(account.IsCashRegister);
        var defaults = await context.Database
            .SqlQueryRaw<int>(
                "SELECT COUNT(*) AS [Value] FROM sys.default_constraints d " +
                "JOIN sys.columns c ON c.object_id = d.parent_object_id AND c.column_id = d.parent_column_id " +
                "WHERE d.parent_object_id = OBJECT_ID(N'[Accounts]') AND c.name = N'IsCashRegister'")
            .SingleAsync();
        Assert.Equal(0, defaults);
    }

    /// <summary>
    /// SQL kullanıcı başına ikinci kasayı ve nakit olmayan kasayı reddeder;
    /// kasa değiştirmek tek işlemde (önce eskisi kalkar) geçer. Kasanın
    /// okumaları SQL'e çevrilir: günlerin kapanış bakiyesi, adaylar, yoldaki
    /// para (POS'un bankasıyla) ve <c>Kendime aldım</c> kayıtları.
    /// </summary>
    [SqlServerFact]
    public async Task CashRegister_SqlKeepsOneTillAndReadsItsDays()
    {
        await using var database = await SqlTestDatabase.CreateAsync(GetConnectionString());
        var owner = CreateUser("cash-register-owner@example.test");
        var neighbour = CreateUser("cash-register-neighbour@example.test");
        await database.SeedUsersAsync(owner, neighbour);
        var day = new DateOnly(2026, 11, 20);
        var now = new DateTimeOffset(2026, 11, 20, 9, 0, 0, TimeSpan.Zero);

        Account till;
        Account drawer;
        Account bank;
        PosDefinition pos;
        Guid withdrawalId;
        Guid saleId;
        await using (var seed = database.CreateContext())
        {
            till = new Account(Guid.NewGuid(), owner.Id, "Kasa", AccountType.Cash, CurrencyCode.TRY, 1000m);
            till.MarkAsCashRegister();
            drawer = new Account(Guid.NewGuid(), owner.Id, "Çekmece", AccountType.Cash, CurrencyCode.TRY, 0m);
            bank = new Account(Guid.NewGuid(), owner.Id, "Banka", AccountType.Bank, CurrencyCode.TRY, 0m);
            var wallet = new Account(
                Guid.NewGuid(), owner.Id, "Cüzdan", AccountType.Cash, CurrencyCode.TRY, 0m,
                TransactionScope.Personal);
            var neighbourTill = new Account(
                Guid.NewGuid(), neighbour.Id, "Kasa", AccountType.Cash, CurrencyCode.TRY, 0m);
            neighbourTill.MarkAsCashRegister();
            var sales = new Category(Guid.NewGuid(), owner.Id, "Satış", CategoryType.Income);
            var costs = new Category(Guid.NewGuid(), owner.Id, "Gider", CategoryType.Expense);
            pos = new PosDefinition(
                Guid.NewGuid(), owner.Id, "Ziraat POS", bank, sales, 0.02m, costs, 1, false, now);
            pos.SetBankKey("ziraat");
            var expense = new BudgetTransaction(
                Guid.NewGuid(), owner.Id, till, costs, new Money(200m, CurrencyCode.TRY),
                TransactionType.Expense, TransactionScope.Business, day.AddDays(-1));
            var sale = new BudgetTransaction(
                Guid.NewGuid(), owner.Id, till, sales, new Money(500m, CurrencyCode.TRY),
                TransactionType.Income, TransactionScope.Business, day);
            var withdrawal = new BudgetTransaction(
                Guid.NewGuid(), owner.Id, till, costs, new Money(50m, CurrencyCode.TRY),
                TransactionType.Expense, TransactionScope.Personal, day,
                CashCountDefaults.OwnerWithdrawalDescription);
            var settlement = new PosSettlement(
                Guid.NewGuid(), owner.Id, bank, sales, new Money(1000m, CurrencyCode.TRY), 20m,
                TransactionScope.Business, day.AddDays(-2), day.AddDays(-1), now, costs, null, pos);
            seed.AddRange(
                till, drawer, bank, wallet, neighbourTill, sales, costs, pos, expense, sale,
                withdrawal, settlement);
            await seed.SaveChangesAsync();
            withdrawalId = withdrawal.Id;
            saleId = sale.Id;
        }

        // Kullanıcı başına tek kasa: ikinci işaret tekil indekse takılır.
        await using (var second = database.CreateContext())
        {
            var other = await second.Accounts.SingleAsync(item => item.Id == drawer.Id);
            other.MarkAsCashRegister();
            await Assert.ThrowsAsync<DbUpdateException>(() => second.SaveChangesAsync());
        }

        // Banka hesabı kasa olamaz: kısıt elle yazılan işareti de reddeder.
        await Assert.ThrowsAsync<SqlException>(() => database.ExecuteAsync(
            "UPDATE [Accounts] SET [IsCashRegister] = 1 WHERE [Id] = {0}", bank.Id));

        await using var provider = CreateServiceProvider(database.ConnectionString);
        await using (var scope = provider.CreateAsyncScope())
        {
            var repository = scope.ServiceProvider.GetRequiredService<ICashRegisterRepository>();

            var balances = await repository.ReadClosingBalancesAsync(
                till.Id, owner.Id, day.AddDays(-2), day, CancellationToken.None);
            Assert.Equal([1000m, 800m, 1250m], balances.OrderBy(pair => pair.Key).Select(pair => pair.Value));

            var candidates = await repository.ListCandidatesAsync(owner.Id, CancellationToken.None);
            Assert.Equal(
                [("Çekmece", 0m), ("Kasa", 1250m)],
                candidates.Select(item => (item.Name, item.Balance)));

            var transit = await repository.ReadInTransitAsync(owner.Id, day, CancellationToken.None);
            var item = Assert.Single(transit.Items);
            Assert.Equal(980m, transit.Total);
            Assert.Equal(("Ziraat POS", "ziraat", "Banka", true), (item.PosName, item.BankKey, item.AccountName, item.IsLate));
            Assert.Null(transit.LastDeposit);

            Assert.Equal(
                [withdrawalId],
                await repository.FindOwnerWithdrawalsAsync(
                    owner.Id, [withdrawalId, saleId], CancellationToken.None));
            Assert.Empty(await repository.FindOwnerWithdrawalsAsync(
                neighbour.Id, [withdrawalId], CancellationToken.None));
            Assert.Equal(
                pos.Id,
                Assert.Single(await repository.ListPosAsync(owner.Id, CancellationToken.None)).Id);
        }

        // Kasa değiştirmek: önce eskisi kalkar, sonra yenisi konur; ikisi tek
        // işlemde (SetCashRegisterUseCase'in yolu).
        await using (var scope = provider.CreateAsyncScope())
        {
            var repository = scope.ServiceProvider.GetRequiredService<ICashRegisterRepository>();
            await using var context = database.CreateContext();
            var accounts = scope.ServiceProvider.GetRequiredService<Application.Accounts.IAccountRepository>();
            var next = (await accounts.FindOwnedByIdAsync(drawer.Id, owner.Id, CancellationToken.None))!;
            await repository.RunInTransactionAsync(
                async token =>
                {
                    var previous = (await repository.FindRegisterAsync(owner.Id, track: true, token))!;
                    previous.ClearCashRegister();
                    await repository.SaveAsync(token);
                    next.MarkAsCashRegister();
                    await repository.SaveAsync(token);
                },
                CancellationToken.None);

            var register = await repository.FindRegisterAsync(owner.Id, track: false, CancellationToken.None);
            Assert.Equal(drawer.Id, register!.Id);
            Assert.Equal(
                1,
                await context.Accounts.CountAsync(account => account.UserId == owner.Id && account.IsCashRegister));
        }
    }
}
