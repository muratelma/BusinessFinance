using BusinessFinance.Application.Abstractions.Authentication;
using BusinessFinance.Application.Abstractions.Results;
using BusinessFinance.Domain;

namespace BusinessFinance.Application.Counterparties;

/// <summary>
/// Kişi sayfasındaki hareketlerin yürüyen bakiyesi (veresiye defteri;
/// `05-EKRAN-TASARIMI.md` §6.30–§6.31). Bakiye kalıcı değildir; her okumada
/// hareketlerden kurulur. İstemci toplama yapmaz.
/// </summary>
public sealed class GetCounterpartyRunningBalancesUseCase(
    ICurrentUser currentUser,
    ICounterpartyRepository repository)
{
    public async Task<ApplicationResult<IReadOnlyList<CounterpartyRunningBalance>>> ExecuteAsync(
        Guid counterpartyId,
        CancellationToken cancellationToken = default)
    {
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
        {
            return ApplicationResult<IReadOnlyList<CounterpartyRunningBalance>>.Failure(
                CounterpartyErrors.AuthenticationRequired);
        }

        if (await repository.FindOwnedByIdAsync(counterpartyId, userId, cancellationToken) is null)
        {
            return ApplicationResult<IReadOnlyList<CounterpartyRunningBalance>>.Failure(
                CounterpartyErrors.NotFound(counterpartyId));
        }

        return ApplicationResult<IReadOnlyList<CounterpartyRunningBalance>>.Success(
            await repository.ListRunningBalancesAsync(counterpartyId, userId, cancellationToken));
    }
}

/// <summary>
/// Satış ya da alımın ödeme durumu: vade, indirimler düşülmüş bedel, kapanan ve
/// kalan. Kapanan kısım, kişinin ödemeleri en eski kalemden düşülerek bulunur
/// (ADR 0021 T8); kalem kalem ödeme seçilmez.
/// </summary>
public sealed class GetCounterpartyChargeStatusUseCase(
    ICurrentUser currentUser,
    ICounterpartyRepository repository,
    TimeProvider timeProvider)
{
    public async Task<ApplicationResult<CounterpartyChargeStatus>> ExecuteAsync(
        Guid chargeId,
        DateOnly? asOfDate,
        CancellationToken cancellationToken = default)
    {
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
        {
            return ApplicationResult<CounterpartyChargeStatus>.Failure(CounterpartyErrors.AuthenticationRequired);
        }

        var charge = (await repository.FindOwnedChargesAsync([chargeId], userId, cancellationToken))
            .SingleOrDefault();
        if (charge is null || charge.IsCancelled)
        {
            return ApplicationResult<CounterpartyChargeStatus>.Failure(CounterpartyErrors.NotFound(chargeId));
        }

        var day = asOfDate ?? LocalDay.Today(timeProvider.GetUtcNow());
        var line = (await repository.ListOpenLinesAsync(charge.CounterpartyId, userId, day, cancellationToken))
            .SingleOrDefault(candidate => candidate.Id == chargeId);
        var amount = charge.NetAmount;
        var open = line?.Open ?? 0m;
        return ApplicationResult<CounterpartyChargeStatus>.Success(
            new CounterpartyChargeStatus(charge.DueDate, amount, amount - open, open));
    }
}
