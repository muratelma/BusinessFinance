using BusinessFinance.Application.Abstractions.Results;
using BusinessFinance.Application.Cash;
using BusinessFinance.Domain;

namespace BusinessFinance.Application.CashRegister;

/// <summary>
/// Kasanın kurulumu (KY2): var olan bir nakit hesabı kasa yapar ya da
/// <c>Kasa</c> adlı yeni bir nakit hesap açıp işaretler.
/// </summary>
/// <remarks>
/// Tam olarak biri gelir: <see cref="AccountId"/> ya da yeni hesabın açılış
/// tutarı (<see cref="OpeningBalance"/>). Var olan hesapta tutar sorulmaz;
/// bakiye kayıtlardan gelir. Yeni hesabın adı boşsa <c>Kasa</c>dır; işletmesi
/// olan kullanıcıda kapsamı <c>İşletme</c>, olmayanda boştur.
/// </remarks>
public sealed record SetUpCashRegisterCommand(
    Guid? AccountId,
    decimal? OpeningBalance,
    string? Name = null);

/// <summary>Kasa olarak işaretli hesap.</summary>
public sealed record CashRegisterAccountDto(
    Guid Id,
    string Name,
    decimal Balance,
    TransactionScope? DefaultScope,
    CurrencyCode Currency);

/// <summary>Kurulumda listelenen, kasa olabilecek hesap (etkin, şahsi olmayan nakit).</summary>
public sealed record CashRegisterCandidateDto(
    Guid Id,
    string Name,
    decimal Balance,
    TransactionScope? DefaultScope);

/// <summary>Bir sayımın farkını açıklayan kaydın türü.</summary>
public enum CashRegisterAdjustmentKind
{
    /// <summary>Fazla çıkan para gelir yazıldı.</summary>
    Income = 1,

    /// <summary>Eksik çıkan para gider yazıldı.</summary>
    Expense = 2,

    /// <summary><c>Kendime aldım</c>: şahsi hesaba aktarım ya da şahsi gider.</summary>
    TookForMyself = 3,
}

/// <summary>
/// Bir günün sayımı: sayılan, o an olması gereken ve fark. Fark sayım anının
/// gözleminden gelir; bugünkü bakiyeye karşı yeniden hesaplanmaz.
/// </summary>
public sealed record CashRegisterCountSummaryDto(
    Guid Id,
    decimal Counted,
    // Sayım anındaki beklenen tutar; alan eklenmeden önceki sayımda boş.
    decimal? Expected,
    // Sayılan − beklenen; artı fazla, eksi eksik.
    decimal? Difference,
    CashCountAdjustmentStatus AdjustmentStatus,
    // Fark için duran kaydın türü; kayıt yoksa ya da iptal edildiyse boş.
    CashRegisterAdjustmentKind? AdjustmentKind);

/// <summary>Kasa sayfasındaki eğrinin bir günü.</summary>
public sealed record CashRegisterRecentDayDto(
    DateOnly Date,
    // Günün sonunda kasada olması gereken (açılış + o gün dahil hareketler).
    decimal ClosingBalance,
    bool HasDayClose,
    CashRegisterCountSummaryDto? Count);

/// <summary>Bugünün gün sonu adımı.</summary>
public sealed record CashRegisterDayCloseStepDto(
    bool IsDone,
    // Günün nakit ve kartlı satış toplamı (yazılan + sayılan); gün sonu yoksa sıfır.
    decimal CashTotal,
    decimal CardTotal,
    // Kullanıcı hiç gün sonu girmiş mi (KY4: girmemişte kart uyarı değil davettir).
    bool HasAnyDayClose,
    // Nakit + kart; adım kutusu onu yazar (istemci toplamaz).
    decimal Total,
    // Ana gün sonunun Z numarası; yoksa boş.
    int? ZNumber);

/// <summary>Yoldaki (henüz hesaba geçmemiş) bir tahsilat.</summary>
public sealed record CashRegisterInTransitItemDto(
    Guid SettlementId,
    PosSettlementKind Kind,
    Guid? PosDefinitionId,
    string? PosName,
    // POS'un bankası (logo); bilinmiyorsa boş.
    string? BankKey,
    // Kartla tahsilde parayı ödeyen kişi; satışta boş.
    string? CounterpartyName,
    // Paranın geçeceği hesap.
    string AccountName,
    DateOnly SettlementDate,
    DateOnly ExpectedTransferDate,
    bool IsLate,
    // Hesaba geçecek tutar (brüt − komisyon).
    decimal NetAmount,
    // Tahsilatı üreten gün sonu; tek tek girilende boş.
    Guid? DayCloseId);

/// <summary>Son yatış: yolda para yokken ekran onu yazar.</summary>
public sealed record CashRegisterDepositDto(
    Guid Id,
    DateOnly Date,
    decimal Amount,
    string AccountName);

/// <summary>Bankadan gelecek para.</summary>
public sealed record CashRegisterInTransitDto(
    decimal Total,
    int Count,
    // Beklenen güne göre, en yakın önce.
    IReadOnlyList<CashRegisterInTransitItemDto> Items,
    CashRegisterDepositDto? LastDeposit);

/// <summary>
/// Kasa sayfasının tek okuması (05-PLAN §3.4).
/// </summary>
/// <remarks>
/// Kasa yoksa <see cref="Register"/> boştur, <see cref="Candidates"/> kurulum
/// ekranının listesidir ve kasaya bağlı alanlar boş gelir. Bankadan gelecek
/// para kasadan bağımsızdır ve her durumda dolar. İstemci hiçbir tutarı
/// hesaplamaz.
/// </remarks>
public sealed record CashRegisterOverviewDto(
    DateOnly Today,
    CashRegisterAccountDto? Register,
    IReadOnlyList<CashRegisterCandidateDto> Candidates,
    // Kasada olması gereken, bugünün girdi/çıktısı ve bugünkü sayım; kasa
    // yoksa boş.
    CashCountTodayDto? Count,
    // Son yedi gün, eskiden yeniye; bugün sonda. Kasa yoksa boş.
    IReadOnlyList<CashRegisterRecentDayDto> RecentDays,
    CashRegisterDayCloseStepDto DayClose,
    CashRegisterInTransitDto InTransit,
    bool HasActivePos,
    CurrencyCode Currency);

/// <summary>Bir günün kartlı satışının bir POS'a düşen kısmı.</summary>
public sealed record CashRegisterPosAmountDto(
    // POS seçilmeden girilmiş tahsilatta boş.
    Guid? PosDefinitionId,
    string? Name,
    string? BankKey,
    decimal Amount);

/// <summary>Günler takviminde gün sonu ya da sayımı olan bir gün.</summary>
public sealed record CashRegisterMonthDayDto(
    DateOnly Date,
    bool HasDayClose,
    // Gün sonu toplamı (nakit + kart; yazılan + sayılan).
    decimal DayCloseTotal,
    decimal CashTotal,
    decimal CardTotal,
    IReadOnlyList<CashRegisterPosAmountDto> Pos,
    CashRegisterCountSummaryDto? Count);

/// <summary>Ayın kutuları.</summary>
public sealed record CashRegisterMonthTotalsDto(
    // Ayın bugüne kadar geçen günleri (bugün dahil); gelecek ayda sıfır.
    int ElapsedDays,
    int DayCloseDays,
    int CountedDays,
    decimal DayCloseTotal,
    // Sayım farklarının toplamı (fazla − eksik) ve iki yönü ayrı.
    decimal DifferenceTotal,
    decimal ShortageTotal,
    decimal SurplusTotal);

/// <summary>Günler sayfasının okuması (05-PLAN §3.5).</summary>
public sealed record CashRegisterMonthDto(
    DateOnly Month,
    CashRegisterAccountDto Register,
    // Yalnız gün sonu ya da sayımı olan günler, eskiden yeniye.
    IReadOnlyList<CashRegisterMonthDayDto> Days,
    CashRegisterMonthTotalsDto Totals,
    CurrencyCode Currency);

/// <summary>Bir POS'un adı ve bankası; pasif POS dahil.</summary>
public sealed record CashRegisterPosDto(Guid Id, string Name, string? BankKey);

/// <summary>Kasanın okuma ve yazma kapısı.</summary>
public interface ICashRegisterRepository
{
    /// <summary>Kullanıcının kasası; yoksa boş.</summary>
    Task<Account?> FindRegisterAsync(Guid userId, bool track, CancellationToken cancellationToken);

    /// <summary>Kasa olabilecek hesaplar: etkin, şahsi olmayan nakit; ada göre.</summary>
    Task<IReadOnlyList<CashRegisterCandidateDto>> ListCandidatesAsync(
        Guid userId,
        CancellationToken cancellationToken);

    /// <summary>
    /// <paramref name="from"/>–<paramref name="to"/> arasındaki her günün
    /// sonunda hesapta olması gereken tutar (açılış dahil); hesap
    /// hareketlerinin tek listesinden (<c>AccountMovements</c>).
    /// </summary>
    Task<IReadOnlyDictionary<DateOnly, decimal>> ReadClosingBalancesAsync(
        Guid accountId,
        Guid userId,
        DateOnly from,
        DateOnly to,
        CancellationToken cancellationToken);

    Task<CashRegisterInTransitDto> ReadInTransitAsync(
        Guid userId,
        DateOnly today,
        CancellationToken cancellationToken);

    Task<bool> HasAnyDayCloseAsync(Guid userId, CancellationToken cancellationToken);

    Task<bool> HasActivePosAsync(Guid userId, CancellationToken cancellationToken);

    Task<IReadOnlyList<CashRegisterPosDto>> ListPosAsync(
        Guid userId,
        CancellationToken cancellationToken);

    /// <summary>
    /// Verilen fark kayıtlarından <c>Kendime aldım</c> olarak yazılmış
    /// (şahsi, standart açıklamalı) olanlar.
    /// </summary>
    Task<IReadOnlySet<Guid>> FindOwnerWithdrawalsAsync(
        Guid userId,
        IReadOnlyCollection<Guid> transactionIds,
        CancellationToken cancellationToken);

    /// <summary>
    /// İşi tek bir veritabanı işleminde çalıştırır: kasanın işareti iki yazmayla
    /// değişir (önce eskisi kalkar, sonra yenisi konur; tekil indeks) ve
    /// arada kalmamalıdır.
    /// </summary>
    Task RunInTransactionAsync(
        Func<CancellationToken, Task> work,
        CancellationToken cancellationToken);

    Task SaveAsync(CancellationToken cancellationToken);
}

public static class CashRegisterErrors
{
    public static readonly ApplicationError AuthenticationRequired = new(
        "authentication.required",
        "An authenticated user is required.",
        ApplicationErrorType.Unauthorized);

    /// <summary>Yalnız etkin nakit hesap kasa olabilir.</summary>
    public static readonly ApplicationError AccountNotCash = new(
        "cash_register.account_not_cash",
        "Only an active cash account can be the cash register.",
        ApplicationErrorType.Validation);

    /// <summary>Kasanın kapsamı şahsi olamaz (D1-d).</summary>
    public static readonly ApplicationError PersonalAccount = new(
        "cash_register.personal_account",
        "The cash register cannot be a personal account.",
        ApplicationErrorType.Conflict);

    /// <summary>Kurulum ya var olan hesabı ya da açılış tutarını alır, ikisini birden değil.</summary>
    public static readonly ApplicationError InvalidSetup = new(
        "cash_register.invalid_setup",
        "Send either an existing account or the opening amount of a new cash register.",
        ApplicationErrorType.Validation);

    public static readonly ApplicationError Missing = new(
        "cash_register.missing",
        "No account is marked as the cash register.",
        ApplicationErrorType.Conflict);

    public static readonly ApplicationError InvalidMonth = new(
        "cash_register.invalid_month",
        "The month must be given as yyyy-MM.",
        ApplicationErrorType.Validation);

    public static ApplicationError NotFound(Guid accountId) => new(
        "accounts.not_found",
        $"Account '{accountId}' was not found.",
        ApplicationErrorType.NotFound);

    public static ApplicationError Validation(string message) => new(
        "cash_register.validation",
        message,
        ApplicationErrorType.Validation);
}
