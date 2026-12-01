using System.Globalization;
using BusinessFinance.Api.Contracts;
using BusinessFinance.Api.Errors;
using BusinessFinance.Api.Features.Cash;
using BusinessFinance.Api.Features.Pos;
using BusinessFinance.Application.CashRegister;
using BusinessFinance.Domain;

namespace BusinessFinance.Api.Features.CashRegister;

/// <summary>
/// Kasa sayfasının uçları (Aşama 06.3 Kasa K1): kurulum, sayfanın özeti ve
/// Günler takvimi. Kasanın işareti hesap uçlarındadır
/// (<c>PUT/DELETE /api/v1/accounts/{id}/cash-register</c>).
/// </summary>
public static class CashRegisterEndpoints
{
    public static IEndpointRouteBuilder MapCashRegisterEndpoints(this IEndpointRouteBuilder endpoints)
    {
        var group = endpoints
            .MapGroup("/api/v1/cash-register")
            .WithTags("CashRegister")
            .RequireAuthorization();

        group.MapPost("/", SetUpAsync)
            .WithName("SetUpCashRegister")
            .Produces<CashRegisterAccountResponse>()
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound)
            .ProducesProblem(StatusCodes.Status409Conflict);
        group.MapGet("/overview", GetOverviewAsync)
            .WithName("GetCashRegisterOverview")
            .Produces<CashRegisterOverviewResponse>()
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized);
        group.MapGet("/days", GetMonthAsync)
            .WithName("GetCashRegisterDays")
            .Produces<CashRegisterMonthResponse>()
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status409Conflict);
        return endpoints;
    }

    private static async Task<IResult> SetUpAsync(
        SetUpCashRegisterRequest request,
        SetUpCashRegisterUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        if (!FinanceContract.TryParseOptionalAmount(request.OpeningBalance, out var openingBalance) ||
            openingBalance < 0m)
        {
            return ApiProblemResults.Validation(
                httpContext,
                "Opening balance must be a non-negative value with at most four decimal places.",
                "cash_register.invalid_opening_balance");
        }

        var result = await useCase.ExecuteAsync(
            new SetUpCashRegisterCommand(request.AccountId, openingBalance, request.Name),
            cancellationToken);
        return result.IsSuccess
            ? Results.Ok(ToResponse(result.Value))
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> GetOverviewAsync(
        GetCashRegisterOverviewUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken,
        string? date = null)
    {
        // `date` cihazın takvim günüdür (isteğe bağlı); sayım kartıyla aynı
        // kural (`LocalDay`).
        DateOnly? day = null;
        if (date is not null)
        {
            if (!FinanceContract.TryParseDate(date, out var parsed))
            {
                return ApiProblemResults.Validation(
                    httpContext,
                    "Date must use the yyyy-MM-dd format.",
                    "cash_register.invalid_date");
            }

            day = parsed;
        }

        var result = await useCase.ExecuteAsync(day, cancellationToken);
        if (!result.IsSuccess)
        {
            return result.Error.ToProblemResult(httpContext);
        }

        var overview = result.Value;
        return Results.Ok(new CashRegisterOverviewResponse(
            FinanceContract.Date(overview.Today),
            overview.Register is null ? null : ToResponse(overview.Register),
            overview.Candidates
                .Select(candidate => new CashRegisterCandidateResponse(
                    candidate.Id,
                    candidate.Name,
                    FinanceContract.Money(candidate.Balance),
                    FinanceContract.OptionalScopeValue(candidate.DefaultScope)))
                .ToArray(),
            overview.Count is null ? null : CashCountEndpoints.ToTodayResponse(overview.Count),
            overview.RecentDays
                .Select(item => new CashRegisterRecentDayResponse(
                    FinanceContract.Date(item.Date),
                    FinanceContract.Money(item.ClosingBalance),
                    item.HasDayClose,
                    ToResponse(item.Count)))
                .ToArray(),
            new CashRegisterDayCloseStepResponse(
                overview.DayClose.IsDone,
                FinanceContract.Money(overview.DayClose.CashTotal),
                FinanceContract.Money(overview.DayClose.CardTotal),
                overview.DayClose.HasAnyDayClose,
                FinanceContract.Money(overview.DayClose.Total),
                overview.DayClose.ZNumber),
            new CashRegisterInTransitResponse(
                FinanceContract.Money(overview.InTransit.Total),
                overview.InTransit.Count,
                overview.InTransit.Items
                    .Select(item => new CashRegisterInTransitItemResponse(
                        item.SettlementId,
                        PosSettlementEndpoints.KindValue(item.Kind),
                        item.PosDefinitionId,
                        item.PosName,
                        item.BankKey,
                        item.CounterpartyName,
                        item.AccountName,
                        FinanceContract.Date(item.SettlementDate),
                        FinanceContract.Date(item.ExpectedTransferDate),
                        item.IsLate,
                        FinanceContract.Money(item.NetAmount),
                        item.DayCloseId))
                    .ToArray(),
                overview.InTransit.LastDeposit is { } deposit
                    ? new CashRegisterDepositResponse(
                        deposit.Id,
                        FinanceContract.Date(deposit.Date),
                        FinanceContract.Money(deposit.Amount),
                        deposit.AccountName)
                    : null),
            overview.HasActivePos,
            overview.Currency.ToString()));
    }

    private static async Task<IResult> GetMonthAsync(
        GetCashRegisterMonthUseCase useCase,
        TimeProvider timeProvider,
        HttpContext httpContext,
        CancellationToken cancellationToken,
        string? month = null)
    {
        var day = LocalDay.Today(timeProvider.GetUtcNow());
        if (month is not null)
        {
            if (!DateOnly.TryParseExact(
                    month, "yyyy-MM", CultureInfo.InvariantCulture, DateTimeStyles.None, out day))
            {
                return ApiProblemResults.Validation(
                    httpContext,
                    "Month must use the yyyy-MM format.",
                    "cash_register.invalid_month");
            }
        }

        var result = await useCase.ExecuteAsync(day, cancellationToken);
        if (!result.IsSuccess)
        {
            return result.Error.ToProblemResult(httpContext);
        }

        var value = result.Value;
        return Results.Ok(new CashRegisterMonthResponse(
            value.Month.ToString("yyyy-MM", CultureInfo.InvariantCulture),
            ToResponse(value.Register),
            value.Days
                .Select(item => new CashRegisterMonthDayResponse(
                    FinanceContract.Date(item.Date),
                    item.HasDayClose,
                    FinanceContract.Money(item.DayCloseTotal),
                    FinanceContract.Money(item.CashTotal),
                    FinanceContract.Money(item.CardTotal),
                    item.Pos
                        .Select(pos => new CashRegisterPosAmountResponse(
                            pos.PosDefinitionId,
                            pos.Name,
                            pos.BankKey,
                            FinanceContract.Money(pos.Amount)))
                        .ToArray(),
                    ToResponse(item.Count)))
                .ToArray(),
            new CashRegisterMonthTotalsResponse(
                value.Totals.ElapsedDays,
                value.Totals.DayCloseDays,
                value.Totals.CountedDays,
                FinanceContract.Money(value.Totals.DayCloseTotal),
                FinanceContract.Money(value.Totals.DifferenceTotal),
                FinanceContract.Money(value.Totals.ShortageTotal),
                FinanceContract.Money(value.Totals.SurplusTotal)),
            value.Currency.ToString()));
    }

    private static CashRegisterAccountResponse ToResponse(CashRegisterAccountDto account) => new(
        account.Id,
        account.Name,
        FinanceContract.Money(account.Balance),
        FinanceContract.OptionalScopeValue(account.DefaultScope),
        account.Currency.ToString());

    private static CashRegisterCountSummaryResponse? ToResponse(CashRegisterCountSummaryDto? count) =>
        count is null
            ? null
            : new CashRegisterCountSummaryResponse(
                count.Id,
                FinanceContract.Money(count.Counted),
                FinanceContract.OptionalMoney(count.Expected),
                FinanceContract.OptionalMoney(count.Difference),
                CashCountEndpoints.AdjustmentStatusValue(count.AdjustmentStatus),
                count.AdjustmentKind switch
                {
                    CashRegisterAdjustmentKind.Income => "income",
                    CashRegisterAdjustmentKind.Expense => "expense",
                    CashRegisterAdjustmentKind.TookForMyself => "tookForMyself",
                    _ => null,
                });
}
