using BusinessFinance.Api.Features.Cash;

namespace BusinessFinance.Api.Features.CashRegister;

/// <summary>
/// Kurulum: ya var olan nakit hesap (<c>accountId</c>) ya da yeni kasanın
/// açılış tutarı (<c>openingBalance</c>, dört ondalıklı metin); ikisi birden
/// değil. <c>name</c> yalnız yeni kasada ve isteğe bağlı (boşsa <c>Kasa</c>).
/// </summary>
public sealed record SetUpCashRegisterRequest(
    Guid? AccountId = null,
    string? OpeningBalance = null,
    string? Name = null);

public sealed record CashRegisterAccountResponse(
    Guid Id,
    string Name,
    string Balance,
    string? DefaultScope,
    string Currency);

public sealed record CashRegisterCandidateResponse(
    Guid Id,
    string Name,
    string Balance,
    string? DefaultScope);

/// <remarks>
/// <c>adjustmentKind</c>: <c>income</c>, <c>expense</c>, <c>tookForMyself</c>;
/// fark için duran kayıt yoksa boş.
/// </remarks>
public sealed record CashRegisterCountSummaryResponse(
    Guid Id,
    string Counted,
    string? Expected,
    string? Difference,
    string AdjustmentStatus,
    string? AdjustmentKind);

public sealed record CashRegisterRecentDayResponse(
    string Date,
    string ClosingBalance,
    bool HasDayClose,
    CashRegisterCountSummaryResponse? Count);

public sealed record CashRegisterDayCloseStepResponse(
    bool IsDone,
    string CashTotal,
    string CardTotal,
    bool HasAnyDayClose,
    string Total,
    int? ZNumber);

public sealed record CashRegisterInTransitItemResponse(
    Guid SettlementId,
    string Kind,
    Guid? PosDefinitionId,
    string? PosName,
    string? BankKey,
    string? CounterpartyName,
    string AccountName,
    string SettlementDate,
    string ExpectedTransferDate,
    bool IsLate,
    string NetAmount,
    Guid? DayCloseId);

public sealed record CashRegisterDepositResponse(
    Guid Id,
    string Date,
    string Amount,
    string AccountName);

public sealed record CashRegisterInTransitResponse(
    string Total,
    int Count,
    IReadOnlyList<CashRegisterInTransitItemResponse> Items,
    CashRegisterDepositResponse? LastDeposit);

public sealed record CashRegisterOverviewResponse(
    string Today,
    CashRegisterAccountResponse? Register,
    IReadOnlyList<CashRegisterCandidateResponse> Candidates,
    CashCountTodayResponse? Count,
    IReadOnlyList<CashRegisterRecentDayResponse> RecentDays,
    CashRegisterDayCloseStepResponse DayClose,
    CashRegisterInTransitResponse InTransit,
    bool HasActivePos,
    string Currency);

public sealed record CashRegisterPosAmountResponse(
    Guid? PosDefinitionId,
    string? Name,
    string? BankKey,
    string Amount);

public sealed record CashRegisterMonthDayResponse(
    string Date,
    bool HasDayClose,
    string DayCloseTotal,
    string CashTotal,
    string CardTotal,
    IReadOnlyList<CashRegisterPosAmountResponse> Pos,
    CashRegisterCountSummaryResponse? Count);

public sealed record CashRegisterMonthTotalsResponse(
    int ElapsedDays,
    int DayCloseDays,
    int CountedDays,
    string DayCloseTotal,
    string DifferenceTotal,
    string ShortageTotal,
    string SurplusTotal);

public sealed record CashRegisterMonthResponse(
    string Month,
    CashRegisterAccountResponse Register,
    IReadOnlyList<CashRegisterMonthDayResponse> Days,
    CashRegisterMonthTotalsResponse Totals,
    string Currency);
