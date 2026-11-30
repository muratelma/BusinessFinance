using BusinessFinance.Api.Contracts;

namespace BusinessFinance.Api.Features.FinancialActivities;

public sealed record FinancialActivityResponse(
    Guid ActivityId,
    string ActivityKind,
    string Effect,
    string SourceGroup,
    string Origin,
    string Status,
    string ActivityDate,
    string Amount,
    string Currency,
    string Title,
    string? Description,
    Guid? CategoryId,
    string? CategoryName,
    Guid? SourceId,
    string? SourceName,
    Guid? DestinationId,
    string? DestinationName,
    DateTimeOffset? CancelledAtUtc,

    // Kaydın kapsamı; transfer ve kart ödemesinde boş, çünkü ikisi de
    // gelir/gider raporuna sıfır etki eder ve kapsam taşımaz.
    string? Scope,
    bool CanCancel,
    bool SupportsAttachments,

    /// <summary>
    /// Borç taksidinin anapara ve faiz payı; diğer türlerde <c>null</c>.
    /// Ayrı bir hareket değil, bu hareketin bölünmesidir:
    /// <c>principalPortion + interestPortion = amount</c>.
    /// </summary>
    string? PrincipalPortion,

    /// <inheritdoc cref="PrincipalPortion" />
    string? InterestPortion,

    /// <summary>
    /// Kaydın geldiği POS'un adı (POS satışı ve yatışı); POS seçilmeden
    /// girilende ve karışık yatışta <c>null</c>.
    /// </summary>
    string? ChannelName = null,

    /// <summary>
    /// Kaydın parçası olan gider: POS satışında komisyon, yatışta kesinti.
    /// Ayrı satır değildir; sıfırsa <c>null</c>. <c>amount</c> ondan
    /// etkilenmez.
    /// </summary>
    string? FeeAmount = null,

    /// <summary>POS satışında hesaba geçecek (ya da geçmiş) net tutar.</summary>
    string? NetAmount = null,

    /// <summary>POS satışında paranın beklendiği gün.</summary>
    string? ExpectedTransferDate = null,

    /// <summary>POS satışında paranın hesaba geçtiği gün; yoldaysa <c>null</c>.</summary>
    string? TransferredOn = null,

    /// <summary>Yatışın kapattığı tahsilat sayısı.</summary>
    int? SettlementCount = null,

    /// <summary>
    /// Cari ve yükümlülük kayıtlarında yön: <c>receivable</c> ya da
    /// <c>payable</c>; diğer türlerde <c>null</c>.
    /// </summary>
    string? Direction = null,
    // Kaydın bağlı olduğu gün sonu: gün sonunun yazdığı (`origin: day-close`)
    // ya da saydığı (tek tek girilmiş ve tutardan düşülmüş) kayıtta doludur.
    // İkisi de tek başına iptal edilemez.
    Guid? DayCloseId = null,

    /// <summary>
    /// Faturanın ya da kayıtlı alım/satış borcunun indirimi. Satırın tutarı
    /// indirim düşülmüş bedeldir; indirim tutarın altında yazılır. Yoksa <c>null</c>.
    /// </summary>
    string? DiscountAmount = null,

    /// <summary>
    /// Kişinin hesabındaki satış ya da alımla birlikte yazılmış peşin tutar;
    /// iptalde `?withPaidNow=true` onu da iptal eder. Yoksa <c>null</c>.
    /// </summary>
    string? PaidNowAmount = null,

    /// <summary>Satırın kişisi; kişisiz kayıtta ve diğer türlerde <c>null</c>.</summary>
    string? CounterpartyName = null,

    /// <summary>Taksitli kaydın taksit sayısı.</summary>
    int? InstallmentCount = null,

    /// <summary>Ödeme tek taksidi kapattıysa o taksidin sırası.</summary>
    int? InstallmentNumber = null,

    /// <summary>Bu ödemeyle birlikte kapanmış taksit sayısı.</summary>
    int? InstallmentsClosed = null,

    /// <summary>Abonelik planından gelen kayıtta hizmetin anahtarı.</summary>
    string? ServiceKey = null,

    /// <summary>Avans olarak yazılmış tahsilat ya da ödeme.</summary>
    bool IsAdvance = false,

    /// <summary>Banka kredisinin açılışı ya da taksidi.</summary>
    bool IsCredit = false,

    /// <summary>Peşin tahsilat/ödemenin bağlı olduğu satış ya da alım: adı ve günü.</summary>
    string? PaidWithTitle = null,
    string? PaidWithDate = null);

/// <summary>
/// Bir hareketten hemen sonra hesabın bakiyesi ya da kartın borcu.
/// <c>holder</c>: <c>account</c>, <c>credit-card</c>, <c>counterparty</c>
/// (karşı tarafın açık cari bakiyesi) ya da <c>debt</c> (borcun kalan tutarı).
/// <c>change</c>: hareketin bu bakiyeye ne yaptığı — <c>increased</c>,
/// <c>decreased</c> ya da <c>unchanged</c> (POS satışı: para henüz yolda).
/// <c>availableLimit</c> yalnız kartta, <c>side</c> yalnız cari ve borçta
/// dolar: <c>receivable</c>, <c>payable</c> ya da <c>settled</c>.
/// <c>previousSide</c> yalnız caride: hareketten hemen önceki taraf.
/// </summary>
public sealed record ActivityBalanceResponse(
    string Holder,
    Guid Id,
    string Name,
    string Balance,
    string Currency,
    string Change,
    string? AvailableLimit = null,
    string? Side = null,
    string? PreviousSide = null);

/// <summary>
/// Hareketin hesabı ya da kartı yoksa, iptal edilmişse ya da ne zaman
/// girildiği bilinmiyorsa (giriş anı tutulmadan önce yazılmış kayıt) liste
/// boştur.
/// </summary>
public sealed record ActivityBalanceListResponse(
    IReadOnlyList<ActivityBalanceResponse> Items);

public sealed record FinancialActivityListResponse(
    IReadOnlyList<FinancialActivityResponse> Items,
    PaginationMetadata Pagination);
