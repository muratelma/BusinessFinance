using BusinessFinance.Domain;

namespace BusinessFinance.Application.FinancialActivities;

public enum PlannedActivityKind
{
    RecurringOccurrence = 1,
    CardInstallment = 2,
    CardStatement = 3,
    DebtInstallment = 4,
    ReceivableInstallment = 5,
    PayableObligation = 6,
    ReceivableObligation = 7,

    /// <summary>
    /// Kişinin hesabında vadesi olan açık kısım (S11): kişi, yön ve vade günü
    /// başına bir satır. Yalnız istemci açıkça isterse döner
    /// (<see cref="PlannedActivityQuery.IncludeCounterpartyDues"/>).
    /// </summary>
    CounterpartyPayableDue = 8,
    CounterpartyReceivableDue = 9,

    /// <summary>
    /// Aboneliğin ücretsiz denemesinin son günü. Para hareketi değildir:
    /// tutarı yoktur, hiçbir toplama ve sayaca girmez. Yalnız istemci açıkça
    /// isterse döner (<see cref="PlannedActivityQuery.IncludeTrialEnds"/>).
    /// </summary>
    SubscriptionTrialEnd = 10
}

public enum PlannedActivityTiming
{
    Overdue = 1,
    Today = 2,
    Upcoming = 3
}

/// <summary>
/// Derived from the current state of the source, never stored. A plan blocked only by
/// a full card becomes ready again the moment the limit recovers, with no stale
/// failure state to clear.
/// </summary>
public enum PlannedActivityReadiness
{
    Ready = 1,
    NeedsAttention = 2
}

/// <summary>
/// A stable machine code the client turns into its own message. It never carries
/// exception text or anything sensitive.
/// </summary>
public enum PlannedActivityAttention
{
    CardInactive = 1,
    CardLimitInsufficient = 2,
    AccountInactive = 3,
    CategoryInactive = 4
}

public enum PlannedActivityAction
{
    Realize = 1,
    PayCard = 2,
    PayDebt = 3,
    CollectDebt = 4,
    PayObligation = 5,
    CollectObligation = 6,

    /// <summary>Kişiye ödeme / kişiden tahsilat; hedef kişinin kimliğidir.</summary>
    PayCounterparty = 7,
    CollectCounterparty = 8,

    /// <summary>Denemenin sonucuna bakılır; hedef aboneliğin planıdır.</summary>
    ReviewTrial = 9
}

/// <summary>
/// One obligation or expected movement that has not happened yet.
/// </summary>
/// <remarks>
/// <see cref="PlannedActivityId"/> identifies the planned record (an occurrence, an
/// installment item, a debt installment, or the card itself for a statement, which has
/// no row of its own). <see cref="SourceId"/> is the account or card the money moves
/// through, matching the realized feed so both screens can share one card widget.
/// </remarks>
public sealed record PlannedActivityDto(
    Guid PlannedActivityId,
    PlannedActivityKind PlannedKind,
    FinancialActivityEffect Effect,
    PlannedActivityTiming Timing,
    PlannedActivityReadiness Readiness,
    PlannedActivityAttention? AttentionCode,
    PlannedActivityAction ActionKind,
    DateOnly DueDate,

    /// <summary>
    /// Kalemin tutarı; tutarı ödeme gününe kadar bilinmeyen vergide boştur
    /// (ADR 0018 İ5). Boş tutar hiçbir toplama tahminle katılmaz.
    /// </summary>
    decimal? Amount,
    CurrencyCode Currency,
    string Title,
    string? Description,
    Guid? SourceId,
    string? SourceName,
    Guid? CategoryId,
    string? CategoryName,
    bool IsProjected,

    /// <summary>
    /// <see cref="ActionKind"/>'ın çağıracağı uç noktanın adreslediği kayıt.
    /// </summary>
    /// <remarks>
    /// <see cref="PlannedActivityId"/> planlanan **satırı** tanımlar; yazma uç
    /// noktaları ise sahibi olan aggregate'i adresler ve ikisi çoğu türde
    /// farklıdır. Bu alan olmadan istemci `ActionKind`'ı biliyor ama onu
    /// hangi kayıt üzerinde çağıracağını bilmiyordu; eylem sunulamıyordu.
    ///
    /// <list type="bullet">
    /// <item>Tekrarlanan: occurrence kimliği; henüz üretilmemişse
    /// <c>null</c> (gerçekleştirilecek satır yok).</item>
    /// <item>Kart taksidi: taksit planı kimliği + <see cref="ActionSequence"/>.</item>
    /// <item>Kart ekstresi: kart kimliği.</item>
    /// <item>Borç/alacak taksidi: borç kimliği + <see cref="ActionSequence"/>.</item>
    /// </list>
    /// </remarks>
    Guid? ActionTargetId,

    /// <summary>
    /// Aggregate içindeki sıra numarası; uç nokta istemiyorsa <c>null</c>.
    /// </summary>
    int? ActionSequence,

    /// <summary>
    /// Tekrarlanan satırın planı, üretilmiş olsun olmasın; diğer türlerde boş.
    /// "Ödedim", "tutar belli oldu" ve toplu ödemede kalem plan + vade ile
    /// adreslenir.
    /// </summary>
    Guid? RecurringTransactionId = null,

    /// <summary>Plan bir vergiyse türü (ADR 0018 T2); değilse boş.</summary>
    TaxKind? TaxKind = null,
    bool PostsToCard = false,
    bool IsMixedStatement = false,

    /// <summary>Deneme bitişi satırında abonelik bilgisi; diğer türlerde boş.</summary>
    string? ServiceKey = null,
    SubscriptionTrialIntent? TrialIntent = null,
    int? TrialReminderDays = null,

    /// <summary>Borç taksidi bir banka kredisinin (`Kredi taksidi`).</summary>
    bool IsCredit = false);

public sealed record PlannedActivityQuery(
    DateOnly AsOfDate,
    int DaysAhead,
    TransactionScope? Scope = null,

    // Kişinin hesabındaki vadeler (S11). Bugünkü istemci yeni türleri tanımadığı
    // için yalnız istenirse döner; varsayılan eski davranıştır.
    bool IncludeCounterpartyDues = false,
    bool CountTodayInHorizon = false,
    bool IncludeScopedStatements = false,

    // Planlananlar'ın özel aralığı (22 Kasım 2026): ikisi birlikte verilir,
    // iki gün de dahildir. Verilirse DaysAhead kullanılmaz ve sonuç
    // Period özetini taşır.
    DateOnly? From = null,
    DateOnly? To = null,

    // Aralıkta tür seçimi; liste ve dönem özeti aynı seçimden kurulur.
    PlannedTypeFilter? Type = null,

    // Abonelik denemelerinin bitiş günleri (tutarsız satır). Eski istemci yeni
    // türü tanımadığı için yalnız istenirse döner.
    bool IncludeTrialEnds = false,

    // Aralıkta ödeme kaynağı seçimi (backlog 28): satırın kaynağı bu hesap
    // ya da kart olanlar (tekrarlayan planın kaynağı; ekstre ve taksitte kart).
    // Kaynağı olmayan satır (borç, kişi vadesi, yükümlülük) seçimde düşer.
    Guid? SourceId = null);

/// Planlananlar'ın tür seçimi. Kişiye ödeme ve tahsilat yönüne göre borç ve
/// alacak taksitleriyle birliktedir; vergi tekrarlayandan ayrıdır.
public enum PlannedTypeFilter
{
    Recurring,
    Statement,
    Installment,
    Payable,
    Receivable,
    Tax
}

/// <summary>
/// Seçilen aralığın özeti. Toplamlar birbirinden düşülmez: ödenecek, beklenen
/// giriş ve karta yansıyacak ayrı sayılardır. Seçimden önce gecikenler
/// (vadesi hem başlangıçtan hem bugünden önce) dönem toplamına girmez.
/// </summary>
public sealed record PlannedPeriodSummary(
    DateOnly From,
    DateOnly To,
    decimal PaymentTotal,
    int PaymentCount,
    int UnknownAmountCount,
    decimal IncomingTotal,
    int IncomingCount,
    decimal CardPostingTotal,
    int CardPostingCount,
    int EarlierOverdueCount,
    decimal EarlierOverduePaymentTotal,
    int EarlierOverdueUnknownAmountCount);

public sealed record PlannedActivityListResult(
    DateOnly AsOfDate,
    int DaysAhead,
    TransactionScope? Scope,
    int TotalCount,
    DateOnly? NearestDueDate,
    IReadOnlyList<PlannedActivityDto> Items,

    /// <summary>
    /// Pencere içinde vadesi henüz gelmemiş (bugün dahil) **ödeme
    /// yükümlülüklerinin** toplamı: "bu pencerede benden ne çıkacak".
    /// </summary>
    /// <remarks>
    /// Tek karışık toplam değildir: gelir, tahsilat ve gecikmişler girmez
    /// (<see cref="PlannedActivityRules.IsPaymentObligation"/>). Gecikmişler
    /// ayrı bir uyarının konusudur; aynı parayı iki yerde saydırmamak için
    /// burada yoktur.
    /// </remarks>
    decimal UpcomingOutgoingTotal = 0m,

    /// <summary>
    /// <see cref="UpcomingOutgoingTotal"/>'ın diliminde olup tutarı belli
    /// olmayan kalem sayısı (ADR 0018 T3): toplam bu kalemleri tahminle
    /// saymaz, kaç tane olduklarını ayrıca söyler.
    /// </summary>
    int UnknownAmountCount = 0,

    /// <summary>
    /// Gecikmiş <b>ödeme yükümlülüklerinin</b> tutarı belli olanlarının
    /// toplamı. Özet'in "N gecikmiş ödeme" satırı bunu yazar; pencereden
    /// bağımsızdır, çünkü gecikmişlerin alt sınırı yoktur.
    /// </summary>
    decimal OverdueOutgoingTotal = 0m,

    /// <summary>
    /// Gecikmiş ödeme yükümlülüklerinden tutarı belli olmayanların sayısı.
    /// Toplama tahminle katılmazlar (ADR 0018 İ5).
    /// </summary>
    int OverdueUnknownAmountCount = 0,
    int UpcomingPaymentCount = 0,
    PlannedPeriodSummary? Period = null);

/// <summary>
/// The single source of planned movements. The upcoming-payments view reads a narrowed
/// slice of this same projection rather than keeping a second query that could drift.
/// </summary>
public interface IPlannedActivityRepository
{
    /// <summary>
    /// <paramref name="scope"/> boşsa tüm kayıtlar okunur. Filtreli okumada
    /// ekstrelerin dahil edilmesi <paramref name="includeScopedStatements"/> seçimine bağlıdır.
    /// </summary>
    Task<IReadOnlyList<PlannedActivityDto>> ListAsync(
        Guid userId,
        DateOnly asOfDate,
        DateOnly horizonDate,
        TransactionScope? scope,
        CancellationToken cancellationToken,
        bool includeScopedStatements = false);

    /// <summary>
    /// Tek bir tekrarlayan planın henüz gerçekleşmemiş kalemleri, ufka kadar.
    /// Aynı izdüşüm kuralıyla kurulur; yalnız o planın satırlarını üretir, bu
    /// yüzden seyrek ritimli bir plan için uzak bir ufuk ucuzdur.
    /// </summary>
    /// <summary>
    /// Kişinin hesabındaki vadeli açık tutarlar (S11), ufka kadar ve gecikmiş
    /// olanlar. Kapsam kişinin türüdür; türü bilinmeyen kişi yalnız kapsamsız
    /// okumada döner.
    /// </summary>
    Task<IReadOnlyList<PlannedActivityDto>> ListCounterpartyDuesAsync(
        Guid userId,
        DateOnly asOfDate,
        DateOnly horizonDate,
        TransactionScope? scope,
        CancellationToken cancellationToken) =>
        Task.FromResult<IReadOnlyList<PlannedActivityDto>>([]);

    /// <summary>
    /// Sürmekte olan abonelik denemelerinin bitiş günleri, bugünden ufka kadar.
    /// Geçmiş bitiş satır üretmez: sonucunu abonelik ayrıntısı sorar.
    /// </summary>
    Task<IReadOnlyList<PlannedActivityDto>> ListTrialEndsAsync(
        Guid userId,
        DateOnly asOfDate,
        DateOnly horizonDate,
        TransactionScope? scope,
        CancellationToken cancellationToken) =>
        Task.FromResult<IReadOnlyList<PlannedActivityDto>>([]);

    Task<IReadOnlyList<PlannedActivityDto>> ListForRecurringPlanAsync(
        Guid userId,
        Guid recurringTransactionId,
        DateOnly asOfDate,
        DateOnly horizonDate,
        CancellationToken cancellationToken);
}

public static class PlannedActivityRules
{
    /// <summary>
    /// The payment-burden slice: what the user owes. Recurring income and money owed to
    /// the user are planned movements but not obligations, so they stay out of the
    /// upcoming-payments view while still coming from the same projection.
    /// </summary>
    public static bool IsPaymentObligation(PlannedActivityDto item)
    {
        return IsOutgoingOrCardPosting(item) &&
               item.PlannedKind != PlannedActivityKind.CardInstallment && !item.PostsToCard;
    }

    // The existing reminder feed includes card postings which still need confirmation.
    public static bool IsOutgoingOrCardPosting(PlannedActivityDto item)
    {
        ArgumentNullException.ThrowIfNull(item);
        return IsMoneyMovement(item) &&
               item.ActionKind != PlannedActivityAction.CollectDebt &&
               item.ActionKind != PlannedActivityAction.CollectObligation &&
               item.ActionKind != PlannedActivityAction.CollectCounterparty &&
               item.Effect != FinancialActivityEffect.Income;
    }

    /// <summary>
    /// Kullanıcıya gelecek para: tekrarlayan gelir, tahsilat, alacak taksidi.
    /// </summary>
    public static bool IsExpectedIncome(PlannedActivityDto item) =>
        IsMoneyMovement(item) && !IsOutgoingOrCardPosting(item);

    /// <summary>
    /// Deneme bitişi bir tarihtir, para hareketi değildir; hiçbir toplama girmez.
    /// </summary>
    public static bool IsMoneyMovement(PlannedActivityDto item) =>
        item.PlannedKind != PlannedActivityKind.SubscriptionTrialEnd;

    /// <summary>
    /// Karta yansıyacak harcama: kart taksidi ya da kart kaynaklı tekrarlayan
    /// gider. Banka ya da kasadan çıkış değildir.
    /// </summary>
    public static bool IsCardPosting(PlannedActivityDto item) =>
        IsOutgoingOrCardPosting(item) && !IsPaymentObligation(item);

    public static bool Matches(PlannedActivityDto item, PlannedTypeFilter type)
    {
        ArgumentNullException.ThrowIfNull(item);
        return type switch
        {
            PlannedTypeFilter.Recurring =>
                (item.PlannedKind == PlannedActivityKind.RecurringOccurrence && item.TaxKind is null) ||
                item.PlannedKind == PlannedActivityKind.SubscriptionTrialEnd,
            PlannedTypeFilter.Statement => item.PlannedKind == PlannedActivityKind.CardStatement,
            PlannedTypeFilter.Installment => item.PlannedKind == PlannedActivityKind.CardInstallment,
            PlannedTypeFilter.Payable => item.PlannedKind is PlannedActivityKind.DebtInstallment
                or PlannedActivityKind.PayableObligation or PlannedActivityKind.CounterpartyPayableDue,
            PlannedTypeFilter.Receivable => item.PlannedKind is PlannedActivityKind.ReceivableInstallment
                or PlannedActivityKind.ReceivableObligation or PlannedActivityKind.CounterpartyReceivableDue,
            PlannedTypeFilter.Tax => item.TaxKind is not null,
            _ => true
        };
    }

    public static PlannedActivityTiming Classify(DateOnly dueDate, DateOnly asOfDate)
    {
        if (dueDate < asOfDate) return PlannedActivityTiming.Overdue;
        return dueDate == asOfDate
            ? PlannedActivityTiming.Today
            : PlannedActivityTiming.Upcoming;
    }
}
