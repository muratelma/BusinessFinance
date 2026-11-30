using System.Data;
using Microsoft.EntityFrameworkCore;
using BusinessFinance.Application.Cash;
using BusinessFinance.Application.CashRegister;
using BusinessFinance.Domain;
using BusinessFinance.Infrastructure.Accounts;
using BusinessFinance.Infrastructure.Persistence;
using BusinessFinance.Infrastructure.Pos;

namespace BusinessFinance.Infrastructure.CashRegister;

internal sealed class EfCashRegisterRepository(BusinessFinanceDbContext dbContext)
    : ICashRegisterRepository
{
    public Task<Account?> FindRegisterAsync(
        Guid userId,
        bool track,
        CancellationToken cancellationToken) =>
        (track ? dbContext.Accounts : dbContext.Accounts.AsNoTracking())
            .SingleOrDefaultAsync(
                account => account.UserId == userId && account.IsCashRegister,
                cancellationToken);

    public async Task<IReadOnlyList<CashRegisterCandidateDto>> ListCandidatesAsync(
        Guid userId,
        CancellationToken cancellationToken)
    {
        var accounts = await dbContext.Accounts.AsNoTracking()
            .Where(account => account.UserId == userId &&
                              account.IsActive &&
                              account.Type == AccountType.Cash &&
                              account.DefaultScope != TransactionScope.Personal)
            .OrderBy(account => account.Name)
            .ToArrayAsync(cancellationToken);
        if (accounts.Length == 0)
        {
            return [];
        }

        // Bakiye hareketlerin tek listesinden, tek gruplanmış sorguyla.
        var movements = await AccountMovements.SumByAccountAsync(
            dbContext, userId, asOfDate: null, cancellationToken);
        return accounts
            .Select(account => new CashRegisterCandidateDto(
                account.Id,
                account.Name,
                account.OpeningBalance + movements.GetValueOrDefault(account.Id),
                account.DefaultScope))
            .ToArray();
    }

    public async Task<IReadOnlyDictionary<DateOnly, decimal>> ReadClosingBalancesAsync(
        Guid accountId,
        Guid userId,
        DateOnly from,
        DateOnly to,
        CancellationToken cancellationToken)
    {
        var openingBalance = await dbContext.Accounts.AsNoTracking()
            .Where(account => account.Id == accountId && account.UserId == userId)
            .Select(account => account.OpeningBalance)
            .SingleAsync(cancellationToken);
        var movements = AccountMovements.Query(dbContext, userId)
            .Where(movement => movement.AccountId == accountId);
        var before = await movements
            .Where(movement => movement.Date < from)
            .SumAsync(movement => movement.Amount, cancellationToken);
        var byDay = await movements
            .Where(movement => movement.Date >= from && movement.Date <= to)
            .GroupBy(movement => movement.Date)
            .Select(group => new { Date = group.Key, Amount = group.Sum(movement => movement.Amount) })
            .ToDictionaryAsync(row => row.Date, row => row.Amount, cancellationToken);

        var balances = new Dictionary<DateOnly, decimal>();
        var running = openingBalance + before;
        for (var day = from; day <= to; day = day.AddDays(1))
        {
            running += byDay.GetValueOrDefault(day);
            balances[day] = running;
        }

        return balances;
    }

    public async Task<CashRegisterInTransitDto> ReadInTransitAsync(
        Guid userId,
        DateOnly today,
        CancellationToken cancellationToken)
    {
        // Yoldaki para (ADR 0019 İ5): hesaba geçmemiş, iptal edilmemiş
        // tahsilatlar; satış da kartla tahsil de.
        var rows = await (
            from settlement in dbContext.PosSettlements.AsNoTracking()
            join account in dbContext.Accounts.AsNoTracking()
                on new { settlement.UserId, Id = settlement.AccountId }
                equals new { account.UserId, account.Id }
            join definition in dbContext.PosDefinitions.AsNoTracking()
                on new { settlement.UserId, Id = settlement.PosDefinitionId }
                equals new { definition.UserId, Id = (Guid?)definition.Id }
                into definitions
            from definition in definitions.DefaultIfEmpty()
            join payer in CardCollectionPayers.Query(dbContext, userId)
                on settlement.Id equals payer.SettlementId
                into payers
            from payer in payers.DefaultIfEmpty()
            where settlement.UserId == userId &&
                  !settlement.IsCancelled &&
                  settlement.TransferredOn == null
            orderby settlement.ExpectedTransferDate, settlement.SettlementDate, settlement.CreatedAtUtc
            select new
            {
                settlement.Id,
                settlement.Kind,
                settlement.PosDefinitionId,
                PosName = definition == null ? null : definition.Name,
                BankKey = definition == null ? null : definition.BankKey,
                CounterpartyName = payer == null ? null : payer.Name,
                AccountName = account.Name,
                settlement.SettlementDate,
                settlement.ExpectedTransferDate,
                NetAmount = settlement.GrossAmount.Amount - settlement.CommissionAmount,
                settlement.DayCloseId,
            })
            .ToArrayAsync(cancellationToken);

        var lastDeposit = await (
            from deposit in dbContext.PosDeposits.AsNoTracking()
            join account in dbContext.Accounts.AsNoTracking()
                on new { deposit.UserId, Id = deposit.AccountId }
                equals new { account.UserId, account.Id }
            where deposit.UserId == userId && !deposit.IsCancelled
            orderby deposit.DepositDate descending, deposit.CreatedAtUtc descending
            select new CashRegisterDepositDto(
                deposit.Id,
                deposit.DepositDate,
                deposit.DepositedAmount.Amount,
                account.Name))
            .FirstOrDefaultAsync(cancellationToken);

        var items = rows
            .Select(row => new CashRegisterInTransitItemDto(
                row.Id,
                row.Kind,
                row.PosDefinitionId,
                row.PosName,
                row.BankKey,
                row.CounterpartyName,
                row.AccountName,
                row.SettlementDate,
                row.ExpectedTransferDate,
                row.ExpectedTransferDate < today,
                row.NetAmount,
                row.DayCloseId))
            .ToArray();
        return new CashRegisterInTransitDto(
            items.Sum(item => item.NetAmount),
            items.Length,
            items,
            lastDeposit);
    }

    public Task<bool> HasAnyDayCloseAsync(Guid userId, CancellationToken cancellationToken) =>
        dbContext.DayCloses.AsNoTracking()
            .AnyAsync(dayClose => dayClose.UserId == userId && !dayClose.IsCancelled, cancellationToken);

    public Task<bool> HasActivePosAsync(Guid userId, CancellationToken cancellationToken) =>
        dbContext.PosDefinitions.AsNoTracking()
            .AnyAsync(definition => definition.UserId == userId && definition.IsActive, cancellationToken);

    public async Task<IReadOnlyList<CashRegisterPosDto>> ListPosAsync(
        Guid userId,
        CancellationToken cancellationToken) =>
        await dbContext.PosDefinitions.AsNoTracking()
            .Where(definition => definition.UserId == userId)
            .Select(definition => new CashRegisterPosDto(
                definition.Id, definition.Name, definition.BankKey))
            .ToArrayAsync(cancellationToken);

    public async Task<IReadOnlySet<Guid>> FindOwnerWithdrawalsAsync(
        Guid userId,
        IReadOnlyCollection<Guid> transactionIds,
        CancellationToken cancellationToken)
    {
        if (transactionIds.Count == 0)
        {
            return new HashSet<Guid>();
        }

        // `Kendime aldım` kategoriyle yazıldığında şahsi bir giderdir ve
        // standart açıklamayı taşır (ConfirmCashCountDifferenceUseCase).
        var ids = transactionIds.ToArray();
        return (await dbContext.Transactions.AsNoTracking()
                .Where(transaction => transaction.UserId == userId &&
                                      ids.Contains(transaction.Id) &&
                                      transaction.Scope == TransactionScope.Personal &&
                                      transaction.Description == CashCountDefaults.OwnerWithdrawalDescription)
                .Select(transaction => transaction.Id)
                .ToArrayAsync(cancellationToken))
            .ToHashSet();
    }

    public async Task RunInTransactionAsync(
        Func<CancellationToken, Task> work,
        CancellationToken cancellationToken)
    {
        await using var transaction = dbContext.Database.IsRelational()
            ? await dbContext.Database.BeginTransactionAsync(
                IsolationLevel.ReadCommitted, cancellationToken)
            : null;
        try
        {
            await work(cancellationToken);
        }
        catch (DbUpdateException)
        {
            // Aynı anda başka bir istek başka bir hesabı kasa yaptı: tekil
            // indeks ikinciyi reddetti.
            dbContext.ChangeTracker.Clear();
            throw new InvalidOperationException("The cash register changed while it was being saved.");
        }

        if (transaction is not null)
        {
            await transaction.CommitAsync(cancellationToken);
        }
    }

    public Task SaveAsync(CancellationToken cancellationToken) =>
        dbContext.SaveChangesAsync(cancellationToken);
}
