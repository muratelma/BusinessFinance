using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using BusinessFinance.Api.Features.Accounts;
using BusinessFinance.Api.Features.Authentication;
using BusinessFinance.Api.Features.Categories;
using BusinessFinance.Api.Features.CreditCards;
using BusinessFinance.Api.Features.FinancialActivities;
using BusinessFinance.Api.Features.RecurringTransactions;
using BusinessFinance.Api.Features.Reports;
using BusinessFinance.Api.Features.Transactions;

namespace BusinessFinance.Api.Tests.Features.Stage11;

public sealed class RecurringEndpointTests
{
    private const string Password = "Valid-Password-123!";

    [Fact]
    public async Task RecurringFlow_GeneratesOnceIsolatesUsersAndRealizesOnce()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "recurring-api-owner@example.test");
        using var other = await CreateAuthenticatedClientAsync(factory, "recurring-api-other@example.test");
        var account = await CreateAccountAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);
        var request = new CreateRecurringTransactionRequest(
            account.Id,
            category.Id,
            "100.5000",
            "TRY",
            "bill-payment",
            "business",
            "monthly",
            "2026-08-31",
            null,
            "clamp-to-last-day",
            "Synthetic rent");

        using var createResponse = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions", request);
        createResponse.EnsureSuccessStatusCode();
        var recurring = await createResponse.Content.ReadFromJsonAsync<RecurringTransactionResponse>();
        Assert.Equal("100.5000", recurring!.Amount);
        Assert.Equal("2026-08-31", recurring.NextOccurrenceDate);
        Assert.Equal("0.0000", (await GetReportAsync(owner)).TotalExpense);

        var generateRequest = new GenerateRecurringOccurrencesRequest("2026-08-31");
        using var firstGenerate = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions/occurrences/generate", generateRequest);
        using var retryGenerate = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions/occurrences/generate", generateRequest);
        firstGenerate.EnsureSuccessStatusCode();
        retryGenerate.EnsureSuccessStatusCode();
        var first = await firstGenerate.Content.ReadFromJsonAsync<GenerateRecurringOccurrencesResponse>();
        var retry = await retryGenerate.Content.ReadFromJsonAsync<GenerateRecurringOccurrencesResponse>();
        var occurrence = Assert.Single(first!.GeneratedOccurrences);
        Assert.Empty(retry!.GeneratedOccurrences);
        Assert.Equal("planned", occurrence.Status);
        Assert.Equal("0.0000", (await GetReportAsync(owner)).TotalExpense);

        var otherOccurrences = await other.GetFromJsonAsync<RecurringOccurrenceListResponse>(
            "/api/v1/recurring-transactions/occurrences");
        Assert.Empty(otherOccurrences!.Items);

        using var realize = await owner.PostAsync(
            $"/api/v1/recurring-transactions/occurrences/{occurrence.Id}/realize", null);
        using var realizeRetry = await owner.PostAsync(
            $"/api/v1/recurring-transactions/occurrences/{occurrence.Id}/realize", null);
        realize.EnsureSuccessStatusCode();
        realizeRetry.EnsureSuccessStatusCode();
        var realizeResult = await realize.Content.ReadFromJsonAsync<RealizeRecurringOccurrenceResponse>();
        var retried = await realizeRetry.Content.ReadFromJsonAsync<RealizeRecurringOccurrenceResponse>();

        Assert.Equal("account", realizeResult!.SourceType);
        Assert.Null(realizeResult.Charge);
        var transaction = realizeResult.Transaction!;
        Assert.Equal(transaction.Id, retried!.Transaction!.Id);
        Assert.Equal("expense", transaction.Type);
        Assert.Equal("100.5000", (await GetReportAsync(owner)).TotalExpense);
        var occurrences = await owner.GetFromJsonAsync<RecurringOccurrenceListResponse>(
            "/api/v1/recurring-transactions/occurrences");
        var realized = Assert.Single(occurrences!.Items);
        Assert.Equal("realized", realized.Status);
        Assert.Equal(transaction.Id, realized.BudgetTransactionId);
    }

    [Fact]
    public async Task OccurrenceLimitedPlan_GeneratesTwelveThenCompletesAndRetryIsEmpty()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(
            factory,
            "recurring-limited-owner@example.test");
        var account = await CreateAccountAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);
        var request = new CreateRecurringTransactionRequest(
            account.Id,
            category.Id,
            "100.0000",
            "TRY",
            "expense",
            "business",
            "monthly",
            "2026-01-01",
            null,
            "clamp-to-last-day",
            "Twelve month contract",
            OccurrenceLimit: 12);

        using var createResponse = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions",
            request);
        createResponse.EnsureSuccessStatusCode();
        var created = await createResponse.Content
            .ReadFromJsonAsync<RecurringTransactionResponse>();
        Assert.Equal(12, created!.OccurrenceLimit);
        Assert.Equal(0, created.GeneratedOccurrenceCount);

        var generateRequest = new GenerateRecurringOccurrencesRequest("2027-01-01");
        using var generatedResponse = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions/occurrences/generate",
            generateRequest);
        using var retryResponse = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions/occurrences/generate",
            generateRequest);
        generatedResponse.EnsureSuccessStatusCode();
        retryResponse.EnsureSuccessStatusCode();

        var generated = await generatedResponse.Content
            .ReadFromJsonAsync<GenerateRecurringOccurrencesResponse>();
        var retry = await retryResponse.Content
            .ReadFromJsonAsync<GenerateRecurringOccurrencesResponse>();
        Assert.Equal(12, generated!.GeneratedOccurrences.Count);
        Assert.Empty(retry!.GeneratedOccurrences);

        var plans = await owner.GetFromJsonAsync<RecurringTransactionListResponse>(
            "/api/v1/recurring-transactions");
        var completed = Assert.Single(plans!.Items);
        Assert.False(completed.IsActive);
        Assert.Null(completed.NextOccurrenceDate);
        Assert.Equal(12, completed.GeneratedOccurrenceCount);
    }

    [Fact]
    public async Task Create_WithNumericEnumLikeValues_IsRejected()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var client = await CreateAuthenticatedClientAsync(factory, "recurring-invalid@example.test");
        var account = await CreateAccountAsync(client);
        var category = await GetExpenseCategoryAsync(client);

        using var response = await client.PostAsJsonAsync(
            "/api/v1/recurring-transactions",
            new CreateRecurringTransactionRequest(
                account.Id,
                category.Id,
                "10",
                "TRY",
                "3",
                "business",
                "3",
                "2026-08-31",
                null,
                "1",
                null));

        Assert.Equal(System.Net.HttpStatusCode.BadRequest, response.StatusCode);
    }

    /// <summary>
    /// End to end for a credit-card subscription: the plan is created against a card,
    /// generation produces a card-sourced occurrence, and realizing it yields a card
    /// charge instead of a budget transaction. The charge is an expense, so the monthly
    /// report moves — but it must move exactly once.
    /// </summary>
    [Fact]
    public async Task CardRecurringFlow_RealizesIntoCardChargeAndCountsExpenseOnce()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(
            factory, "recurring-card-owner@example.test");
        var card = await CreateCardAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);

        using var createResponse = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions",
            CardPlanRequest(card.Id, category.Id, "bill-payment"));
        createResponse.EnsureSuccessStatusCode();
        var plan = await createResponse.Content.ReadFromJsonAsync<RecurringTransactionResponse>();
        Assert.Equal("credit-card", plan!.SourceType);
        Assert.Equal(card.Id, plan.CreditCardId);
        Assert.Null(plan.AccountId);

        using var generate = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions/occurrences/generate",
            new GenerateRecurringOccurrencesRequest("2026-08-31"));
        generate.EnsureSuccessStatusCode();
        var generated = await generate.Content.ReadFromJsonAsync<GenerateRecurringOccurrencesResponse>();
        var occurrence = Assert.Single(generated!.GeneratedOccurrences);
        Assert.Equal("credit-card", occurrence.SourceType);
        Assert.Equal(card.Id, occurrence.CreditCardId);

        using var realize = await owner.PostAsync(
            $"/api/v1/recurring-transactions/occurrences/{occurrence.Id}/realize", null);
        using var realizeRetry = await owner.PostAsync(
            $"/api/v1/recurring-transactions/occurrences/{occurrence.Id}/realize", null);
        realize.EnsureSuccessStatusCode();
        realizeRetry.EnsureSuccessStatusCode();
        var realized = await realize.Content.ReadFromJsonAsync<RealizeRecurringOccurrenceResponse>();
        var retried = await realizeRetry.Content.ReadFromJsonAsync<RealizeRecurringOccurrenceResponse>();

        Assert.Equal("credit-card", realized!.SourceType);
        Assert.Null(realized.Transaction);
        Assert.Equal(realized.Charge!.Id, retried!.Charge!.Id);
        Assert.Equal("149.9000", realized.Charge.Amount);
        Assert.Equal("149.9000", (await GetReportAsync(owner)).TotalExpense);

        var occurrences = await owner.GetFromJsonAsync<RecurringOccurrenceListResponse>(
            "/api/v1/recurring-transactions/occurrences");
        var stored = Assert.Single(occurrences!.Items);
        Assert.Equal("realized", stored.Status);
        Assert.Equal(realized.Charge.Id, stored.CreditCardChargeId);
        Assert.Null(stored.BudgetTransactionId);
    }

    [Fact]
    public async Task CardRecurringPlan_WithIncomeKind_IsRejected()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(
            factory, "recurring-card-income@example.test");
        var card = await CreateCardAsync(owner);
        var categories = await owner.GetFromJsonAsync<CategoryListResponse>(
            "/api/v1/categories?type=income");

        using var response = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions",
            CardPlanRequest(card.Id, categories!.Items.First(item => item.DefaultScope == "business").Id, "income"));

        Assert.Equal(System.Net.HttpStatusCode.BadRequest, response.StatusCode);
        var problem = await response.Content.ReadFromJsonAsync<System.Text.Json.Nodes.JsonObject>();
        Assert.Equal(
            "recurring.income_card_source_not_supported",
            problem!["code"]!.GetValue<string>());
    }

    /// <summary>
    /// A pre-Stage-12.5 client sends no source type and only an account id.
    /// </summary>
    [Fact]
    public async Task RecurringPlan_WithoutSourceType_StillCreatesAnAccountPlan()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(
            factory, "recurring-legacy-client@example.test");
        var account = await CreateAccountAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);

        using var response = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions",
            new CreateRecurringTransactionRequest(
                account.Id, category.Id, "100.5000", "TRY", "bill-payment", "business", "monthly",
                "2026-08-31", null, "clamp-to-last-day", "Legacy client"));

        response.EnsureSuccessStatusCode();
        var plan = await response.Content.ReadFromJsonAsync<RecurringTransactionResponse>();
        Assert.Equal("account", plan!.SourceType);
        Assert.Equal(account.Id, plan.AccountId);
        Assert.Null(plan.CreditCardId);
    }

    /// <summary>
    /// A due date nobody generated an occurrence for is realized in one call, and
    /// the same call twice still produces one movement.
    /// </summary>
    /// <remarks>
    /// <para>
    /// The planned view projects dates from the schedule long before anyone
    /// generates their occurrence rows. Those rows used to carry no target id at
    /// all, so the screen drew a permanently disabled action and the only way
    /// forward was a "generate" button on a different screen. Generating is
    /// bookkeeping the system needs for idempotency; the decision is to realize.
    /// </para>
    /// <para>
    /// Dates are relative to today on purpose: the rule under test is "has the
    /// day come", and a hard-coded date would stop testing it the moment it
    /// passes.
    /// </para>
    /// </remarks>
    [Fact]
    public async Task RealizeDue_UngeneratedDate_RealizesOnceAndRefusesTheFuture()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(
            factory, "recurring-realize-due@example.test");
        using var stranger = await CreateAuthenticatedClientAsync(
            factory, "recurring-realize-due-other@example.test");
        var account = await CreateAccountAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);

        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var dueDate = today.AddDays(-1);
        using var createResponse = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions",
            new CreateRecurringTransactionRequest(
                account.Id,
                category.Id,
                "250.0000",
                "TRY",
                "bill-payment",
                "business",
                "monthly",
                dueDate.ToString("yyyy-MM-dd"),
                null,
                "clamp-to-last-day",
                "Synthetic subscription"));
        createResponse.EnsureSuccessStatusCode();
        var plan = await createResponse.Content.ReadFromJsonAsync<RecurringTransactionResponse>();

        // Nobody generated anything: the list is empty right up to the call.
        using var beforeResponse = await owner.GetAsync(
            "/api/v1/recurring-transactions/occurrences");
        beforeResponse.EnsureSuccessStatusCode();
        var before = await beforeResponse.Content
            .ReadFromJsonAsync<RecurringOccurrenceListResponse>();
        Assert.Empty(before!.Items);

        var realizePath =
            $"/api/v1/recurring-transactions/{plan!.Id}/occurrences/realize";
        var realizeRequest = new RealizeDueRecurringRequest(
            dueDate.ToString("yyyy-MM-dd"));

        using var first = await owner.PostAsJsonAsync(realizePath, realizeRequest);
        using var second = await owner.PostAsJsonAsync(realizePath, realizeRequest);
        first.EnsureSuccessStatusCode();
        second.EnsureSuccessStatusCode();

        var firstRealized = await first.Content
            .ReadFromJsonAsync<RealizeRecurringOccurrenceResponse>();
        var secondRealized = await second.Content
            .ReadFromJsonAsync<RealizeRecurringOccurrenceResponse>();
        Assert.Equal("account", firstRealized!.SourceType);
        Assert.Equal("250.0000", firstRealized.Transaction!.Amount);
        // The second call finds the movement the first one wrote instead of
        // writing a second: the same day must not be paid twice.
        Assert.Equal(firstRealized.Transaction.Id, secondRealized!.Transaction!.Id);

        // A date that has not arrived is refused on the server too; the screen
        // hiding the action is not where a financial rule is enforced.
        using var future = await owner.PostAsJsonAsync(
            realizePath,
            new RealizeDueRecurringRequest(today.AddMonths(1).ToString("yyyy-MM-dd")));
        Assert.Equal(System.Net.HttpStatusCode.BadRequest, future.StatusCode);

        // Another user's plan is not found rather than refused: existence is not
        // leaked.
        using var foreign = await stranger.PostAsJsonAsync(realizePath, realizeRequest);
        Assert.Equal(System.Net.HttpStatusCode.NotFound, foreign.StatusCode);
    }

    private static CreateRecurringTransactionRequest CardPlanRequest(
        Guid cardId, Guid categoryId, string kind) =>
        new(null, categoryId, "149.9000", "TRY", kind, "business", "monthly", "2026-08-31", null,
            "clamp-to-last-day", "Streaming", "credit-card", cardId);

    /// <summary>
    /// D1 (22 Kasım 2026): tutar seçilen vadeden itibaren değişir; önceki
    /// dönemler eski tutarla üretilip korunur. Geçersiz vade reddedilir.
    /// </summary>
    [Fact]
    public async Task ChangeFromADueDate_KeepsEarlierPeriodsAtTheOldAmount()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "recurring-d1@example.test");
        var account = await CreateAccountAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);
        var plan = await CreatePlanAsync(owner, account.Id, category.Id);

        UpdateRecurringTransactionRequest Update(string amount, string? from) => new(
            account.Id, category.Id, amount, "business", "monthly", "2026-08-15", null,
            "clamp-to-last-day", "Kira", EffectiveFrom: from);

        using var wrongDay = await owner.PutAsJsonAsync(
            $"/api/v1/recurring-transactions/{plan.Id}", Update("150.0000", "2026-10-16"));
        Assert.Equal(HttpStatusCode.BadRequest, wrongDay.StatusCode);

        using var update = await owner.PutAsJsonAsync(
            $"/api/v1/recurring-transactions/{plan.Id}", Update("150.0000", "2026-10-15"));
        update.EnsureSuccessStatusCode();
        var updated = await update.Content.ReadFromJsonAsync<RecurringTransactionResponse>();
        Assert.Equal("150.0000", updated!.Amount);
        Assert.Equal("2026-10-15", updated.NextOccurrenceDate);

        var occurrences = await owner.GetFromJsonAsync<RecurringOccurrenceListResponse>(
            "/api/v1/recurring-transactions/occurrences");
        var mine = occurrences!.Items.Where(item => item.RecurringTransactionId == plan.Id)
            .OrderBy(item => item.ScheduledDate).ToArray();
        Assert.Equal(["2026-08-15", "2026-09-15"], mine.Select(item => item.ScheduledDate));
        Assert.All(mine, item => Assert.Equal("100.0000", item.Amount));
    }

    /// <summary>
    /// D2: plan son vadeden sonra biter; son vadeye kadarki dönemler bekler ve
    /// plan duraklatılmış sayılmaz, sonrası oluşmaz.
    /// </summary>
    [Fact]
    public async Task EndAfterADueDate_KeepsEarlierDuesAndStopsLaterOnes()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "recurring-d2@example.test");
        var account = await CreateAccountAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);
        var plan = await CreatePlanAsync(owner, account.Id, category.Id);

        using var wrongDay = await owner.PostAsJsonAsync(
            $"/api/v1/recurring-transactions/{plan.Id}/end", new EndRecurringPlanRequest("2026-09-16"));
        Assert.Equal(HttpStatusCode.BadRequest, wrongDay.StatusCode);

        using var end = await owner.PostAsJsonAsync(
            $"/api/v1/recurring-transactions/{plan.Id}/end", new EndRecurringPlanRequest("2026-09-15"));
        end.EnsureSuccessStatusCode();
        var ended = await end.Content.ReadFromJsonAsync<RecurringTransactionResponse>();
        Assert.False(ended!.IsActive);
        Assert.Null(ended.NextOccurrenceDate);
        Assert.Equal("2026-09-15", ended.EndDate);

        var planned = await owner.GetFromJsonAsync<PlannedActivityListResponse>(
            "/api/v1/financial-activities/planned?asOfDate=2026-11-22&daysAhead=90");
        var dues = planned!.Items.Where(item => item.Title == "Kira")
            .Select(item => item.DueDate).Order().ToArray();
        // Bekleyenler (geçmişte kalan iki dönem) görünür; Ekim ve sonrası yok.
        Assert.Equal(["2026-08-15", "2026-09-15"], dues);
    }

    /// <summary>
    /// Yıldız özet şeridi içindir: en çok altı plan yıldızlanır, yedincisi
    /// 409 <c>recurring.star_limit</c> döner; yıldız kaldırmak her zaman serbesttir.
    /// </summary>
    [Fact]
    public async Task Star_AllowsSixPlansAndRefusesTheSeventhUntilOneIsRemoved()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "recurring-star@example.test");
        var account = await CreateAccountAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);
        var plans = new List<RecurringTransactionResponse>();
        for (var i = 0; i < 7; i++)
        {
            plans.Add(await CreatePlanAsync(owner, account.Id, category.Id));
        }

        Assert.False(plans[0].IsStarredInRecurring);
        for (var i = 0; i < 6; i++)
        {
            using var starred = await owner.PatchAsJsonAsync(
                $"/api/v1/recurring-transactions/{plans[i].Id}/star", new SetRecurringStarRequest("recurring", true));
            starred.EnsureSuccessStatusCode();
            Assert.True((await starred.Content.ReadFromJsonAsync<RecurringTransactionResponse>())!.IsStarredInRecurring);
        }

        using var seventh = await owner.PatchAsJsonAsync(
            $"/api/v1/recurring-transactions/{plans[6].Id}/star", new SetRecurringStarRequest("recurring", true));
        Assert.Equal(HttpStatusCode.Conflict, seventh.StatusCode);
        Assert.Contains("recurring.star_limit", await seventh.Content.ReadAsStringAsync(), StringComparison.Ordinal);

        // Zaten yıldızlı planı yeniden yıldızlamak sınıra takılmaz.
        using var again = await owner.PatchAsJsonAsync(
            $"/api/v1/recurring-transactions/{plans[0].Id}/star", new SetRecurringStarRequest("recurring", true));
        again.EnsureSuccessStatusCode();

        using var removed = await owner.PatchAsJsonAsync(
            $"/api/v1/recurring-transactions/{plans[0].Id}/star", new SetRecurringStarRequest("recurring", false));
        removed.EnsureSuccessStatusCode();
        using var nowFits = await owner.PatchAsJsonAsync(
            $"/api/v1/recurring-transactions/{plans[6].Id}/star", new SetRecurringStarRequest("recurring", true));
        nowFits.EnsureSuccessStatusCode();

        // Duraklatılan plan şeride vade getirmez, sınırda yer tutmaz.
        using var paused = await owner.PatchAsJsonAsync(
            $"/api/v1/recurring-transactions/{plans[1].Id}/active", new SetRecurringActiveRequest(false));
        paused.EnsureSuccessStatusCode();
        using var afterPause = await owner.PatchAsJsonAsync(
            $"/api/v1/recurring-transactions/{plans[0].Id}/star", new SetRecurringStarRequest("recurring", true));
        afterPause.EnsureSuccessStatusCode();
    }

    /// <summary>
    /// İki şeridin yıldızı ayrıdır: Abonelikler şeridine yalnız abonelik girer,
    /// abonelik yıldızı Tekrarlayanlar şeridinin yıldızını değiştirmez; şerit
    /// adı bilinmeyen istek 400 döner.
    /// </summary>
    [Fact]
    public async Task Star_KeepsTheTwoStripsApartAndTheSubscriptionsStripForSubscriptions()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "recurring-star-strips@example.test");
        var account = await CreateAccountAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);
        var rent = await CreatePlanAsync(owner, account.Id, category.Id);
        using var created = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions",
            new CreateRecurringTransactionRequest(
                null, Guid.Empty, null, "TRY", "expense", "personal", "monthly",
                "2026-09-10", null, "clamp-to-last-day", "ChatGPT",
                ServiceKey: "chatgpt", TrialEndsOn: "2026-09-10", TrialIntent: "cancel"));
        created.EnsureSuccessStatusCode();
        var chatgpt = (await created.Content.ReadFromJsonAsync<RecurringTransactionResponse>())!;

        using var plainInSubscriptions = await owner.PatchAsJsonAsync(
            $"/api/v1/recurring-transactions/{rent.Id}/star", new SetRecurringStarRequest("subscriptions", true));
        Assert.Equal(HttpStatusCode.BadRequest, plainInSubscriptions.StatusCode);
        Assert.Contains("recurring.not_subscription", await plainInSubscriptions.Content.ReadAsStringAsync(), StringComparison.Ordinal);

        using var unknown = await owner.PatchAsJsonAsync(
            $"/api/v1/recurring-transactions/{rent.Id}/star", new SetRecurringStarRequest("summary", true));
        Assert.Equal(HttpStatusCode.BadRequest, unknown.StatusCode);

        using var starred = await owner.PatchAsJsonAsync(
            $"/api/v1/recurring-transactions/{chatgpt.Id}/star", new SetRecurringStarRequest("subscriptions", true));
        starred.EnsureSuccessStatusCode();
        var body = (await starred.Content.ReadFromJsonAsync<RecurringTransactionResponse>())!;
        Assert.True(body.IsStarredInSubscriptions);
        Assert.False(body.IsStarredInRecurring);
    }

    /// <summary>
    /// Aboneliğin gerçekleşen ödemesi akışta hizmetin anahtarını taşır
    /// (`serviceKey`; satır, ayrıntı ve iptal onayı logoyu çizer); sıradan
    /// planın ödemesi taşımaz.
    /// </summary>
    [Fact]
    public async Task RealizedSubscription_CarriesItsServiceKeyInTheFeed()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "recurring-service-key@example.test");
        var account = await CreateAccountAsync(owner);
        var category = await GetExpenseCategoryAsync(owner);
        using var created = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions",
            new CreateRecurringTransactionRequest(
                account.Id, category.Id, "229.9900", "TRY", "expense", "business", "monthly",
                "2026-08-31", null, "clamp-to-last-day", "Netflix", ServiceKey: "netflix"));
        created.EnsureSuccessStatusCode();
        await CreatePlanAsync(owner, account.Id, category.Id);

        using var generate = await owner.PostAsJsonAsync(
            "/api/v1/recurring-transactions/occurrences/generate",
            new GenerateRecurringOccurrencesRequest("2026-08-31"));
        generate.EnsureSuccessStatusCode();
        var generated = (await generate.Content.ReadFromJsonAsync<GenerateRecurringOccurrencesResponse>())!;
        foreach (var occurrence in generated.GeneratedOccurrences)
        {
            using var realize = await owner.PostAsync(
                $"/api/v1/recurring-transactions/occurrences/{occurrence.Id}/realize", null);
            realize.EnsureSuccessStatusCode();
        }

        var feed = (await owner.GetFromJsonAsync<System.Text.Json.Nodes.JsonNode>(
            "/api/v1/financial-activities?pageSize=50"))!["items"]!.AsArray();
        var netflix = Assert.Single(feed, item => item!["title"]!.GetValue<string>() == "Netflix")!;
        Assert.Equal("netflix", netflix["serviceKey"]!.GetValue<string>());
        var other = Assert.Single(feed, item => item!["title"]!.GetValue<string>() != "Netflix")!;
        Assert.Null(other["serviceKey"]);
    }

    private static async Task<RecurringTransactionResponse> CreatePlanAsync(
        HttpClient client, Guid accountId, Guid categoryId)
    {
        using var response = await client.PostAsJsonAsync(
            "/api/v1/recurring-transactions",
            new CreateRecurringTransactionRequest(
                accountId, categoryId, "100.0000", "TRY", "bill-payment", "business", "monthly",
                "2026-08-15", null, "clamp-to-last-day", "Kira"));
        response.EnsureSuccessStatusCode();
        return (await response.Content.ReadFromJsonAsync<RecurringTransactionResponse>())!;
    }

    private static async Task<CreditCardResponse> CreateCardAsync(HttpClient client)
    {
        using var response = await client.PostAsJsonAsync(
            "/api/v1/credit-cards",
            new CreateCreditCardRequest("Recurring Card", "10000", "TRY", 15, 25));
        response.EnsureSuccessStatusCode();
        return (await response.Content.ReadFromJsonAsync<CreditCardResponse>())!;
    }

    private static async Task<HttpClient> CreateAuthenticatedClientAsync(
        BusinessFinanceApiFactory factory,
        string email)
    {
        var client = factory.CreateClient();
        using var register = await client.PostAsJsonAsync(
            "/api/v1/auth/register", new RegisterRequest(email, Password, HasBusiness: true));
        register.EnsureSuccessStatusCode();
        using var login = await client.PostAsJsonAsync(
            "/api/v1/auth/login", new LoginRequest(email, Password));
        login.EnsureSuccessStatusCode();
        var tokens = await login.Content.ReadFromJsonAsync<TokenPairResponse>();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
            "Bearer", tokens!.AccessToken);
        return client;
    }

    private static async Task<AccountResponse> CreateAccountAsync(HttpClient client)
    {
        using var response = await client.PostAsJsonAsync(
            "/api/v1/accounts",
            new CreateAccountRequest("Recurring Account", "bank", "TRY", "0"));
        response.EnsureSuccessStatusCode();
        return (await response.Content.ReadFromJsonAsync<AccountResponse>())!;
    }

    private static async Task<CategoryResponse> GetExpenseCategoryAsync(HttpClient client)
    {
        var categories = await client.GetFromJsonAsync<CategoryListResponse>(
            "/api/v1/categories?type=expense");
        return categories!.Items.First(item => item.DefaultScope == "business");
    }

    private static async Task<MonthlyReportResponse> GetReportAsync(HttpClient client) =>
        (await client.GetFromJsonAsync<MonthlyReportResponse>(
            "/api/v1/reports/monthly?year=2026&month=8"))!;
}
