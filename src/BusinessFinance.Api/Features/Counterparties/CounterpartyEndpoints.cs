using BusinessFinance.Api.Contracts;
using BusinessFinance.Api.Features.Pos;
using BusinessFinance.Api.Errors;
using BusinessFinance.Application.Counterparties;
using BusinessFinance.Domain;

namespace BusinessFinance.Api.Features.Counterparties;

public static class CounterpartyEndpoints
{
    public static IEndpointRouteBuilder MapCounterpartyEndpoints(this IEndpointRouteBuilder endpoints)
    {
        var group = endpoints.MapGroup("/api/v1/counterparties")
            .WithTags("Counterparties")
            .RequireAuthorization();

        group.MapPost("/", CreateAsync)
            .WithName("CreateCounterparty")
            .Produces<CounterpartyResponse>(StatusCodes.Status201Created)
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status409Conflict);
        group.MapGet("/", ListAsync)
            .WithName("ListCounterparties")
            .Produces<CounterpartyListResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized);
        group.MapGet("/{counterpartyId:guid}/page", GetPageAsync)
            .WithName("GetCounterpartyPage")
            .Produces<CounterpartyPageResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound);
        group.MapGet("/{counterpartyId:guid}/running-balances", GetRunningBalancesAsync)
            .WithName("GetCounterpartyRunningBalances")
            .Produces<IReadOnlyList<CounterpartyRunningBalanceResponse>>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound);
        group.MapGet("/{counterpartyId:guid}", GetAsync)
            .WithName("GetCounterparty")
            .Produces<CounterpartyResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound);
        group.MapPut("/{counterpartyId:guid}", UpdateAsync)
            .WithName("UpdateCounterparty")
            .Produces<CounterpartyResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound)
            .ProducesProblem(StatusCodes.Status409Conflict);

        // Hareketi olan karşı taraf silinmez; 409 pasifleştirmeye yönlendirir.
        group.MapDelete("/{counterpartyId:guid}", DeleteAsync)
            .WithName("DeleteCounterparty")
            .Produces(StatusCodes.Status204NoContent)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound)
            .ProducesProblem(StatusCodes.Status409Conflict);
        group.MapPost("/{counterpartyId:guid}/charges", CreateChargeAsync)
            .WithName("CreateCounterpartyCharge")
            .Produces<CounterpartyChargeResponse>(StatusCodes.Status201Created)
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound)
            .ProducesProblem(StatusCodes.Status409Conflict);
        group.MapPost("/{counterpartyId:guid}/payments", CreatePaymentAsync)
            .WithName("CreateCounterpartyPayment")
            .Produces<CounterpartyPaymentResponse>(StatusCodes.Status201Created)
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound);

        // İptal, kart tarafındaki desenin aynısı: kayıt kendi köküyle
        // adreslenir, karşı tarafın altında değil.
        endpoints.MapGet("/api/v1/counterparty-charges/{chargeId:guid}/status", GetChargeStatusAsync)
            .WithName("GetCounterpartyChargeStatus")
            .RequireAuthorization()
            .Produces<CounterpartyChargeStatusResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound);
        endpoints.MapDelete("/api/v1/counterparty-charges/{chargeId:guid}", CancelChargeAsync)
            .WithName("CancelCounterpartyCharge")
            .RequireAuthorization()
            .Produces<CounterpartyChargeResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound);
        group.MapPut("/{counterpartyId:guid}/opening-balance", SetOpeningBalanceAsync)
            .WithName("SetCounterpartyOpeningBalance")
            .Produces<CounterpartyResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound);
        endpoints.MapPost("/api/v1/counterparty-charges/{chargeId:guid}/discounts", ApplyDiscountAsync)
            .WithName("ApplyCounterpartyChargeDiscount")
            .RequireAuthorization()
            .Produces<CounterpartyChargeResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status400BadRequest)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound)
            .ProducesProblem(StatusCodes.Status409Conflict);
        endpoints.MapDelete(
                "/api/v1/counterparty-charges/{chargeId:guid}/discounts/{discountId:guid}", ReverseDiscountAsync)
            .WithName("ReverseCounterpartyChargeDiscount")
            .RequireAuthorization()
            .Produces<CounterpartyChargeResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound)
            .ProducesProblem(StatusCodes.Status409Conflict);
        endpoints.MapDelete("/api/v1/counterparty-payments/{paymentId:guid}", CancelPaymentAsync)
            .WithName("CancelCounterpartyPayment")
            .RequireAuthorization()
            .Produces<CounterpartyPaymentResponse>(StatusCodes.Status200OK)
            .ProducesProblem(StatusCodes.Status401Unauthorized)
            .ProducesProblem(StatusCodes.Status404NotFound);

        return endpoints;
    }

    private static async Task<IResult> CreateAsync(
        CreateCounterpartyRequest request,
        CreateCounterpartyUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        if (!FinanceContract.TryParseOptionalScope(request.Scope, out var scope))
        {
            return InvalidScope(httpContext);
        }

        var result = await useCase.ExecuteAsync(
            new CreateCounterpartyCommand(request.Name, request.Note, scope), cancellationToken);
        if (!result.IsSuccess)
        {
            return result.Error.ToProblemResult(httpContext);
        }

        var response = ToResponse(result.Value);
        return Results.Created($"/api/v1/counterparties/{response.Id}", response);
    }

    private static async Task<IResult> ListAsync(
        ListCounterpartiesUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken,
        string? balance = null,
        bool? isActive = null,
        string? asOfDate = null)
    {
        if (!TryParseFilter(balance, out var filter))
        {
            return ApiProblemResults.Validation(
                httpContext,
                "Balance filter must be all, open or settled.",
                "counterparties.invalid_balance_filter");
        }

        if (!TryParseOptionalAsOfDate(asOfDate, httpContext, out var parsedAsOfDate, out var dateError))
        {
            return dateError!;
        }

        var result = await useCase.ExecuteAsync(
            filter, isActive, parsedAsOfDate, cancellationToken);
        return result.IsSuccess
            ? Results.Ok(new CounterpartyListResponse([.. result.Value.Select(ToResponse)]))
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> GetAsync(
        Guid counterpartyId,
        GetCounterpartyUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken,
        string? asOfDate = null)
    {
        if (!TryParseOptionalAsOfDate(
                asOfDate, httpContext, out var parsedAsOfDate, out var dateError))
        {
            return dateError!;
        }

        var result = await useCase.ExecuteAsync(
            counterpartyId, parsedAsOfDate, cancellationToken);
        return result.IsSuccess
            ? Results.Ok(ToResponse(result.Value))
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> UpdateAsync(
        Guid counterpartyId,
        UpdateCounterpartyRequest request,
        UpdateCounterpartyUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        if (!FinanceContract.TryParseOptionalScope(request.Scope, out var scope))
        {
            return InvalidScope(httpContext);
        }

        var result = await useCase.ExecuteAsync(
            new UpdateCounterpartyCommand(
                counterpartyId, request.Name, request.Note, request.IsActive, scope),
            cancellationToken);
        return result.IsSuccess
            ? Results.Ok(ToResponse(result.Value))
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> DeleteAsync(
        Guid counterpartyId,
        DeleteCounterpartyUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        var result = await useCase.ExecuteAsync(counterpartyId, cancellationToken);
        return result.IsSuccess
            ? Results.NoContent()
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> CreateChargeAsync(
        Guid counterpartyId,
        CreateCounterpartyChargeRequest request,
        CreateCounterpartyChargeUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        if (!TryParseDirection(request.Direction, out var direction))
        {
            return InvalidDirection(httpContext);
        }

        if (!TryValidateMoney(request.Amount, request.Currency, httpContext, out var amount, out var error))
        {
            return error!;
        }

        if (!FinanceContract.TryParseDate(request.ChargeDate, out var chargeDate))
        {
            return ApiProblemResults.Validation(
                httpContext,
                "Charge date must use the yyyy-MM-dd format.",
                "counterparties.invalid_date");
        }

        if (!FinanceContract.TryParseOptionalScope(request.Scope, out var scope))
        {
            return ApiProblemResults.Validation(
                httpContext,
                "Scope must be business, personal or empty.",
                "counterparties.invalid_scope");
        }

        DateOnly? dueDate = null;
        if (!string.IsNullOrWhiteSpace(request.DueDate))
        {
            if (!FinanceContract.TryParseDate(request.DueDate, out var parsedDueDate))
            {
                return ApiProblemResults.Validation(
                    httpContext,
                    "Due date must use the yyyy-MM-dd format or be empty.",
                    "counterparties.invalid_due_date");
            }

            dueDate = parsedDueDate;
        }

        CounterpartyPaidNow? paidNow = null;
        if (request.PaidNow is CounterpartyPaidNowRequest paidNowRequest)
        {
            if (!TryValidateMoney(
                    paidNowRequest.Amount, request.Currency, httpContext, out var paidNowAmount, out var paidNowError))
            {
                return paidNowError!;
            }

            paidNow = new CounterpartyPaidNow(paidNowAmount, paidNowRequest.AccountId);
        }

        var result = await useCase.ExecuteAsync(
            new CreateCounterpartyChargeCommand(
                counterpartyId,
                direction,
                amount,
                CurrencyCode.TRY,
                request.CategoryId,
                scope,
                chargeDate,
                request.Description,
                dueDate,
                request.ClientRequestId,
                paidNow),
            cancellationToken);
        if (!result.IsSuccess)
        {
            return result.Error.ToProblemResult(httpContext);
        }

        var response = ToChargeResponse(result.Value);
        return Results.Created($"/api/v1/counterparty-charges/{response.Id}", response);
    }

    private static async Task<IResult> CreatePaymentAsync(
        Guid counterpartyId,
        CreateCounterpartyPaymentRequest request,
        CreateCounterpartyPaymentUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        if (!TryParseDirection(request.Direction, out var direction))
        {
            return InvalidDirection(httpContext);
        }

        if (!TryValidateMoney(request.Amount, request.Currency, httpContext, out var amount, out var error))
        {
            return error!;
        }

        if (!FinanceContract.TryParseDate(request.PaymentDate, out var paymentDate))
        {
            return ApiProblemResults.Validation(
                httpContext,
                "Payment date must use the yyyy-MM-dd format.",
                "counterparties.invalid_date");
        }

        if (!CardCollectionRequests.TryParse(
                request.Card, httpContext, out var card, out var cardError))
        {
            return cardError!;
        }

        var result = await useCase.ExecuteAsync(
            new CreateCounterpartyPaymentCommand(
                counterpartyId,
                request.AccountId,
                direction,
                amount,
                CurrencyCode.TRY,
                paymentDate,
                request.Description,
                card,
                request.ClientRequestId,
                request.CreditCardId,
                request.CloseRemainderAsDiscount,
                request.IsAdvance),
            cancellationToken);
        if (!result.IsSuccess)
        {
            return result.Error.ToProblemResult(httpContext);
        }

        var response = ToPaymentResponse(result.Value);
        return Results.Created($"/api/v1/counterparty-payments/{response.Id}", response);
    }

    private static async Task<IResult> ApplyDiscountAsync(
        Guid chargeId,
        CounterpartyChargeDiscountRequest request,
        ApplyCounterpartyChargeDiscountUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        if (!FinanceContract.TryParseAmount(request.Amount, out var amount) ||
            !FinanceContract.TryParseDate(request.DiscountDate, out var date))
        {
            return ApiProblemResults.Validation(
                httpContext,
                "Amount must be a decimal string and discountDate must use the yyyy-MM-dd format.",
                "counterparties.validation");
        }

        var result = await useCase.ExecuteAsync(
            new ApplyCounterpartyChargeDiscountCommand(chargeId, amount, date, request.ClientRequestId),
            cancellationToken);
        return result.IsSuccess
            ? Results.Ok(ToChargeResponse(result.Value))
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> ReverseDiscountAsync(
        Guid chargeId,
        Guid discountId,
        ReverseCounterpartyChargeDiscountUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        var result = await useCase.ExecuteAsync(chargeId, discountId, cancellationToken);
        return result.IsSuccess
            ? Results.Ok(ToChargeResponse(result.Value))
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> SetOpeningBalanceAsync(
        Guid counterpartyId,
        CounterpartyOpeningBalanceRequest request,
        SetCounterpartyOpeningBalanceUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        if (!FinanceContract.TryParseAmount(request.Receivable, out var receivable) ||
            !FinanceContract.TryParseAmount(request.Payable, out var payable))
        {
            return ApiProblemResults.Validation(
                httpContext,
                "Receivable and payable must be decimal strings.",
                "counterparties.validation");
        }

        var result = await useCase.ExecuteAsync(
            new SetCounterpartyOpeningBalanceCommand(counterpartyId, receivable, payable), cancellationToken);
        return result.IsSuccess
            ? Results.Ok(ToResponse(result.Value))
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> CancelChargeAsync(
        Guid chargeId,
        CancelCounterpartyChargeUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken,
        bool withPaidNow = false)
    {
        var result = await useCase.ExecuteAsync(chargeId, cancellationToken, withPaidNow);
        return result.IsSuccess
            ? Results.Ok(ToChargeResponse(result.Value))
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> CancelPaymentAsync(
        Guid paymentId,
        CancelCounterpartyPaymentUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        var result = await useCase.ExecuteAsync(paymentId, cancellationToken);
        return result.IsSuccess
            ? Results.Ok(ToPaymentResponse(result.Value))
            : result.Error.ToProblemResult(httpContext);
    }

    private static bool TryParseFilter(string? value, out CounterpartyBalanceFilter filter)
    {
        filter = CounterpartyBalanceFilter.All;
        if (string.IsNullOrWhiteSpace(value))
        {
            return true;
        }

        switch (value.Trim().ToLowerInvariant())
        {
            case "all":
                filter = CounterpartyBalanceFilter.All;
                return true;
            case "open":
                filter = CounterpartyBalanceFilter.Open;
                return true;
            case "settled":
                filter = CounterpartyBalanceFilter.Settled;
                return true;
            default:
                return false;
        }
    }

    private static bool TryParseOptionalAsOfDate(
        string? value,
        HttpContext httpContext,
        out DateOnly? asOfDate,
        out IResult? error)
    {
        asOfDate = null;
        error = null;
        if (string.IsNullOrWhiteSpace(value))
        {
            return true;
        }

        if (FinanceContract.TryParseDate(value, out var parsed))
        {
            asOfDate = parsed;
            return true;
        }

        error = ApiProblemResults.Validation(
            httpContext,
            "As-of date must use the yyyy-MM-dd format.",
            "counterparties.invalid_as_of_date");
        return false;
    }

    private static async Task<IResult> GetRunningBalancesAsync(
        Guid counterpartyId,
        GetCounterpartyRunningBalancesUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        var result = await useCase.ExecuteAsync(counterpartyId, cancellationToken);
        return result.IsSuccess
            ? Results.Ok(result.Value.Select(row =>
                new CounterpartyRunningBalanceResponse(row.Id, FinanceContract.Money(row.BalanceAfter))).ToArray())
            : result.Error.ToProblemResult(httpContext);
    }

    private static async Task<IResult> GetChargeStatusAsync(
        Guid chargeId,
        GetCounterpartyChargeStatusUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken,
        string? asOfDate = null)
    {
        if (!TryParseOptionalAsOfDate(asOfDate, httpContext, out var parsedAsOfDate, out var dateError))
        {
            return dateError!;
        }

        var result = await useCase.ExecuteAsync(chargeId, parsedAsOfDate, cancellationToken);
        if (!result.IsSuccess)
        {
            return result.Error.ToProblemResult(httpContext);
        }

        var status = result.Value;
        return Results.Ok(new CounterpartyChargeStatusResponse(
            status.DueDate is DateOnly due ? FinanceContract.Date(due) : null,
            FinanceContract.Money(status.Amount),
            FinanceContract.Money(status.Settled),
            FinanceContract.Money(status.Open)));
    }

    private static async Task<IResult> GetPageAsync(
        Guid counterpartyId,
        GetCounterpartyPageUseCase useCase,
        HttpContext httpContext,
        CancellationToken cancellationToken,
        string? asOfDate = null)
    {
        if (!TryParseOptionalAsOfDate(asOfDate, httpContext, out var parsedAsOfDate, out var dateError))
        {
            return dateError!;
        }

        var result = await useCase.ExecuteAsync(counterpartyId, parsedAsOfDate, cancellationToken);
        if (!result.IsSuccess)
        {
            return result.Error.ToProblemResult(httpContext);
        }

        var page = result.Value;
        return Results.Ok(new CounterpartyPageResponse(
            page.CounterpartyId,
            page.Name,
            page.Note,
            page.IsActive,
            FinanceContract.OptionalScopeValue(page.Scope),
            FinanceContract.Money(page.OpeningReceivable),
            FinanceContract.Money(page.OpeningPayable),
            FinanceContract.Money(page.OwedToYou),
            FinanceContract.Money(page.OwedByYou),
            FinanceContract.Money(page.OverdueReceivable),
            FinanceContract.Money(page.OverduePayable),
            page.NextReceivableDueDate is DateOnly nextReceivable ? FinanceContract.Date(nextReceivable) : null,
            FinanceContract.Money(page.NextReceivableDueAmount),
            page.NextPayableDueDate is DateOnly nextPayable ? FinanceContract.Date(nextPayable) : null,
            FinanceContract.Money(page.NextPayableDueAmount),
            new CounterpartyShortcutsResponse(
                FinanceContract.Money(page.Collect.Full), FinanceContract.Money(page.Collect.Overdue)),
            new CounterpartyShortcutsResponse(
                FinanceContract.Money(page.Pay.Full), FinanceContract.Money(page.Pay.Overdue)),
            [.. page.Records.Select(BusinessFinance.Api.Features.Debts.DebtEndpoints.ToBookItem)],
            [.. (page.OpenLines ?? []).Select(line => new CounterpartyOpenLineResponse(
                line.Id,
                line.Direction == DebtDirection.Receivable ? "receivable" : "payable",
                line.IsLoan ? "loan" : "charge",
                FinanceContract.Date(line.Date),
                line.DueDate is DateOnly due ? FinanceContract.Date(due) : null,
                FinanceContract.Money(line.Amount),
                FinanceContract.Money(line.Open),
                line.Description))],
            FinanceContract.Money(page.NetAmount),
            page.NetSide switch
            {
                DebtDirection.Receivable => "receivable",
                DebtDirection.Payable => "payable",
                _ => null
            }));
    }

    internal static bool TryParseDirection(string? value, out DebtDirection direction)
    {
        switch (value?.Trim().ToLowerInvariant())
        {
            case "payable":
                direction = DebtDirection.Payable;
                return true;
            case "receivable":
                direction = DebtDirection.Receivable;
                return true;
            default:
                direction = default;
                return false;
        }
    }

    private static IResult InvalidScope(HttpContext httpContext) =>
        ApiProblemResults.Validation(
            httpContext,
            "Scope must be business, personal or empty.",
            "counterparties.invalid_scope");

    internal static IResult InvalidDirection(HttpContext httpContext) =>
        ApiProblemResults.Validation(
            httpContext,
            "Direction must be payable or receivable.",
            "counterparties.invalid_direction");

    internal static bool TryValidateMoney(
        string? amountText,
        string? currency,
        HttpContext httpContext,
        out decimal amount,
        out IResult? error)
    {
        if (!FinanceContract.TryParseAmount(amountText, out amount))
        {
            error = ApiProblemResults.Validation(
                httpContext,
                "Amount must be a decimal string with at most four decimals.",
                "counterparties.invalid_amount");
            return false;
        }

        if (!string.Equals(currency, "TRY", StringComparison.OrdinalIgnoreCase))
        {
            error = ApiProblemResults.Validation(
                httpContext, "Only TRY is supported.", "counterparties.invalid_currency");
            return false;
        }

        error = null;
        return true;
    }

    internal static string DirectionValue(DebtDirection direction) =>
        direction == DebtDirection.Payable ? "payable" : "receivable";

    private static CounterpartyResponse ToResponse(CounterpartyDto counterparty) => new(
        counterparty.Id,
        counterparty.Name,
        counterparty.Note,
        counterparty.IsActive,
        FinanceContract.Money(counterparty.Receivable),
        FinanceContract.Money(counterparty.Payable),
        FinanceContract.Money(counterparty.OverdueReceivable),
        FinanceContract.Money(counterparty.OverduePayable),
        FinanceContract.Money(counterparty.NotOverdueReceivable),
        FinanceContract.Money(counterparty.NotOverduePayable),
        FinanceContract.Money(counterparty.Net),
        counterparty.IsSettled,
        FinanceContract.Money(counterparty.OwedToYou),
        FinanceContract.Money(counterparty.OwedByYou),
        FinanceContract.Money(counterparty.OpeningReceivable),
        FinanceContract.Money(counterparty.OpeningPayable),
        FinanceContract.OptionalScopeValue(counterparty.Scope));

    private static CounterpartyChargeResponse ToChargeResponse(CounterpartyChargeDto charge) => new(
        charge.Id,
        charge.CounterpartyId,
        charge.CategoryId,
        DirectionValue(charge.Direction),
        FinanceContract.Money(charge.Amount),
        charge.Currency.ToString(),
        FinanceContract.ScopeValue(charge.Scope),
        FinanceContract.Date(charge.ChargeDate),
        charge.Description,
        charge.IsCancelled,
        charge.DueDate is DateOnly dueDate ? FinanceContract.Date(dueDate) : null,
        FinanceContract.Money(charge.NetAmount),
        [.. charge.Discounts.Select(discount => new CounterpartyChargeDiscountResponse(
            discount.Id,
            FinanceContract.Money(discount.Amount),
            FinanceContract.Date(discount.DiscountDate),
            discount.IsCancelled))],
        charge.PaidNowPaymentId);

    private static CounterpartyPaymentResponse ToPaymentResponse(CounterpartyPaymentDto payment) => new(
        payment.Id,
        payment.CounterpartyId,
        payment.AccountId,
        DirectionValue(payment.Direction),
        FinanceContract.Money(payment.Amount),
        payment.Currency.ToString(),
        FinanceContract.Date(payment.PaymentDate),
        payment.Description,
        payment.IsCancelled,
        payment.PosSettlementId,
        payment.CreditCardId,
        FinanceContract.Money(payment.RemainderDiscount));
}
