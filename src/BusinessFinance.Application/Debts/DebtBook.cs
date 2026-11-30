using BusinessFinance.Application.Abstractions.Authentication;
using BusinessFinance.Application.Abstractions.Results;
using BusinessFinance.Application.Counterparties;
using BusinessFinance.Domain;

namespace BusinessFinance.Application.Debts;

/// <summary>
/// Listede bir satırın bölümü (`05-EKRAN-TASARIMI.md` §6.10): içinde vadesi
/// geçmiş bir parça olan <c>Gecikmesi olanlar</c>, vadesi gelmemiş bir parçası
/// olan <c>Vadesi gelmemiş</c>, hiçbir parçasının vadesi olmayan <c>Vadesiz</c>.
/// Kayıt içindeki en acil parçanın bölümünde durur; gün ufku yoktur.
/// </summary>
public enum DebtBookSection
{
    Overdue = 1,
    Dated = 2,
    Undated = 3
}

/// <summary>Açık bir borcun listedeki satırı için okunan ham bilgi.</summary>
public sealed record DebtBookDebtRow(
    Guid DebtId,
    DebtDirection Direction,
    DebtPlanKind PlanKind,
    Guid? CounterpartyId,
    string? CounterpartyName,
    string? Description,
    DateOnly StartDate,
    decimal Remaining,
    decimal Overdue,
    DateOnly? NextDueDate,
    decimal NextDueAmount,
    bool HasClosings,
    bool IsCarriedOver,
    TransactionScope? Scope = null,
    DateOnly? OldestOverdueDate = null,
    int? InstallmentCount = null,
    int OpenInstallmentCount = 0,
    DateOnly? LastDueDate = null,
    bool IsCredit = false,
    DebtSourceType SourceType = DebtSourceType.Unrecorded);

/// <summary>Kapanmış borç: son kapanışının günüyle.</summary>
public sealed record DebtBookClosedRow(
    Guid DebtId,
    DebtDirection Direction,
    DebtPlanKind PlanKind,
    Guid? CounterpartyId,
    string? CounterpartyName,
    string? Description,
    decimal Amount,
    DateOnly ClosedOn,
    TransactionScope? Scope = null);

public interface IDebtBookReader
{
    Task<IReadOnlyList<DebtBookDebtRow>> ListOpenAsync(
        Guid userId, DateOnly asOfDate, CancellationToken cancellationToken);

    Task<IReadOnlyList<DebtBookClosedRow>> ListClosedAsync(
        Guid userId, CancellationToken cancellationToken);

    /// <summary>
    /// Kişi başına son hareketin günü: iptal edilmemiş satış/alım, tahsilat/ödeme,
    /// borç para, vazgeçme, kişili kaydın açılışı ve ödemesi. `Aktif olmayan
    /// kişiler`deki `Son hareket` satırı (`05-EKRAN-TASARIMI.md` §6.24).
    /// </summary>
    Task<IReadOnlyDictionary<Guid, DateOnly>> ListLastActivityAsync(
        Guid userId, CancellationToken cancellationToken);
}

/// <summary>
/// Listenin bir satırı: bir kişinin hesabı (<c>ledger</c>; kimlik kişinindir)
/// ya da taksitli veya kişisiz bir kayıt (<c>debt</c>). Başlık açıklamadır, yoksa
/// kişinin adı; kişi satırında kişinin adı.
/// </summary>
/// <param name="Scope">
/// Kişi satırında kişinin türü (bilinmiyorsa boş), kayıt satırında kaydın
/// kapsamı. <c>Hepsi</c> görünümünde satırın etiketi olur.
/// </param>
/// <param name="OpenCharges">
/// Kişi satırında kapanmamış kısmı kalan satış (alacak) ya da alım (borç) sayısı;
/// <paramref name="OpenLoans"/> borç para, <paramref name="OpeningOpen"/> devreden
/// bakiye. Ekran ikinci satırın adını bunlardan kurar (`3 satış`, `Satış ve borç para`).
/// </param>
/// <param name="LastDueDate">Taksitli ya da kişisiz kayıtta son açık kalemin vadesi (bitiş).</param>
/// <param name="AdvanceAmount">
/// Kişi satırında tutarın karşı yöndeki fazla ödemeden gelen kısmı: borç
/// satırında alınan avans, alacak satırında verilen avans. Satırın tamamı
/// avanssa ekran "Alınan avans" / "Verilen avans" yazar.
/// </param>
public sealed record DebtBookItemDto(
    string Kind,
    Guid Id,
    DebtDirection Direction,
    DebtBookSection Section,
    string Title,
    Guid? CounterpartyId,
    string? CounterpartyName,
    DebtPlanKind? PlanKind,
    decimal Remaining,
    decimal Overdue,
    DateOnly? NextDueDate,
    decimal NextDueAmount,
    bool HasClosings,
    bool IsCarriedOver,
    DateOnly? StartDate,
    TransactionScope? Scope = null,
    decimal AdvanceAmount = 0m,
    DateOnly? OldestOverdueDate = null,
    int? InstallmentCount = null,
    int OpenInstallmentCount = 0,
    int OpenCharges = 0,
    int OpenLoans = 0,
    bool OpeningOpen = false,
    DateOnly? LastDueDate = null,
    bool IsCredit = false,

    // Kaydın kaynağı (satış, alım, borç para): ekran türün adını ve
    // işaretini bundan kurar. Kişinin hesabında boştur.
    DebtSourceType? SourceType = null);

/// <summary>
/// Kişiler sekmesi: bütün kişiler, bakiyesi olmayan ve pasif olan dahil; iki
/// yönün toplamı kişinin hesabı ve kişili kayıtlarıdır.
/// </summary>
/// <remarks>
/// <see cref="NetAmount"/> ve <see cref="NetSide"/> iki yönlü kişinin netidir (ekran
/// çıkarma yapmaz); sayılar Kişiler satırının tür adını kurar.
/// </remarks>
public sealed record DebtBookPersonDto(
    Guid CounterpartyId,
    string Name,
    decimal OwedToYou,
    decimal OwedByYou,
    decimal LedgerOwedToYou,
    decimal LedgerOwedByYou,
    int OpenDebtCount,
    bool IsActive = true,
    TransactionScope? Scope = null,
    decimal NetAmount = 0m,
    DebtDirection? NetSide = null,
    int OpenSales = 0,
    int OpenPurchases = 0,
    int OpenLent = 0,
    int OpenBorrowed = 0,
    bool HasAdvance = false,
    bool HasOpening = false,
    int OpenInstallmentRecords = 0,
    int OpenSingleRecords = 0,
    DateOnly? LastActivityDate = null);

public sealed record DebtBookDto(
    decimal PayableTotal,
    decimal ReceivableTotal,
    IReadOnlyList<DebtBookItemDto> Items,
    IReadOnlyList<DebtBookPersonDto> People,
    int ClosedPayableCount,
    int ClosedReceivableCount,
    decimal PayableOverdue = 0m,
    decimal ReceivableOverdue = 0m);

public sealed record DebtBookClosedItemDto(
    Guid DebtId,
    DebtDirection Direction,
    string Title,
    Guid? CounterpartyId,
    string? CounterpartyName,
    DebtPlanKind PlanKind,
    decimal Amount,
    DateOnly ClosedOn,
    TransactionScope? Scope = null);

/// <summary>
/// <c>Borç ve alacak</c> listesi (ADR 0022 İ6; `02-TASARIM.md` §6.1): her kişinin
/// hesabı bir satır, her taksitli ya da kişisiz kayıt bir satır. Toplamlar,
/// bölüm ve sıra sunucudandır; satırların toplamı özetteki sayıdır.
/// </summary>
/// <remarks>
/// <para>
/// Kişi satırının tutarı ekranda yazılacak bakiyedir
/// (<see cref="CounterpartyBalanceSummary.OwedToYou"/>,
/// <see cref="CounterpartyBalanceSummary.OwedByYou"/>): fazla ödeme kırpılmaz,
/// öbür yönde görünür. Gecikmiş tutar ve vadeler ödemelerin önce en eski kalemi
/// kapattığı sırayla hesaplanır.
/// </para>
/// <para>
/// Kapsam (K4): kişi satırı kişinin türüyle, kayıt satırı kendi kapsamıyla
/// süzülür. Türü bilinmeyen eski kişi <c>Hepsi</c>de durur; <c>İşletme</c> ya
/// da <c>Şahsi</c>de o kapsamda alım-satımı varsa görünür. Toplamlar seçili
/// kapsamındır.
/// </para>
/// </remarks>
public sealed class GetDebtBookUseCase(
    ICurrentUser currentUser,
    IDebtBookReader reader,
    ICounterpartyRepository counterpartyRepository)
{
    public async Task<ApplicationResult<DebtBookDto>> ExecuteAsync(
        DateOnly asOfDate,
        CancellationToken cancellationToken = default,
        TransactionScope? scope = null)
    {
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
            return ApplicationResult<DebtBookDto>.Failure(DebtErrors.AuthenticationRequired);

        var debts = await reader.ListOpenAsync(userId, asOfDate, cancellationToken);
        var closed = await reader.ListClosedAsync(userId, cancellationToken);
        var lastActivity = await reader.ListLastActivityAsync(userId, cancellationToken);
        var people = await counterpartyRepository.ListBalancesAsync(
            userId, CounterpartyBalanceFilter.All, null, asOfDate, cancellationToken);
        var recordScopes = scope is null
            ? new Dictionary<Guid, IReadOnlySet<TransactionScope>>()
            : await counterpartyRepository.ListRecordScopesAsync(userId, cancellationToken);

        bool PersonInView(CounterpartyBalanceSummary person) =>
            scope is not TransactionScope wanted ||
            (person.Scope is TransactionScope kind
                ? kind == wanted
                : recordScopes.TryGetValue(person.CounterpartyId, out var scopes) && scopes.Contains(wanted));

        var visiblePeople = people.Where(PersonInView).ToArray();
        var items = new List<DebtBookItemDto>();
        foreach (var debt in debts.Where(debt => scope is null || debt.Scope == scope))
        {
            items.Add(new DebtBookItemDto(
                "debt", debt.DebtId, debt.Direction,
                SectionOf(debt.Overdue, debt.NextDueDate),
                debt.Description ?? debt.CounterpartyName ?? string.Empty,
                debt.CounterpartyId, debt.CounterpartyName, debt.PlanKind,
                debt.Remaining, debt.Overdue, debt.NextDueDate, debt.NextDueAmount,
                debt.HasClosings, debt.IsCarriedOver, debt.StartDate,
                debt.Scope, 0m, debt.OldestOverdueDate, debt.InstallmentCount, debt.OpenInstallmentCount,
                LastDueDate: debt.LastDueDate, IsCredit: debt.IsCredit, SourceType: debt.SourceType));
        }

        foreach (var person in visiblePeople)
        {
            AddLedger(items, person, DebtDirection.Receivable, person.OwedToYou,
                Math.Max(-person.Payable, 0m), person.OverdueReceivable, person.NextReceivableDueDate,
                person.NextReceivableDueAmount, person.OldestOverdueReceivableDate, asOfDate,
                person.ReceivableOpen);
            AddLedger(items, person, DebtDirection.Payable, person.OwedByYou,
                Math.Max(-person.Receivable, 0m), person.OverduePayable, person.NextPayableDueDate,
                person.NextPayableDueAmount, person.OldestOverduePayableDate, asOfDate,
                person.PayableOpen);
        }

        // Bölüm içinde sıra sabit: gecikmesi olanlarda en eski gecikme, vadesi
        // gelmemişlerde en yakın vade, vadesizlerde büyük tutar üstte.
        var ordered = items
            .OrderBy(item => item.Section)
            .ThenBy(item => item.Section switch
            {
                DebtBookSection.Overdue => item.OldestOverdueDate,
                DebtBookSection.Dated => item.NextDueDate,
                _ => null
            })
            .ThenByDescending(item => item.Remaining)
            .ThenBy(item => item.Title, StringComparer.CurrentCulture)
            .ThenBy(item => item.Id)
            .ToArray();

        var personItems = items
            .Where(item => item.CounterpartyId is not null)
            .ToLookup(item => item.CounterpartyId!.Value);
        var peopleRows = visiblePeople
            .Select(person =>
            {
                var rows = personItems[person.CounterpartyId];
                var owedToYou = rows.Where(item => item.Direction == DebtDirection.Receivable).Sum(item => item.Remaining);
                var owedByYou = rows.Where(item => item.Direction == DebtDirection.Payable).Sum(item => item.Remaining);
                var net = owedToYou - owedByYou;
                var debtRows = rows.Where(item => item.Kind == "debt").ToArray();
                return new DebtBookPersonDto(
                    person.CounterpartyId,
                    person.Name,
                    owedToYou,
                    owedByYou,
                    rows.Where(item => item.Kind == "ledger" && item.Direction == DebtDirection.Receivable)
                        .Sum(item => item.Remaining),
                    rows.Where(item => item.Kind == "ledger" && item.Direction == DebtDirection.Payable)
                        .Sum(item => item.Remaining),
                    debtRows.Length,
                    person.IsActive,
                    person.Scope,
                    Math.Abs(net),
                    net > 0m ? DebtDirection.Receivable : net < 0m ? DebtDirection.Payable : null,
                    person.ReceivableOpen?.Charges ?? 0,
                    person.PayableOpen?.Charges ?? 0,
                    person.ReceivableOpen?.Loans ?? 0,
                    person.PayableOpen?.Loans ?? 0,
                    rows.Any(item => item.Kind == "ledger" && item.AdvanceAmount > 0m),
                    (person.ReceivableOpen?.Opening ?? false) || (person.PayableOpen?.Opening ?? false),
                    debtRows.Count(item => item.PlanKind == DebtPlanKind.Installments),
                    debtRows.Count(item => item.PlanKind != DebtPlanKind.Installments),
                    lastActivity.TryGetValue(person.CounterpartyId, out var last) ? last : null);
            })
            .OrderBy(person => person.Name, StringComparer.CurrentCulture)
            .ThenBy(person => person.CounterpartyId)
            .ToArray();

        var closedInView = closed.Where(item => scope is null || item.Scope == scope).ToArray();
        return ApplicationResult<DebtBookDto>.Success(new DebtBookDto(
            items.Where(item => item.Direction == DebtDirection.Payable).Sum(item => item.Remaining),
            items.Where(item => item.Direction == DebtDirection.Receivable).Sum(item => item.Remaining),
            ordered,
            peopleRows,
            closedInView.Count(item => item.Direction == DebtDirection.Payable),
            closedInView.Count(item => item.Direction == DebtDirection.Receivable),
            items.Where(item => item.Direction == DebtDirection.Payable).Sum(item => item.Overdue),
            items.Where(item => item.Direction == DebtDirection.Receivable).Sum(item => item.Overdue)));
    }

    private static void AddLedger(
        List<DebtBookItemDto> items,
        CounterpartyBalanceSummary person,
        DebtDirection direction,
        decimal amount,
        decimal advance,
        decimal overdue,
        DateOnly? nextDue,
        decimal nextAmount,
        DateOnly? oldestOverdue,
        DateOnly asOfDate,
        OpenItemCounts? open)
    {
        if (amount <= 0m)
        {
            return;
        }

        items.Add(new DebtBookItemDto(
            "ledger", person.CounterpartyId, direction, SectionOf(overdue, nextDue),
            person.Name, person.CounterpartyId, person.Name, null,
            amount, overdue, nextDue, nextAmount, false, false, null,
            person.Scope, Math.Min(advance, amount), oldestOverdue,
            OpenCharges: open?.Charges ?? 0, OpenLoans: open?.Loans ?? 0, OpeningOpen: open?.Opening ?? false));
    }

    internal static DebtBookSection SectionOf(decimal overdue, DateOnly? nextDue) =>
        overdue > 0m
            ? DebtBookSection.Overdue
            : nextDue is not null
                ? DebtBookSection.Dated
                : DebtBookSection.Undated;
}

/// <summary>Kapanmış borçlar, en yeni kapanış üstte.</summary>
public sealed class ListClosedDebtsUseCase(ICurrentUser currentUser, IDebtBookReader reader)
{
    public async Task<ApplicationResult<IReadOnlyList<DebtBookClosedItemDto>>> ExecuteAsync(
        CancellationToken cancellationToken = default)
    {
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
            return ApplicationResult<IReadOnlyList<DebtBookClosedItemDto>>.Failure(DebtErrors.AuthenticationRequired);
        var closed = await reader.ListClosedAsync(userId, cancellationToken);
        return ApplicationResult<IReadOnlyList<DebtBookClosedItemDto>>.Success(closed
            .OrderByDescending(item => item.ClosedOn)
            .Select(item => new DebtBookClosedItemDto(
                item.DebtId, item.Direction, item.Description ?? item.CounterpartyName ?? string.Empty,
                item.CounterpartyId, item.CounterpartyName, item.PlanKind, item.Amount, item.ClosedOn, item.Scope))
            .ToArray());
    }
}
