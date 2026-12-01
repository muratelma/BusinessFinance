using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json.Nodes;
using BusinessFinance.Api.Features.Accounts;
using BusinessFinance.Api.Features.Authentication;
using BusinessFinance.Api.Features.Cash;
using BusinessFinance.Api.Features.CashRegister;
using BusinessFinance.Api.Features.Categories;
using BusinessFinance.Api.Features.DayCloses;
using BusinessFinance.Api.Features.Pos;
using BusinessFinance.Api.Features.Transactions;
using BusinessFinance.Domain;

namespace BusinessFinance.Api.Tests.Features.CashRegister;

/// <summary>
/// Kasa (Aşama 06.3 Kasa K1): hesapta kasa işareti ve kurulumu, gün sonunun
/// kasaya yazması (D4), kasanın sayımının kapsam sormaması (D3), fark
/// kaydının kapsamı (D5), Kasa sayfasının özeti ve Günler okuması, POS'un
/// bankası.
/// </summary>
public sealed class CashRegisterEndpointTests
{
    private const string Password = "Valid-Password-123!";

    /// <summary>
    /// Kurulum yeni kasayı açılış tutarıyla açar (işletmesi olanda İşletme);
    /// başka hesap kasa yapılınca eskisinin işareti kalkar, kullanıcı başına
    /// en çok bir kasa vardır.
    /// </summary>
    [Fact]
    public async Task SetUp_OpensOrMarksOneCashRegister()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await AuthenticateAsync(factory, "register-setup@example.test", hasBusiness: true);

        using var created = await owner.PostAsJsonAsync(
            "/api/v1/cash-register", new SetUpCashRegisterRequest(OpeningBalance: "750.0000"));
        Assert.True(created.StatusCode == HttpStatusCode.OK, await created.Content.ReadAsStringAsync());
        var register = (await created.Content.ReadFromJsonAsync<CashRegisterAccountResponse>())!;
        Assert.Equal("Kasa", register.Name);
        Assert.Equal("750.0000", register.Balance);
        Assert.Equal("business", register.DefaultScope);

        var drawer = await CreateAccountAsync(owner, "Çekmece", "cash", null);
        using (var switched = await owner.PostAsJsonAsync(
                   "/api/v1/cash-register", new SetUpCashRegisterRequest(AccountId: drawer.Id)))
        {
            Assert.Equal(HttpStatusCode.OK, switched.StatusCode);
        }

        var accounts = await owner.GetFromJsonAsync<AccountListResponse>("/api/v1/accounts");
        var marked = Assert.Single(accounts!.Items, item => item.IsCashRegister);
        Assert.Equal(drawer.Id, marked.Id);

        // Hesap ucundan da aynı kural: koymak öbürünü kaldırır, kaldırmak boş bırakır.
        using (var back = await owner.PutAsync($"/api/v1/accounts/{register.Id}/cash-register", null))
        {
            var account = (await back.Content.ReadFromJsonAsync<AccountResponse>())!;
            Assert.True(account.IsCashRegister);
        }

        var afterBack = await owner.GetFromJsonAsync<AccountResponse>($"/api/v1/accounts/{drawer.Id}");
        Assert.False(afterBack!.IsCashRegister);
        using (var cleared = await owner.DeleteAsync($"/api/v1/accounts/{register.Id}/cash-register"))
        {
            Assert.Equal(HttpStatusCode.NoContent, cleared.StatusCode);
        }

        accounts = await owner.GetFromJsonAsync<AccountListResponse>("/api/v1/accounts");
        Assert.DoesNotContain(accounts!.Items, item => item.IsCashRegister);
    }

    /// <summary>
    /// Yalnız etkin nakit hesap kasa olabilir; şahsi hesap olamaz (D1-d) ve
    /// kasa şahsi yapılamaz; pasife alınan kasanın işareti düşer. Kurulum ya
    /// hesabı ya tutarı alır.
    /// </summary>
    [Fact]
    public async Task CashRegister_RefusesWhatCannotBeTheTill()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await AuthenticateAsync(factory, "register-rules@example.test", hasBusiness: true);
        var bank = await CreateAccountAsync(owner, "Banka", "bank", "business");
        var wallet = await CreateAccountAsync(owner, "Cüzdan", "cash", "personal");
        var till = await CreateAccountAsync(owner, "Dükkan", "cash", null);

        await AssertCodeAsync(
            await owner.PutAsync($"/api/v1/accounts/{bank.Id}/cash-register", null),
            HttpStatusCode.BadRequest, "cash_register.account_not_cash");
        await AssertCodeAsync(
            await owner.PutAsync($"/api/v1/accounts/{wallet.Id}/cash-register", null),
            HttpStatusCode.Conflict, "cash_register.personal_account");
        await AssertCodeAsync(
            await owner.PostAsJsonAsync("/api/v1/cash-register", new SetUpCashRegisterRequest()),
            HttpStatusCode.BadRequest, "cash_register.invalid_setup");
        await AssertCodeAsync(
            await owner.PostAsJsonAsync(
                "/api/v1/cash-register",
                new SetUpCashRegisterRequest(till.Id, "10.0000")),
            HttpStatusCode.BadRequest, "cash_register.invalid_setup");

        using (var mark = await owner.PutAsync($"/api/v1/accounts/{till.Id}/cash-register", null))
        {
            Assert.Equal(HttpStatusCode.OK, mark.StatusCode);
        }

        await AssertCodeAsync(
            await owner.PutAsJsonAsync(
                $"/api/v1/accounts/{till.Id}", new UpdateAccountRequest("Dükkan", true, "personal")),
            HttpStatusCode.Conflict, "cash_register.personal_account");

        using (var deactivate = await owner.PutAsJsonAsync(
                   $"/api/v1/accounts/{till.Id}", new UpdateAccountRequest("Dükkan", false, "personal")))
        {
            Assert.Equal(HttpStatusCode.OK, deactivate.StatusCode);
            var account = (await deactivate.Content.ReadFromJsonAsync<AccountResponse>())!;
            Assert.False(account.IsActive);
            Assert.False(account.IsCashRegister);
        }
    }

    /// <summary>
    /// Gün sonu nakit satışı yalnız kasaya yazar (D4); kasa yoksa sunucu hesap
    /// uydurmaz. Kasanın sayımı kapsam sormaz (D3) ve iki kapsama açık
    /// kategoriyle yazılan fark sayımın kapsamını alır (D5).
    /// </summary>
    [Fact]
    public async Task DayCloseAndCount_UseTheMarkedTill()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await AuthenticateAsync(factory, "register-dayclose@example.test", hasBusiness: true);
        var today = Date(LocalDay.Today(DateTimeOffset.UtcNow));
        var till = await CreateAccountAsync(owner, "Kasa", "cash", null);
        var sales = await CategoryAsync(owner, "income", "business");

        var request = new DayCloseRequest(today, CashAmount: "400.0000", CashCategoryId: sales.Id);
        var blocked = await PreviewAsync(owner, request);
        Assert.Equal("day_closes.cash_register_missing", blocked.BlockerCode);
        Assert.Null(blocked.Cash.AccountId);
        await AssertCodeAsync(
            await owner.PostAsJsonAsync(
                "/api/v1/day-closes", request with { ClientRequestId = Guid.NewGuid() }),
            HttpStatusCode.Conflict, "day_closes.cash_register_missing");

        using (var mark = await owner.PutAsync($"/api/v1/accounts/{till.Id}/cash-register", null))
        {
            Assert.Equal(HttpStatusCode.OK, mark.StatusCode);
        }

        var ready = await PreviewAsync(owner, request);
        Assert.Null(ready.BlockerCode);
        Assert.Equal(till.Id, ready.Cash.AccountId);
        using (var closed = await owner.PostAsJsonAsync(
                   "/api/v1/day-closes", request with { ClientRequestId = Guid.NewGuid() }))
        {
            Assert.True(closed.StatusCode == HttpStatusCode.Created, await closed.Content.ReadAsStringAsync());
        }

        // D3: kapsam gönderilmez; işletmesi olanda İşletme. Çelişen seçim reddedilir.
        await AssertCodeAsync(
            await owner.PostAsJsonAsync(
                "/api/v1/cash-counts", new CreateCashCountRequest(till.Id, "380.0000", today, "personal")),
            HttpStatusCode.BadRequest, "cash_counts.scope_conflict");
        using var countResponse = await owner.PostAsJsonAsync(
            "/api/v1/cash-counts", new CreateCashCountRequest(till.Id, "380.0000", today));
        Assert.Equal(HttpStatusCode.Created, countResponse.StatusCode);
        var count = (await countResponse.Content.ReadFromJsonAsync<CashCountResponse>())!;
        Assert.Equal("business", count.Scope);
        Assert.Equal("-20.0000", count.Difference);

        // D5: iki kapsama açık gider kategorisinde fark sayımın kapsamını alır.
        var bothSides = await CreateCategoryAsync(owner, "Sentetik fark", "expense", null);
        using var adjusted = await owner.PostAsJsonAsync(
            $"/api/v1/cash-counts/{count.Id}/adjustment",
            new ConfirmCashCountDifferenceRequest(bothSides.Id));
        Assert.Equal(HttpStatusCode.OK, adjusted.StatusCode);
        var adjustment = (await adjusted.Content.ReadFromJsonAsync<CashCountResponse>())!;
        var transaction = await owner.GetFromJsonAsync<TransactionResponse>(
            $"/api/v1/transactions/{adjustment.AdjustmentTransactionId}");
        Assert.Equal("business", transaction!.Scope);
    }

    /// <summary>
    /// İşletmesi olmayan kullanıcıda kasanın sayımı <c>Şahsi</c> yazılır ve
    /// kurulumla açılan kasa etiketsizdir.
    /// </summary>
    [Fact]
    public async Task Count_WithoutBusiness_IsPersonal()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await AuthenticateAsync(factory, "register-personal@example.test", hasBusiness: false);
        using var created = await owner.PostAsJsonAsync(
            "/api/v1/cash-register", new SetUpCashRegisterRequest(OpeningBalance: "100.0000"));
        var register = (await created.Content.ReadFromJsonAsync<CashRegisterAccountResponse>())!;
        Assert.Null(register.DefaultScope);

        using var countResponse = await owner.PostAsJsonAsync(
            "/api/v1/cash-counts",
            new CreateCashCountRequest(register.Id, "100.0000", Date(LocalDay.Today(DateTimeOffset.UtcNow))));
        Assert.Equal(HttpStatusCode.Created, countResponse.StatusCode);
        Assert.Equal("personal", (await countResponse.Content.ReadFromJsonAsync<CashCountResponse>())!.Scope);
    }

    /// <summary>
    /// Kasa sayfasının özeti: kasa yokken kurulum adayları; kasa varken
    /// olması gereken, son yedi günün kapanış bakiyeleri, gün sonu ve sayım
    /// durumları, bankadan gelecek para (POS'un bankasıyla). Günler okuması
    /// ayın gün sonlarını POS'lara böler ve sayımın farkını taşır.
    /// </summary>
    [Fact]
    public async Task OverviewAndDays_ReadTheTillAndTheMoneyOnTheWay()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await AuthenticateAsync(factory, "register-overview@example.test", hasBusiness: true);
        var todayDate = LocalDay.Today(DateTimeOffset.UtcNow);
        var today = Date(todayDate);
        var till = await CreateAccountAsync(owner, "Kasa", "cash", null, "1000.0000");
        await CreateAccountAsync(owner, "Cüzdan", "cash", "personal");
        var bank = await CreateAccountAsync(owner, "Banka", "bank", "business");
        var sales = await CategoryAsync(owner, "income", "business");
        var commission = await CategoryAsync(owner, "expense", "business");

        var empty = await owner.GetFromJsonAsync<CashRegisterOverviewResponse>(
            "/api/v1/cash-register/overview");
        Assert.Null(empty!.Register);
        Assert.Null(empty.Count);
        Assert.Empty(empty.RecentDays);
        Assert.Equal([till.Id], empty.Candidates.Select(item => item.Id));
        Assert.False(empty.HasActivePos);
        Assert.False(empty.DayClose.HasAnyDayClose);
        await AssertCodeAsync(
            await owner.GetAsync("/api/v1/cash-register/days"),
            HttpStatusCode.Conflict, "cash_register.missing");

        using (var mark = await owner.PutAsync($"/api/v1/accounts/{till.Id}/cash-register", null))
        {
            Assert.Equal(HttpStatusCode.OK, mark.StatusCode);
        }

        // POS'un bankası logo içindir; biçimi denetlenir.
        await AssertCodeAsync(
            await owner.PostAsJsonAsync(
                "/api/v1/pos-definitions",
                new SavePosDefinitionRequest(
                    "Kötü POS", bank.Id, sales.Id, "0.0200", 1, false, commission.Id, "Ziraat!")),
            HttpStatusCode.BadRequest, "pos_definitions.validation");
        using var posResponse = await owner.PostAsJsonAsync(
            "/api/v1/pos-definitions",
            new SavePosDefinitionRequest(
                "Ziraat POS", bank.Id, sales.Id, "0.0200", 1, false, commission.Id, "ziraat"));
        Assert.Equal(HttpStatusCode.Created, posResponse.StatusCode);
        var pos = (await posResponse.Content.ReadFromJsonAsync<PosDefinitionResponse>())!;
        Assert.Equal("ziraat", pos.BankKey);

        // Dün: kasaya 200 TL gider; bugün gün sonu (nakit 500, kart 1000) ve sayım.
        using (var expense = await owner.PostAsJsonAsync(
                   "/api/v1/transactions",
                   new CreateTransactionRequest(
                       till.Id, commission.Id, "200.0000", "TRY", "expense", null,
                       Date(todayDate.AddDays(-1)), null)))
        {
            Assert.True(expense.StatusCode == HttpStatusCode.Created, await expense.Content.ReadAsStringAsync());
        }

        using (var closed = await owner.PostAsJsonAsync(
                   "/api/v1/day-closes",
                   new DayCloseRequest(
                       today, CashAmount: "500.0000",
                       PosAmounts: [new DayClosePosAmountRequest(pos.Id, "1000.0000")],
                       CashCategoryId: sales.Id, ClientRequestId: Guid.NewGuid())))
        {
            Assert.True(closed.StatusCode == HttpStatusCode.Created, await closed.Content.ReadAsStringAsync());
        }

        using (var counted = await owner.PostAsJsonAsync(
                   "/api/v1/cash-counts", new CreateCashCountRequest(till.Id, "1310.0000", today)))
        {
            Assert.Equal(HttpStatusCode.Created, counted.StatusCode);
        }

        var overview = await owner.GetFromJsonAsync<CashRegisterOverviewResponse>(
            "/api/v1/cash-register/overview");
        Assert.Equal(till.Id, overview!.Register!.Id);

        // Hesaplar listesi kasayı işaretiyle taşır (`Kasa` etiketi).
        var accounts = await owner.GetFromJsonAsync<JsonObject>("/api/v1/accounts/overview");
        var listed = accounts!["items"]!.AsArray()
            .Single(item => (string?)item!["id"] == till.Id.ToString());
        Assert.True((bool)listed!["isCashRegister"]!);
        Assert.Empty(overview.Candidates);
        Assert.Equal("1300.0000", overview.Register.Balance);
        Assert.Equal("1300.0000", overview.Count!.ExpectedBalance);
        Assert.Equal("500.0000", overview.Count.TodayInflow);
        Assert.Equal(7, overview.RecentDays.Count);
        Assert.Equal(today, overview.RecentDays[^1].Date);
        Assert.Equal("1300.0000", overview.RecentDays[^1].ClosingBalance);
        Assert.Equal("800.0000", overview.RecentDays[^2].ClosingBalance);
        Assert.Equal("1000.0000", overview.RecentDays[0].ClosingBalance);
        Assert.True(overview.RecentDays[^1].HasDayClose);
        Assert.Equal("10.0000", overview.RecentDays[^1].Count!.Difference);
        Assert.Null(overview.RecentDays[^2].Count);
        Assert.True(overview.DayClose.IsDone);
        Assert.True(overview.DayClose.HasAnyDayClose);
        Assert.Equal("500.0000", overview.DayClose.CashTotal);
        Assert.Equal("1000.0000", overview.DayClose.CardTotal);
        Assert.Equal("1500.0000", overview.DayClose.Total);
        Assert.Null(overview.DayClose.ZNumber);
        Assert.True(overview.HasActivePos);
        Assert.Equal("980.0000", overview.InTransit.Total);
        var item = Assert.Single(overview.InTransit.Items);
        Assert.Equal(("sale", "Ziraat POS", "ziraat", "980.0000"),
            (item.Kind, item.PosName, item.BankKey, item.NetAmount));
        Assert.NotNull(item.DayCloseId);
        Assert.Null(overview.InTransit.LastDeposit);

        var month = await owner.GetFromJsonAsync<CashRegisterMonthResponse>(
            $"/api/v1/cash-register/days?month={todayDate:yyyy-MM}");
        Assert.Equal($"{todayDate:yyyy-MM}", month!.Month);
        var day = Assert.Single(month.Days);
        Assert.Equal(("1500.0000", "500.0000", "1000.0000"),
            (day.DayCloseTotal, day.CashTotal, day.CardTotal));
        var posAmount = Assert.Single(day.Pos);
        Assert.Equal((pos.Id, "Ziraat POS", "ziraat", "1000.0000"),
            (posAmount.PosDefinitionId, posAmount.Name, posAmount.BankKey, posAmount.Amount));
        Assert.Equal(("10.0000", "none", (string?)null),
            (day.Count!.Difference, day.Count.AdjustmentStatus, day.Count.AdjustmentKind));
        Assert.Equal(todayDate.Day, month.Totals.ElapsedDays);
        Assert.Equal((1, 1), (month.Totals.DayCloseDays, month.Totals.CountedDays));
        Assert.Equal(("10.0000", "0.0000", "10.0000"),
            (month.Totals.DifferenceTotal, month.Totals.ShortageTotal, month.Totals.SurplusTotal));

        await AssertCodeAsync(
            await owner.GetAsync("/api/v1/cash-register/days?month=2026-13"),
            HttpStatusCode.BadRequest, "cash_register.invalid_month");
    }

    /// <summary>Başkasının hesabı kurulumla kasa yapılamaz; var olmayan hesapla aynı cevap.</summary>
    [Fact]
    public async Task SetUp_WithAnotherUsersAccount_AnswersLikeAMissingOne()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await AuthenticateAsync(factory, "register-owner@example.test", hasBusiness: true);
        using var stranger = await AuthenticateAsync(factory, "register-stranger@example.test", hasBusiness: true);
        var till = await CreateAccountAsync(owner, "Kasa", "cash", null);

        foreach (var accountId in new[] { till.Id, Guid.NewGuid() })
        {
            await AssertCodeAsync(
                await stranger.PostAsJsonAsync(
                    "/api/v1/cash-register", new SetUpCashRegisterRequest(AccountId: accountId)),
                HttpStatusCode.NotFound, "accounts.not_found");
        }

        var overview = await stranger.GetFromJsonAsync<CashRegisterOverviewResponse>(
            "/api/v1/cash-register/overview");
        Assert.Null(overview!.Register);
        Assert.Empty(overview.Candidates);
    }

    private static string Date(DateOnly value) => value.ToString("yyyy-MM-dd");

    private static async Task<DayClosePreviewResponse> PreviewAsync(HttpClient client, DayCloseRequest request)
    {
        using var response = await client.PostAsJsonAsync("/api/v1/day-closes/preview", request);
        Assert.True(response.StatusCode == HttpStatusCode.OK, await response.Content.ReadAsStringAsync());
        return (await response.Content.ReadFromJsonAsync<DayClosePreviewResponse>())!;
    }

    private static async Task AssertCodeAsync(
        HttpResponseMessage response,
        HttpStatusCode status,
        string code)
    {
        using (response)
        {
            var body = await response.Content.ReadAsStringAsync();
            Assert.True(response.StatusCode == status, $"{(int)response.StatusCode} {body}");
            Assert.Equal(code, JsonNode.Parse(body)!["code"]!.GetValue<string>());
        }
    }

    private static async Task<AccountResponse> CreateAccountAsync(
        HttpClient client,
        string name,
        string type,
        string? scope,
        string openingBalance = "0.0000")
    {
        using var response = await client.PostAsJsonAsync(
            "/api/v1/accounts", new CreateAccountRequest(name, type, "TRY", openingBalance, scope));
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        return (await response.Content.ReadFromJsonAsync<AccountResponse>())!;
    }

    private static async Task<CategoryResponse> CategoryAsync(HttpClient client, string type, string scope)
    {
        var categories = await client.GetFromJsonAsync<CategoryListResponse>(
            $"/api/v1/categories?type={type}");
        return categories!.Items.First(item => item.DefaultScope == scope);
    }

    private static async Task<CategoryResponse> CreateCategoryAsync(
        HttpClient client,
        string name,
        string type,
        string? scope)
    {
        using var response = await client.PostAsJsonAsync(
            "/api/v1/categories", new CreateCategoryRequest(name, type, scope));
        Assert.True(response.StatusCode == HttpStatusCode.Created, await response.Content.ReadAsStringAsync());
        return (await response.Content.ReadFromJsonAsync<CategoryResponse>())!;
    }

    private static async Task<HttpClient> AuthenticateAsync(
        BusinessFinanceApiFactory factory,
        string email,
        bool hasBusiness)
    {
        var client = factory.CreateClient();
        using var register = await client.PostAsJsonAsync(
            "/api/v1/auth/register", new RegisterRequest(email, Password, HasBusiness: hasBusiness));
        Assert.Equal(HttpStatusCode.Created, register.StatusCode);
        using var login = await client.PostAsJsonAsync(
            "/api/v1/auth/login", new LoginRequest(email, Password));
        var tokens = (await login.Content.ReadFromJsonAsync<TokenPairResponse>())!;
        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", tokens.AccessToken);
        return client;
    }
}
