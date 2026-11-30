using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using BusinessFinance.Api.Features.Accounts;
using BusinessFinance.Api.Features.Authentication;
using BusinessFinance.Api.Features.Categories;
using BusinessFinance.Api.Features.Debts;
using BusinessFinance.Api.Features.Reports;
using BusinessFinance.Api.Features.UpcomingPayments;

namespace BusinessFinance.Api.Tests.Features.Debts;

public sealed class DebtEndpointTests
{
    private const string Password = "Valid-Password-123!";

    /// <summary>
    /// Aynı adla açılan iki sözleşme aynı karşı tarafa bağlanır; kullanıcı önce
    /// karşı taraf oluşturmak zorunda kalmaz.
    /// </summary>
    [Fact]
    public async Task CreateDebt_FindsTheCounterpartyByNameOrCreatesItOnce()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "debt-party@example.test");
        using var stranger = await CreateAuthenticatedClientAsync(
            factory, "debt-party-stranger@example.test");
        var account = await CreateAccountAsync(owner);
        var strangerAccount = await CreateAccountAsync(stranger);

        var first = await CreateDebtAsync(owner, "Ahmet Bakkal", account.Id);
        var second = await CreateDebtAsync(owner, "Ahmet Bakkal", account.Id);
        var third = await CreateDebtAsync(owner, "Zeynep Manav", account.Id);

        // Aynı ad tek kayıt: ikinci sözleşme aynı karşı tarafa bağlandı.
        Assert.Equal(first.CounterpartyId, second.CounterpartyId);
        Assert.NotEqual(first.CounterpartyId, third.CounterpartyId);
        Assert.Equal("Ahmet Bakkal", second.CounterpartyName);

        // Ad artık karşı taraftan okunuyor; liste de aynı kimliği veriyor.
        var list = await owner.GetFromJsonAsync<DebtListResponse>(
            "/api/v1/debts?asOfDate=2026-08-11");
        Assert.Equal(3, list!.Items.Count);
        Assert.Equal(
            2,
            list.Items.Count(item => item.CounterpartyId == first.CounterpartyId));
        Assert.All(list.Items, item => Assert.False(string.IsNullOrWhiteSpace(item.CounterpartyName)));

        // Başka kullanıcının aynı adı ayrı bir karşı taraftır.
        var foreign = await CreateDebtAsync(stranger, "Ahmet Bakkal", strangerAccount.Id);
        Assert.NotEqual(first.CounterpartyId, foreign.CounterpartyId);
    }

    private static async Task<DebtResponse> CreateDebtAsync(
        HttpClient client,
        string counterpartyName,
        Guid accountId)
    {
        using var response = await client.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                counterpartyName, "payable", "business", "300.0000", "330.0000", null, "TRY",
                "cash", accountId, null,
                "2026-08-01", "2026-08-15", 3, null, "2026-08-11"));
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        return (await response.Content.ReadFromJsonAsync<DebtResponse>())!;
    }

    [Fact]
    public async Task PayableDebt_PaymentChangesLiquidityButNotMonthlyExpense()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "debt-owner@example.test");
        using var other = await CreateAuthenticatedClientAsync(factory, "debt-other@example.test");
        var account = await CreateAccountAsync(owner);

        using var create = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Synthetic Lender", "payable", "business", "1000.0000", "1200.0000", null, "TRY",
                "cash", account.Id, null,
                "2026-07-01", "2026-08-10", 3, "Test debt", "2026-08-11"));
        Assert.Equal(HttpStatusCode.Created, create.StatusCode);
        var debt = (await create.Content.ReadFromJsonAsync<DebtResponse>())!;
        Assert.Equal(["400.0000", "400.0000", "400.0000"],
            debt.Installments.Select(item => item.Amount));
        Assert.Equal("overdue", debt.Installments[0].Status);

        // Anüite: faiz azalan bakiyeye işler, yani ilk taksit en çok faizi,
        // son taksit en çok anaparayı taşır.
        Assert.Equal("302.9897", debt.Installments[0].PrincipalPortion);
        Assert.Equal("97.0103", debt.Installments[0].InterestPortion);
        Assert.Equal("364.6274", debt.Installments[2].PrincipalPortion);
        Assert.Equal("35.3726", debt.Installments[2].InterestPortion);
        Assert.Equal("200.0000", debt.TotalInterest);

        var foreignList = await other.GetFromJsonAsync<DebtListResponse>(
            "/api/v1/debts?asOfDate=2026-08-11");
        Assert.Empty(foreignList!.Items);
        using var foreignPay = await other.PostAsJsonAsync(
            $"/api/v1/debts/{debt.Id}/payments",
            new RecordDebtPaymentRequest("400.0000", "2026-08-11", "2026-08-11", account.Id));
        Assert.Equal(HttpStatusCode.NotFound, foreignPay.StatusCode);

        using var pay = await owner.PostAsJsonAsync(
            $"/api/v1/debts/{debt.Id}/payments",
            new RecordDebtPaymentRequest("400.0000", "2026-08-11", "2026-08-11", account.Id));
        pay.EnsureSuccessStatusCode();
        var paidDebt = (await pay.Content.ReadFromJsonAsync<DebtResponse>())!;
        Assert.Equal("paid", paidDebt.Installments[0].Status);
        // Sözleşmenin `RemainingAmount`'ı hâlâ kalan **ödemelerin** toplamı:
        // "daha ne kadar ödeyeceğim" sorusunun yanıtı budur ve iki taksit ×
        // 400 eder. Net varlıktaki borç bundan ayrı ölçülür (aşağıda).
        Assert.Equal("800.0000", paidDebt.RemainingAmount);

        // Hesap 1000 ile açıldı, borç 1000 TL nakit getirdi, bir taksitte 400
        // çıktı: 1600. Açılış hareketi eklenmeden önce burada 600 yazıyordu —
        // yani 1000 TL hiç girmemiş, ama taksitler yine de çıkıyordu.
        var accounts = await owner.GetFromJsonAsync<AccountListResponse>("/api/v1/accounts");
        Assert.Equal("1600.0000", Assert.Single(accounts!.Items).Balance);
        var report = await owner.GetFromJsonAsync<AdvancedFinancialReportResponse>(
            "/api/v1/reports/advanced?year=2026&month=8&asOfDate=2026-08-11&trendMonths=2&daysAhead=30");

        // Anapara gider değil, faiz giderdir. 1000 anaparaya 1200 geri ödeme,
        // üç eşit taksit: ilk taksitin 302,9897'si anapara, 97,0103'ü faiz.
        // Ağustos gideri yalnız o faizdir — 400'ün tamamı yazılsaydı borç
        // alınan para gider sayılır ve net durum olduğundan kötü görünürdü.
        Assert.Equal("97.0103", report!.PeriodComparison.Current.Expense);
        Assert.Equal("1600.0000", report.NetWorth.LiquidAssets);

        // Net varlıktaki borç **kalan anaparadır**, kalan ödemelerin toplamı
        // değil: 1000 anaparanın 302,9897'si ödendi, 697,0103 duruyor.
        //
        // Burada eskiden 800 yazıyordu ve net varlık 800 çıkıyordu. O sayı
        // kullanıcıyı 102,9897 TL fazla fakir gösteriyordu — tam olarak henüz
        // ödenmemiş faiz kadar. Gelecekteki faiz doğmamış bir yükümlülüktür;
        // ödendiği ay hem gidere yazılır hem borcu azaltır, iki kez
        // düşülemez.
        Assert.Equal("697.0103", report.NetWorth.PayableDebt);

        // Aldığı parayı henüz harcamadıysa net durumu yalnız **tahakkuk eden
        // faiz** kadar bozulmalı: kendi parası 1000, ödediği faiz 97,0103,
        // kalan 902,9897. Gelir tablosunun söylediğiyle birebir aynı sayı —
        // bilanço ile gider raporu ancak böyle tutuyor.
        Assert.Equal("902.9897", report.NetWorth.NetWorth);
        Assert.Equal("400.0000", report.FutureLoad.DebtInstallmentAmount);

        var upcoming = await owner.GetFromJsonAsync<UpcomingPaymentListResponse>(
            "/api/v1/upcoming-payments?asOfDate=2026-08-11&daysAhead=30");
        var debtPayment = Assert.Single(upcoming!.Items);
        Assert.Equal("debt-installment", debtPayment.SourceType);
        Assert.Equal("400.0000", debtPayment.Amount);
        Assert.Equal("2026-09-10", debtPayment.DueDate);
    }

    [Fact]
    public async Task DebtEndpoints_RequireAuthenticationAndValidateContract()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var anonymous = factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized,
            (await anonymous.GetAsync("/api/v1/debts?asOfDate=2026-08-11")).StatusCode);

        using var owner = await CreateAuthenticatedClientAsync(factory, "debt-validation@example.test");
        var account = await CreateAccountAsync(owner);

        using var invalid = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Lender", "expense", "business", "100.0000", "120.0000", null, "TRY",
                "cash", account.Id, null,
                "2026-08-01", "2026-09-01", 1, null, "2026-08-11"));
        Assert.Equal(HttpStatusCode.BadRequest, invalid.StatusCode);

        // Ne toplam ne oran: borcun ne kadara mal olacağı hiç belli değil.
        using var neither = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Lender", "payable", "business", "100.0000", null, null, "TRY",
                "cash", account.Id, null,
                "2026-08-01", "2026-09-01", 1, null, "2026-08-11"));
        Assert.Equal(HttpStatusCode.BadRequest, neither.StatusCode);

        // `unrecorded` dışarıdan gönderilemez; o durum yalnız migration ve
        // eski sürüm yedeklerin ürettiği bir geçmiş kalıntısıdır.
        using var unrecorded = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Lender", "payable", "business", "100.0000", "120.0000", null, "TRY",
                "unrecorded", null, null,
                "2026-08-01", "2026-09-01", 1, null, "2026-08-11"));
        Assert.Equal(HttpStatusCode.BadRequest, unrecorded.StatusCode);
    }

    [Fact]
    public async Task DebtSource_MustBeExactlyOneAndReceivableCannotBeAnExpense()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "debt-source@example.test");
        var account = await CreateAccountAsync(owner);
        var categories = await owner.GetFromJsonAsync<CategoryListResponse>(
            "/api/v1/categories?type=expense");
        var expenseCategory = categories!.Items.First(item => item.DefaultScope == "business");

        // Nakit kaynağı hesap ister, kategori istemez.
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.PostAsJsonAsync(
            "/api/v1/debts",
            Debt("payable", "cash", account.Id, expenseCategory.Id))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.PostAsJsonAsync(
            "/api/v1/debts",
            Debt("payable", "cash", null, null))).StatusCode);

        // Gider kaynağı kategori ister, hesap istemez.
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.PostAsJsonAsync(
            "/api/v1/debts",
            Debt("payable", "expense", account.Id, null))).StatusCode);

        // Alacakta gider kaynağı yok: gideri iki kez saydırırdı.
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.PostAsJsonAsync(
            "/api/v1/debts",
            Debt("receivable", "expense", null, expenseCategory.Id))).StatusCode);

        using var valid = await owner.PostAsJsonAsync(
            "/api/v1/debts", Debt("payable", "expense", null, expenseCategory.Id));
        Assert.Equal(HttpStatusCode.Created, valid.StatusCode);
        var debt = (await valid.Content.ReadFromJsonAsync<DebtResponse>())!;
        Assert.Equal("expense", debt.SourceType);
        Assert.Equal(expenseCategory.Id, debt.CategoryId);
        Assert.Null(debt.OpeningAccountId);

        static CreateDebtRequest Debt(string direction, string source, Guid? accountId, Guid? categoryId) =>
            new("Lender", direction, "business", "300.0000", "330.0000", null, "TRY",
                source, accountId, categoryId,
                "2026-08-01", "2026-09-01", 3, null, "2026-08-11");
    }

    [Fact]
    public async Task IncomeSourcedReceivable_BooksTheSaleAsIncomeAndLeavesTheAccountAlone()
    {
        // "Telefonumu 5.000'e sattım, iki taksitte ödeyecek." Gelir kaynağı
        // eklenmeden önce bu ancak nakit alacak olarak girilebiliyordu: hesap
        // 5.000 azalmış gibi görünüyor, satış da hiç gelir olmuyordu.
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "sale-owner@example.test");
        var account = await CreateAccountAsync(owner);
        var categories = await owner.GetFromJsonAsync<CategoryListResponse>(
            "/api/v1/categories?type=income");
        var incomeCategory = categories!.Items.First(item => item.DefaultScope == "business");

        using var create = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Alıcı", "receivable", "business", "5000.0000", "5000.0000", null, "TRY",
                "income", null, incomeCategory.Id,
                "2026-08-01", "2026-08-15", 2, "Telefon satışı", "2026-08-11"));
        Assert.Equal(HttpStatusCode.Created, create.StatusCode);
        var debt = (await create.Content.ReadFromJsonAsync<DebtResponse>())!;
        Assert.Equal("income", debt.SourceType);
        Assert.Equal(incomeCategory.Id, debt.CategoryId);

        var report = await owner.GetFromJsonAsync<AdvancedFinancialReportResponse>(
            "/api/v1/reports/advanced?year=2026&month=8&asOfDate=2026-08-11&trendMonths=2&daysAhead=30");

        // Satış geliri açılış günü yazıldı; hesaba henüz para girmedi.
        Assert.Equal("5000.0000", report!.PeriodComparison.Current.Income);
        Assert.Equal("0.0000", report.PeriodComparison.Current.Expense);
        var accounts = await owner.GetFromJsonAsync<AccountListResponse>("/api/v1/accounts");
        Assert.Equal("1000.0000", Assert.Single(accounts!.Items).Balance);

        // Tahsilat parayı getirir ama geliri tekrar yazmaz.
        using var collect = await owner.PostAsJsonAsync(
            $"/api/v1/debts/{debt.Id}/payments",
            new RecordDebtPaymentRequest("2500.0000", "2026-08-15", "2026-08-15", account.Id));
        collect.EnsureSuccessStatusCode();

        var afterAccounts = await owner.GetFromJsonAsync<AccountListResponse>("/api/v1/accounts");
        Assert.Equal("3500.0000", Assert.Single(afterAccounts!.Items).Balance);
        var afterReport = await owner.GetFromJsonAsync<AdvancedFinancialReportResponse>(
            "/api/v1/reports/advanced?year=2026&month=8&asOfDate=2026-08-15&trendMonths=2&daysAhead=30");
        Assert.Equal("5000.0000", afterReport!.PeriodComparison.Current.Income);
    }

    [Fact]
    public async Task CategoricalSource_MustMatchTheDirection()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "source-match@example.test");
        var expense = (await owner.GetFromJsonAsync<CategoryListResponse>(
            "/api/v1/categories?type=expense"))!.Items.First(item => item.DefaultScope == "business");
        var income = (await owner.GetFromJsonAsync<CategoryListResponse>(
            "/api/v1/categories?type=income"))!.Items.First(item => item.DefaultScope == "business");

        // Alacak satar, borç tüketir; ters eşleşme parayı yanlış tarafa yazardı.
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.PostAsJsonAsync(
            "/api/v1/debts",
            Debt("payable", "income", income.Id))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.PostAsJsonAsync(
            "/api/v1/debts",
            Debt("receivable", "expense", expense.Id))).StatusCode);

        // Doğru yön, yanlış kategori tipi.
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.PostAsJsonAsync(
            "/api/v1/debts",
            Debt("receivable", "income", expense.Id))).StatusCode);

        static CreateDebtRequest Debt(string direction, string source, Guid categoryId) =>
            new("Karşı taraf", direction, "business", "300.0000", "330.0000", null, "TRY",
                source, null, categoryId,
                "2026-08-01", "2026-09-01", 3, null, "2026-08-11");
    }

    [Fact]
    public async Task InstallmentAmount_BuildsTheTotal_AndThePreviewUsesTheSamePlan()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "debt-installment-amount@example.test");
        var account = await CreateAccountAsync(owner);

        // K17: bankanın taksit tutarı yazılır; toplamı sunucu kurar.
        using var preview = await owner.PostAsJsonAsync(
            "/api/v1/debts/schedule-preview",
            new DebtSchedulePreviewRequest("2026-09-15", 12, InstallmentAmount: "11250.0000"));
        Assert.Equal(HttpStatusCode.OK, preview.StatusCode);
        var plan = (await preview.Content.ReadFromJsonAsync<DebtSchedulePreviewResponse>())!;
        Assert.Equal("135000.0000", plan.TotalRepayment);
        Assert.Equal(12, plan.Installments.Count);
        Assert.Equal("2026-09-15", plan.Installments[0].DueDate);
        Assert.Equal("2027-08-15", plan.Installments[^1].DueDate);
        Assert.All(plan.Installments, item => Assert.Equal("11250.0000", item.Amount));
        Assert.Null(plan.NetToAccount);

        // Kredi formu: çekilen tutar ve masraf verilince hesaba geçen ve faiz
        // ve masraflar da sunucudan gelir (istemci çıkarma yapmaz).
        using var credit = await owner.PostAsJsonAsync(
            "/api/v1/debts/schedule-preview",
            new DebtSchedulePreviewRequest("2026-12-30", 12, InstallmentAmount: "2750.0000",
                Principal: "30000.0000", OpeningFee: "200.0000"));
        var creditPlan = (await credit.Content.ReadFromJsonAsync<DebtSchedulePreviewResponse>())!;
        Assert.Equal("33000.0000", creditPlan.TotalRepayment);
        Assert.Equal("29800.0000", creditPlan.NetToAccount);
        Assert.Equal("3200.0000", creditPlan.InterestAndFees);

        // Toplamla önizleme: yuvarlama farkı son taksitte, borcun planıyla aynı.
        using var byTotal = await owner.PostAsJsonAsync(
            "/api/v1/debts/schedule-preview",
            new DebtSchedulePreviewRequest("2026-09-01", 3, Amount: "1000.0000"));
        var even = (await byTotal.Content.ReadFromJsonAsync<DebtSchedulePreviewResponse>())!;
        Assert.Equal(["333.3333", "333.3333", "333.3334"], even.Installments.Select(item => item.Amount));

        using var created = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Banka", "payable", "business", "120000.0000", null, null, "TRY",
                "cash", account.Id, null,
                "2026-08-11", "2026-09-15", 12, "Kredi", "2026-08-11",
                InstallmentAmount: "11250.0000"));
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        var debt = (await created.Content.ReadFromJsonAsync<DebtResponse>())!;
        Assert.Equal("135000.0000", debt.TotalRepayment);
        Assert.Equal(
            plan.Installments.Select(item => (item.DueDate, item.Amount)),
            debt.Installments.Select(item => (item.DueDate!, item.Amount)));

        // Taksit tutarı toplam ya da oranla birlikte gönderilmez; ikisi de yoksa
        // önizleme reddedilir.
        using var both = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Banka", "payable", "business", "120000.0000", "135000.0000", null, "TRY",
                "cash", account.Id, null,
                "2026-08-11", "2026-09-15", 12, null, "2026-08-11",
                InstallmentAmount: "11250.0000"));
        Assert.Equal(HttpStatusCode.BadRequest, both.StatusCode);
        using var empty = await owner.PostAsJsonAsync(
            "/api/v1/debts/schedule-preview",
            new DebtSchedulePreviewRequest("2026-09-01", 3));
        Assert.Equal(HttpStatusCode.BadRequest, empty.StatusCode);

        // Taksitlerin toplamı alınan paradan az olamaz; genel doğrulama değil,
        // ekranın söyleyebileceği kendi kodu döner.
        using var below = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Banka", "payable", "business", "30000.0000", null, null, "TRY",
                "cash", account.Id, null,
                "2026-08-11", "2026-09-15", 12, "Kredi", "2026-08-11",
                InstallmentAmount: "2400.0000"));
        Assert.Equal(HttpStatusCode.BadRequest, below.StatusCode);
        Assert.Equal(
            "debt.repayment_below_principal",
            (await below.Content.ReadFromJsonAsync<System.Text.Json.Nodes.JsonNode>())?["code"]?.GetValue<string>());
    }

    [Fact]
    public async Task DebtList_IncludesARecordWithoutAPerson()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "debt-list-personless@example.test");
        var account = await CreateAccountAsync(owner);

        // Kişisiz kayıt (ADR 0022 İ1) listeyi düşürmez; adı boş döner.
        using var created = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                null, "payable", "personal", "1200.0000", "1200.0000", null, "TRY",
                "cash", account.Id, null, "2026-08-11", "2026-09-11", 3, "Taksitli borç", "2026-08-11"));
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);

        using var list = await owner.GetAsync("/api/v1/debts?asOfDate=2026-08-11");
        Assert.Equal(HttpStatusCode.OK, list.StatusCode);
        var items = (await list.Content.ReadFromJsonAsync<DebtListResponse>())!.Items;
        var item = Assert.Single(items);
        Assert.Null(item.CounterpartyId);
        Assert.Equal(string.Empty, item.CounterpartyName);
    }

    [Fact]
    public async Task InterestRate_AndTotalRepayment_AreTwoWaysToSayTheSameThing()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(factory, "debt-interest@example.test");
        var account = await CreateAccountAsync(owner);

        // Toplamı veren kullanıcı oranı öğrenir.
        using var fromTotal = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Lender", "payable", "business", "300.0000", "400.0000", null, "TRY",
                "cash", account.Id, null,
                "2026-08-01", "2026-09-01", 4, null, "2026-08-11"));
        Assert.Equal(HttpStatusCode.Created, fromTotal.StatusCode);
        var byTotal = (await fromTotal.Content.ReadFromJsonAsync<DebtResponse>())!;
        Assert.Equal("151.0780", byTotal.AnnualInterestRate);
        Assert.Equal("400.0000", byTotal.TotalRepayment);
        Assert.Equal("100.0000", byTotal.TotalInterest);

        // Oranı veren kullanıcı toplamı öğrenir.
        using var fromRate = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Lender", "payable", "business", "300.0000", null, "10.0000", "TRY",
                "cash", account.Id, null,
                "2026-08-01", "2026-09-01", 3, null, "2026-08-11"));
        Assert.Equal(HttpStatusCode.Created, fromRate.StatusCode);
        var byRate = (await fromRate.Content.ReadFromJsonAsync<DebtResponse>())!;
        Assert.Equal("305.0138", byRate.TotalRepayment);

        // İkisi birden gelip çelişirse sessizce biri seçilmez.
        using var conflict = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Lender", "payable", "business", "300.0000", "400.0000", "10.0000", "TRY",
                "cash", account.Id, null,
                "2026-08-01", "2026-09-01", 3, null, "2026-08-11"));
        Assert.Equal(HttpStatusCode.BadRequest, conflict.StatusCode);
    }

    [Fact]
    public async Task ReceivableDebt_AcceptsZeroInterestAndEqualRepayment()
    {
        await using var factory = new BusinessFinanceApiFactory();
        using var owner = await CreateAuthenticatedClientAsync(
            factory, "receivable-owner@example.test");
        var account = await CreateAccountAsync(owner);

        using var create = await owner.PostAsJsonAsync(
            "/api/v1/debts",
            new CreateDebtRequest(
                "Synthetic Borrower", "receivable", "business", "60.0000", "60.0000", null, "TRY",
                "cash", account.Id, null,
                "2026-08-13", "2026-08-13", 2, null, "2026-08-13"));

        Assert.Equal(HttpStatusCode.Created, create.StatusCode);
        var debt = (await create.Content.ReadFromJsonAsync<DebtResponse>())!;
        Assert.Equal("receivable", debt.Direction);
        Assert.Equal(["30.0000", "30.0000"], debt.Installments.Select(item => item.Amount));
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
            new CreateAccountRequest("Debt Account", "bank", "TRY", "1000.0000"));
        response.EnsureSuccessStatusCode();
        return (await response.Content.ReadFromJsonAsync<AccountResponse>())!;
    }
}
