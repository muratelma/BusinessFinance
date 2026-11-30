using Microsoft.EntityFrameworkCore;
using BusinessFinance.Application.Debts;
using BusinessFinance.Domain;
using BusinessFinance.Infrastructure.Persistence;

namespace BusinessFinance.Infrastructure.Debts;

/// <summary>
/// "Borç ve alacaklar" listesinin borç satırları: kalan, gecikmiş tutar ve
/// sıradaki vade açık kalemlerden (<see cref="DebtViews.OpenItems"/>) okunur.
/// Sorgu sayısı borç sayısına bağlı değildir.
/// </summary>
internal sealed class EfDebtBookReader(BusinessFinanceDbContext dbContext) : IDebtBookReader
{
    public async Task<IReadOnlyDictionary<Guid, DateOnly>> ListLastActivityAsync(
        Guid userId, CancellationToken cancellationToken)
    {
        // Her kaynak kişi başına en geç günü verir; birleşim ve gruplama tek sorguda.
        var rows = await dbContext.CounterpartyCharges.AsNoTracking()
            .Where(row => row.UserId == userId && !row.IsCancelled)
            .Select(row => new { row.CounterpartyId, Date = row.ChargeDate })
            .Concat(dbContext.CounterpartyPayments.AsNoTracking()
                .Where(row => row.UserId == userId && !row.IsCancelled)
                .Select(row => new { row.CounterpartyId, Date = row.PaymentDate }))
            .Concat(dbContext.CounterpartyLoans.AsNoTracking()
                .Where(row => row.UserId == userId && !row.IsCancelled)
                .Select(row => new { row.CounterpartyId, Date = row.LoanDate }))
            .Concat(dbContext.CounterpartyWriteOffs.AsNoTracking()
                .Where(row => row.UserId == userId && !row.IsCancelled)
                .Select(row => new { row.CounterpartyId, Date = row.WriteOffDate }))
            .Concat(dbContext.Debts.AsNoTracking()
                .Where(row => row.UserId == userId && !row.IsCancelled && row.CounterpartyId != null)
                .Select(row => new { CounterpartyId = row.CounterpartyId!.Value, Date = row.StartDate }))
            .Concat(dbContext.DebtPayments.AsNoTracking()
                .Where(payment => payment.UserId == userId && !payment.IsCancelled)
                .Join(
                    dbContext.Debts.AsNoTracking()
                        .Where(debt => debt.UserId == userId && !debt.IsCancelled && debt.CounterpartyId != null),
                    payment => payment.DebtId,
                    debt => debt.Id,
                    (payment, debt) => new { CounterpartyId = debt.CounterpartyId!.Value, Date = payment.PaymentDate }))
            .GroupBy(row => row.CounterpartyId)
            .Select(group => new { CounterpartyId = group.Key, Date = group.Max(row => row.Date) })
            .ToArrayAsync(cancellationToken);
        return rows.ToDictionary(row => row.CounterpartyId, row => row.Date);
    }

    public async Task<IReadOnlyList<DebtBookDebtRow>> ListOpenAsync(
        Guid userId, DateOnly asOfDate, CancellationToken cancellationToken)
    {
        var debts = await DebtsAsync(userId, cancellationToken);
        var open = await dbContext.DebtOpenItems
            .Where(item => item.UserId == userId)
            .Select(item => new { item.DebtId, item.DueDate, item.OpenAmount })
            .ToArrayAsync(cancellationToken);
        var closings = await ClosingsAsync(userId, cancellationToken);

        return [.. open
            .GroupBy(item => item.DebtId)
            .Where(group => debts.ContainsKey(group.Key))
            .Select(group =>
            {
                var debt = debts[group.Key];
                var upcoming = group.Where(item => item.DueDate >= asOfDate).ToArray();
                var next = upcoming.Length == 0 ? null : upcoming.Min(item => item.DueDate);
                var late = group.Where(item => item.DueDate < asOfDate).ToArray();
                return new DebtBookDebtRow(
                    debt.Id, debt.Direction, debt.PlanKind, debt.CounterpartyId, debt.CounterpartyName,
                    debt.Description, debt.StartDate,
                    group.Sum(item => item.OpenAmount),
                    group.Where(item => item.DueDate < asOfDate).Sum(item => item.OpenAmount),
                    next,
                    next is null ? 0m : upcoming.Where(item => item.DueDate == next).Sum(item => item.OpenAmount),
                    closings.ContainsKey(debt.Id),
                    debt.IsCarriedOver,
                    debt.Scope,
                    late.Length == 0 ? null : late.Min(item => item.DueDate),
                    debt.InstallmentCount,
                    group.Count(),
                    group.Max(item => item.DueDate),
                    debt.IsCredit,
                    debt.SourceType);
            })];
    }

    public async Task<IReadOnlyList<DebtBookClosedRow>> ListClosedAsync(
        Guid userId, CancellationToken cancellationToken)
    {
        var debts = await DebtsAsync(userId, cancellationToken);
        var openIds = (await dbContext.DebtOpenItems
                .Where(item => item.UserId == userId)
                .Select(item => item.DebtId)
                .Distinct()
                .ToArrayAsync(cancellationToken))
            .ToHashSet();
        var closings = await ClosingsAsync(userId, cancellationToken);

        return [.. debts.Values
            .Where(debt => !openIds.Contains(debt.Id) && closings.ContainsKey(debt.Id))
            .Select(debt => new DebtBookClosedRow(
                debt.Id, debt.Direction, debt.PlanKind, debt.CounterpartyId, debt.CounterpartyName,
                debt.Description, closings[debt.Id].Total, closings[debt.Id].LastDate, debt.Scope))];
    }

    private sealed record DebtHead(
        Guid Id, DebtDirection Direction, DebtPlanKind PlanKind, Guid? CounterpartyId,
        string? CounterpartyName, string? Description, DateOnly StartDate, bool IsCarriedOver,
        TransactionScope? Scope = null, int? InstallmentCount = null, bool IsCredit = false,
        DebtSourceType SourceType = DebtSourceType.Unrecorded);

    private sealed record ClosingTotals(decimal Total, DateOnly LastDate);

    private async Task<Dictionary<Guid, DebtHead>> DebtsAsync(Guid userId, CancellationToken cancellationToken) =>
        await (
                from debt in dbContext.Debts.AsNoTracking()
                join counterparty in dbContext.Counterparties.AsNoTracking()
                    on new { debt.UserId, Id = debt.CounterpartyId }
                    equals new { counterparty.UserId, Id = (Guid?)counterparty.Id }
                    into counterparties
                from counterparty in counterparties.DefaultIfEmpty()
                where debt.UserId == userId && !debt.IsCancelled
                select new DebtHead(
                    debt.Id, debt.Direction, debt.PlanKind, debt.CounterpartyId,
                    counterparty == null ? null : counterparty.Name,
                    debt.Description, debt.StartDate, debt.IsCarriedOver,
                    debt.Scope, debt.InstallmentCount, debt.IsCredit == true, debt.SourceType))
            .ToDictionaryAsync(debt => debt.Id, cancellationToken);

    private async Task<Dictionary<Guid, ClosingTotals>> ClosingsAsync(Guid userId, CancellationToken cancellationToken) =>
        await dbContext.DebtPayments.AsNoTracking()
            .Where(payment => payment.UserId == userId && !payment.IsCancelled)
            .GroupBy(payment => payment.DebtId)
            .Select(group => new
            {
                DebtId = group.Key,
                Total = group.Sum(payment => payment.Amount.Amount),
                LastDate = group.Max(payment => payment.PaymentDate)
            })
            .ToDictionaryAsync(
                row => row.DebtId,
                row => new ClosingTotals(row.Total, row.LastDate),
                cancellationToken);
}
