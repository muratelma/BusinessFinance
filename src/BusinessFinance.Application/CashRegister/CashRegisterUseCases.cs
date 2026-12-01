using BusinessFinance.Application.Abstractions.Authentication;
using BusinessFinance.Application.Abstractions.Results;
using BusinessFinance.Application.Accounts;
using BusinessFinance.Application.Cash;
using BusinessFinance.Application.DayCloses;
using BusinessFinance.Application.Profiles;
using BusinessFinance.Domain;

namespace BusinessFinance.Application.CashRegister;

/// <summary>
/// Bir nakit hesabı kasa yapar; önceki kasanın işareti aynı işlemde kalkar
/// (Kasa D1-a, ana POS deseni).
/// </summary>
public sealed class SetCashRegisterUseCase(
    ICurrentUser currentUser,
    IAccountRepository accountRepository,
    ICashRegisterRepository repository)
{
    public async Task<ApplicationResult<CashRegisterAccountDto>> ExecuteAsync(
        Guid accountId,
        CancellationToken cancellationToken = default)
    {
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
        {
            return ApplicationResult<CashRegisterAccountDto>.Failure(
                CashRegisterErrors.AuthenticationRequired);
        }

        var account = await accountRepository.FindOwnedByIdAsync(
            accountId, userId, cancellationToken);
        if (account is null)
        {
            return ApplicationResult<CashRegisterAccountDto>.Failure(
                CashRegisterErrors.NotFound(accountId));
        }

        if (CashRegisterParts.Refusal(account) is ApplicationError refusal)
        {
            return ApplicationResult<CashRegisterAccountDto>.Failure(refusal);
        }

        if (!account.IsCashRegister)
        {
            var marked = await CashRegisterParts.MarkAsync(
                userId, account, repository, add: null, cancellationToken);
            if (!marked)
            {
                return ApplicationResult<CashRegisterAccountDto>.Failure(
                    CashRegisterParts.ConcurrentChange);
            }
        }

        return ApplicationResult<CashRegisterAccountDto>.Success(
            await CashRegisterParts.ToDtoAsync(account, userId, accountRepository, cancellationToken));
    }
}

/// <summary>
/// Hesabın kasa işaretini kaldırır. Kasa sayfası ve gün sonu yeniden sorar;
/// yazılmış kayıtlar değişmez.
/// </summary>
public sealed class ClearCashRegisterUseCase(
    ICurrentUser currentUser,
    IAccountRepository accountRepository,
    ICashRegisterRepository repository)
{
    public async Task<ApplicationResult<bool>> ExecuteAsync(
        Guid accountId,
        CancellationToken cancellationToken = default)
    {
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
        {
            return ApplicationResult<bool>.Failure(CashRegisterErrors.AuthenticationRequired);
        }

        var account = await accountRepository.FindOwnedByIdAsync(
            accountId, userId, cancellationToken);
        if (account is null)
        {
            return ApplicationResult<bool>.Failure(CashRegisterErrors.NotFound(accountId));
        }

        if (account.IsCashRegister)
        {
            account.ClearCashRegister();
            await repository.SaveAsync(cancellationToken);
        }

        return ApplicationResult<bool>.Success(true);
    }
}

/// <summary>
/// Kurulum (KY2): var olan nakit hesabı kasa yapar ya da <c>Kasa</c> adlı
/// nakit hesabı açılış tutarıyla açıp işaretler; tek istek.
/// </summary>
public sealed class SetUpCashRegisterUseCase(
    ICurrentUser currentUser,
    IAccountRepository accountRepository,
    ICashRegisterRepository repository,
    IUserProfileRepository profileRepository,
    SetCashRegisterUseCase setUseCase)
{
    /// <summary>Yeni kasanın adı, kullanıcı başka bir ad vermediyse.</summary>
    public const string DefaultName = "Kasa";

    public async Task<ApplicationResult<CashRegisterAccountDto>> ExecuteAsync(
        SetUpCashRegisterCommand command,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(command);
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
        {
            return ApplicationResult<CashRegisterAccountDto>.Failure(
                CashRegisterErrors.AuthenticationRequired);
        }

        if ((command.AccountId is null) == (command.OpeningBalance is null) ||
            (command.AccountId is not null && command.Name is not null))
        {
            return ApplicationResult<CashRegisterAccountDto>.Failure(
                CashRegisterErrors.InvalidSetup);
        }

        if (command.AccountId is Guid accountId)
        {
            return await setUseCase.ExecuteAsync(accountId, cancellationToken);
        }

        // İşletmesi olan kullanıcıda kasa işletme parasıdır (KY2); olmayanda
        // kapsam görünmez ve hesap etiketsiz kalır.
        var profile = await profileRepository.FindAsync(userId, track: false, cancellationToken);
        Account account;
        try
        {
            account = new Account(
                Guid.NewGuid(),
                userId,
                string.IsNullOrWhiteSpace(command.Name) ? DefaultName : command.Name,
                AccountType.Cash,
                CurrencyCode.TRY,
                command.OpeningBalance!.Value,
                profile?.HasBusiness == true ? TransactionScope.Business : null);
        }
        catch (ArgumentException exception)
        {
            return ApplicationResult<CashRegisterAccountDto>.Failure(
                CashRegisterErrors.Validation(exception.Message));
        }

        if (await accountRepository.ExistsByNameAsync(userId, account.Name, cancellationToken))
        {
            return ApplicationResult<CashRegisterAccountDto>.Failure(
                AccountErrors.DuplicateName(account.Name));
        }

        var marked = await CashRegisterParts.MarkAsync(
            userId, account, repository, accountRepository, cancellationToken);
        if (!marked)
        {
            return ApplicationResult<CashRegisterAccountDto>.Failure(
                CashRegisterParts.ConcurrentChange);
        }

        return ApplicationResult<CashRegisterAccountDto>.Success(new CashRegisterAccountDto(
            account.Id, account.Name, account.OpeningBalance, account.DefaultScope, account.Currency));
    }
}

/// <summary>
/// Kasa sayfasının açılışı: kasada olması gereken, bugünün girdi/çıktısı ve
/// sayımı, son yedi günün eğrisi ve durumları, bugünün gün sonu adımı,
/// bankadan gelecek para (05-PLAN §3.4).
/// </summary>
public sealed class GetCashRegisterOverviewUseCase(
    ICurrentUser currentUser,
    ICashRegisterRepository repository,
    IDayCloseRepository dayCloseRepository,
    ICashCountRepository cashCountRepository,
    GetCashCountTodayUseCase countTodayUseCase,
    TimeProvider timeProvider)
{
    /// <summary>Eğrinin kaç günü gösterdiği; bugün dahil.</summary>
    public const int RecentDayCount = 7;

    /// <param name="day">
    /// Cihazın günü; sayım kartıyla aynı kural: sunucunun gününden en çok bir
    /// gün geride olabilir, değilse sunucunun günü kullanılır.
    /// </param>
    /// <param name="cancellationToken">İptal belirteci.</param>
    public async Task<ApplicationResult<CashRegisterOverviewDto>> ExecuteAsync(
        DateOnly? day = null,
        CancellationToken cancellationToken = default)
    {
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
        {
            return ApplicationResult<CashRegisterOverviewDto>.Failure(
                CashRegisterErrors.AuthenticationRequired);
        }

        var serverToday = LocalDay.Today(timeProvider.GetUtcNow());
        var today = day is DateOnly requested &&
                    requested >= serverToday.AddDays(-1) && requested <= serverToday
            ? requested
            : serverToday;

        var inTransit = await repository.ReadInTransitAsync(userId, serverToday, cancellationToken);
        var hasActivePos = await repository.HasActivePosAsync(userId, cancellationToken);
        var hasAnyDayClose = await repository.HasAnyDayCloseAsync(userId, cancellationToken);
        var from = today.AddDays(-(RecentDayCount - 1));
        var closes = hasAnyDayClose
            ? await dayCloseRepository.ListAsync(userId, from, today, cancellationToken)
            : [];
        var closeTotals = CashRegisterParts.DayCloseTotals(closes, []);
        var todayClose = closeTotals.GetValueOrDefault(today);
        var dayCloseStep = new CashRegisterDayCloseStepDto(
            todayClose is not null,
            todayClose?.CashTotal ?? 0m,
            todayClose?.CardTotal ?? 0m,
            hasAnyDayClose,
            (todayClose?.CashTotal ?? 0m) + (todayClose?.CardTotal ?? 0m),
            closes
                .Where(close => !close.IsCancelled && !close.IsAdditional && close.ClosedOn == today)
                .Select(close => close.ZNumber)
                .FirstOrDefault());

        var register = await repository.FindRegisterAsync(userId, track: false, cancellationToken);
        if (register is null)
        {
            return ApplicationResult<CashRegisterOverviewDto>.Success(new CashRegisterOverviewDto(
                today,
                null,
                await repository.ListCandidatesAsync(userId, cancellationToken),
                null,
                [],
                dayCloseStep,
                inTransit,
                hasActivePos,
                CurrencyCode.TRY));
        }

        var count = await countTodayUseCase.ExecuteAsync(register.Id, today, cancellationToken);
        if (!count.IsSuccess)
        {
            return ApplicationResult<CashRegisterOverviewDto>.Failure(count.Error);
        }

        var balances = await repository.ReadClosingBalancesAsync(
            register.Id, userId, from, today, cancellationToken);
        var counts = await CashRegisterParts.CountsByDayAsync(
            userId, register.Id, from, today, cashCountRepository, repository, cancellationToken);
        var recentDays = Enumerable.Range(0, RecentDayCount)
            .Select(offset => from.AddDays(offset))
            .Select(date => new CashRegisterRecentDayDto(
                date,
                balances.GetValueOrDefault(date),
                closeTotals.ContainsKey(date),
                counts.GetValueOrDefault(date)))
            .ToArray();

        return ApplicationResult<CashRegisterOverviewDto>.Success(new CashRegisterOverviewDto(
            today,
            new CashRegisterAccountDto(
                register.Id,
                register.Name,
                count.Value.ExpectedBalance,
                register.DefaultScope,
                register.Currency),
            [],
            count.Value,
            recentDays,
            dayCloseStep,
            inTransit,
            hasActivePos,
            register.Currency));
    }
}

/// <summary>
/// Günler sayfası: ayın gün sonları (POS'lara bölünmüş) ve kasanın sayımları,
/// ayın kutuları (05-PLAN §3.5).
/// </summary>
public sealed class GetCashRegisterMonthUseCase(
    ICurrentUser currentUser,
    ICashRegisterRepository repository,
    IAccountRepository accountRepository,
    IDayCloseRepository dayCloseRepository,
    ICashCountRepository cashCountRepository,
    TimeProvider timeProvider)
{
    /// <param name="month">Ayın herhangi bir günü; ayın ilk gününe çekilir.</param>
    /// <param name="cancellationToken">İptal belirteci.</param>
    public async Task<ApplicationResult<CashRegisterMonthDto>> ExecuteAsync(
        DateOnly month,
        CancellationToken cancellationToken = default)
    {
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
        {
            return ApplicationResult<CashRegisterMonthDto>.Failure(
                CashRegisterErrors.AuthenticationRequired);
        }

        if (month == default)
        {
            return ApplicationResult<CashRegisterMonthDto>.Failure(CashRegisterErrors.InvalidMonth);
        }

        var register = await repository.FindRegisterAsync(userId, track: false, cancellationToken);
        if (register is null)
        {
            return ApplicationResult<CashRegisterMonthDto>.Failure(CashRegisterErrors.Missing);
        }

        var from = new DateOnly(month.Year, month.Month, 1);
        var to = from.AddMonths(1).AddDays(-1);
        var today = LocalDay.Today(timeProvider.GetUtcNow());
        var elapsedDays = from > today ? 0 : (to < today ? to : today).Day;

        // Aralıklı gün sonu kapattığı güne yazılır; ayın son günlerini kapsayıp
        // sonraki ayda kapanan gün sonu o ayındır.
        var closes = (await dayCloseRepository.ListAsync(userId, from, to, cancellationToken))
            .Where(close => close.ClosedOn >= from && close.ClosedOn <= to)
            .ToArray();
        var pos = await repository.ListPosAsync(userId, cancellationToken);
        var closeTotals = CashRegisterParts.DayCloseTotals(closes, pos);
        var counts = await CashRegisterParts.CountsByDayAsync(
            userId, register.Id, from, to, cashCountRepository, repository, cancellationToken);

        var days = closeTotals.Keys.Union(counts.Keys)
            .Order()
            .Select(date =>
            {
                var close = closeTotals.GetValueOrDefault(date);
                return new CashRegisterMonthDayDto(
                    date,
                    close is not null,
                    (close?.CashTotal ?? 0m) + (close?.CardTotal ?? 0m),
                    close?.CashTotal ?? 0m,
                    close?.CardTotal ?? 0m,
                    close?.Pos ?? [],
                    counts.GetValueOrDefault(date));
            })
            .ToArray();
        var differences = counts.Values
            .Select(count => count.Difference ?? 0m)
            .ToArray();
        var shortage = differences.Where(amount => amount < 0m).Sum(amount => -amount);
        var surplus = differences.Where(amount => amount > 0m).Sum();

        var balance = await accountRepository.CalculateBalanceAsync(
            register.Id, userId, cancellationToken);
        return ApplicationResult<CashRegisterMonthDto>.Success(new CashRegisterMonthDto(
            from,
            new CashRegisterAccountDto(
                register.Id, register.Name, balance, register.DefaultScope, register.Currency),
            days,
            new CashRegisterMonthTotalsDto(
                elapsedDays,
                closeTotals.Count,
                counts.Count,
                days.Sum(item => item.DayCloseTotal),
                surplus - shortage,
                shortage,
                surplus),
            register.Currency));
    }
}

internal static class CashRegisterParts
{
    public static readonly ApplicationError ConcurrentChange = new(
        "cash_register.concurrent_change",
        "The cash register changed at the same time; read it again.",
        ApplicationErrorType.Conflict);

    /// <summary>Hesap neden kasa olamaz; olabiliyorsa boş.</summary>
    public static ApplicationError? Refusal(Account account) =>
        account is not { Type: AccountType.Cash, IsActive: true }
            ? CashRegisterErrors.AccountNotCash
            : account.DefaultScope == TransactionScope.Personal
                ? CashRegisterErrors.PersonalAccount
                : null;

    /// <summary>
    /// Önceki kasanın işaretini kaldırır, sonra hesabı işaretler (yeni hesapsa
    /// ekler); ikisi tek işlemde. Aynı anda başka bir istek kasayı değiştirdiyse
    /// <c>false</c>.
    /// </summary>
    public static async Task<bool> MarkAsync(
        Guid userId,
        Account account,
        ICashRegisterRepository repository,
        IAccountRepository? add,
        CancellationToken cancellationToken)
    {
        try
        {
            await repository.RunInTransactionAsync(
                async token =>
                {
                    var previous = await repository.FindRegisterAsync(userId, track: true, token);
                    if (previous is not null && previous.Id != account.Id)
                    {
                        previous.ClearCashRegister();
                        await repository.SaveAsync(token);
                    }

                    account.MarkAsCashRegister();
                    if (add is not null)
                    {
                        await add.AddAsync(account, token);
                    }
                    else
                    {
                        await repository.SaveAsync(token);
                    }
                },
                cancellationToken);
            return true;
        }
        catch (InvalidOperationException)
        {
            return false;
        }
    }

    public static async Task<CashRegisterAccountDto> ToDtoAsync(
        Account account,
        Guid userId,
        IAccountRepository accountRepository,
        CancellationToken cancellationToken) =>
        new(
            account.Id,
            account.Name,
            await accountRepository.CalculateBalanceAsync(account.Id, userId, cancellationToken),
            account.DefaultScope,
            account.Currency);

    internal sealed record DayTotals(
        decimal CashTotal,
        decimal CardTotal,
        IReadOnlyList<CashRegisterPosAmountDto> Pos);

    /// <summary>
    /// Gün sonlarını kapattıkları güne göre toplar: yazılan + sayılan (gün
    /// sonu gününün ekranıyla aynı kural); kart tarafı POS'lara bölünür.
    /// </summary>
    public static Dictionary<DateOnly, DayTotals> DayCloseTotals(
        IReadOnlyList<DayCloseDto> closes,
        IReadOnlyList<CashRegisterPosDto> pos)
    {
        var known = pos.ToDictionary(item => item.Id);
        return closes
            .Where(close => !close.IsCancelled)
            .GroupBy(close => close.ClosedOn)
            .ToDictionary(
                group => group.Key,
                group =>
                {
                    var card = group
                        .SelectMany(close => close.Settlements
                            .Select(settlement => (settlement.PosDefinitionId, settlement.PosDefinitionName,
                                Amount: settlement.GrossAmount))
                            .Concat(close.CountedRecords
                                .Where(record => record.Side == DayCloseSide.Card)
                                .Select(record => (record.PosDefinitionId, PosDefinitionName: (string?)null,
                                    record.Amount))))
                        .GroupBy(item => item.PosDefinitionId)
                        .Select(items =>
                        {
                            var definition = items.Key is Guid id ? known.GetValueOrDefault(id) : null;
                            return new CashRegisterPosAmountDto(
                                items.Key,
                                definition?.Name ?? items.Select(item => item.PosDefinitionName)
                                    .FirstOrDefault(name => name is not null),
                                definition?.BankKey,
                                items.Sum(item => item.Amount));
                        })
                        .OrderByDescending(item => item.Amount)
                        .ToArray();
                    return new DayTotals(
                        group.Sum(close => close.CashAmount + close.CountedCashAmount),
                        group.Sum(close => close.CardGrossAmount + close.CountedCardAmount),
                        card);
                });
    }

    /// <summary>
    /// Kasanın günlere göre (yerini başkasına bırakmamış) sayımları; farkı
    /// sayım anının gözleminden gelir.
    /// </summary>
    public static async Task<Dictionary<DateOnly, CashRegisterCountSummaryDto>> CountsByDayAsync(
        Guid userId,
        Guid accountId,
        DateOnly from,
        DateOnly to,
        ICashCountRepository cashCountRepository,
        ICashRegisterRepository repository,
        CancellationToken cancellationToken)
    {
        var counts = (await cashCountRepository.ListAsync(
                userId, new CashCountListCriteria(accountId, from, to), cancellationToken))
            .Where(count => !count.IsCancelled)
            .GroupBy(count => count.CountDate)
            .Select(group => group.First())
            .ToArray();
        var withdrawals = await repository.FindOwnerWithdrawalsAsync(
            userId,
            counts
                .Where(count => count.AdjustmentStatus == CashCountAdjustmentStatus.Recorded &&
                                count.AdjustmentTransactionId is not null)
                .Select(count => count.AdjustmentTransactionId!.Value)
                .ToArray(),
            cancellationToken);
        return counts.ToDictionary(
            count => count.CountDate,
            count => new CashRegisterCountSummaryDto(
                count.Id,
                count.CountedAmount,
                count.ExpectedBalance,
                count.Difference,
                count.AdjustmentStatus,
                AdjustmentKind(count, withdrawals)));
    }

    private static CashRegisterAdjustmentKind? AdjustmentKind(
        CashCountDto count,
        IReadOnlySet<Guid> withdrawals)
    {
        if (count.AdjustmentStatus != CashCountAdjustmentStatus.Recorded)
        {
            return null;
        }

        if (count.AdjustmentTransferId is not null ||
            count.AdjustmentTransactionId is Guid id && withdrawals.Contains(id))
        {
            return CashRegisterAdjustmentKind.TookForMyself;
        }

        return count.Difference > 0m
            ? CashRegisterAdjustmentKind.Income
            : CashRegisterAdjustmentKind.Expense;
    }
}
