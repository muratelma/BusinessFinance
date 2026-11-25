using BusinessFinance.Application.RecurringTransactions;
using BusinessFinance.Domain;

namespace BusinessFinance.Application.Tests.RecurringTransactions;

/// <summary>
/// Abonelik tekrarlayan planın bir biçimidir (24 Kasım 2026): hizmet anahtarı,
/// ücretsiz deneme ve "iptal ettim" planın alanları ve eylemleridir.
/// </summary>
public sealed class SubscriptionUseCaseTests
{
    private static readonly Guid UserId = Guid.NewGuid();
    private static readonly DateTimeOffset Now = new(2026, 11, 24, 9, 0, 0, TimeSpan.Zero);

    private static CreateRecurringTransactionUseCase CreateUseCase(
        FakeRecurringRepository repository,
        FakeCategoryRepository categories,
        CreditCard? card = null,
        bool hasBusiness = false) => new(
            new FakeCurrentUser(UserId),
            new FakeAccountRepository(),
            card is null ? new FakeCreditCardRepository() : new FakeCreditCardRepository(card),
            categories,
            new FakeUserProfileRepository(hasBusiness),
            repository);

    private static CreditCard Card(TransactionScope? scope = null) => new(
        Guid.NewGuid(), UserId, "Ortak kart", new Money(50000m, CurrencyCode.TRY), 10, 20, defaultScope: scope);

    private static CreateRecurringTransactionCommand Command(
        CreditCard? card,
        decimal? amount,
        string serviceKey = "netflix",
        DateOnly? trialEndsOn = null,
        SubscriptionTrialIntent? intent = null,
        TransactionScope? scope = null) => new(
            card is null ? null : RecurringSourceType.CreditCard,
            null,
            card?.Id,
            Guid.Empty,
            amount,
            CurrencyCode.TRY,
            RecurringTransactionKind.Expense,
            scope,
            RecurrenceFrequency.Monthly,
            trialEndsOn ?? new DateOnly(2026, 11, 28),
            null,
            MonthEndBehavior.ClampToLastDay,
            "Netflix",
            ServiceKey: serviceKey,
            TrialEndsOn: trialEndsOn,
            TrialIntent: intent,
            TrialReminderDays: intent is null ? null : 1);

    [Fact]
    public async Task Create_OpensTheSubscriptionCategoryOnceAndBothSidesCanUseIt()
    {
        var card = Card(TransactionScope.Business);
        var repository = new FakeRecurringRepository();
        var categories = new FakeCategoryRepository();
        var useCase = CreateUseCase(repository, categories, card, hasBusiness: true);

        var first = await useCase.ExecuteAsync(Command(card, 899m, "chatgpt"));
        var second = await useCase.ExecuteAsync(Command(card, 229.99m, scope: TransactionScope.Personal));

        Assert.True(first.IsSuccess);
        Assert.True(second.IsSuccess);
        var category = Assert.Single(categories.Items);
        Assert.Equal(CategoryRole.Subscriptions, category.Role);
        Assert.Null(category.DefaultScope);
        Assert.Equal(TransactionScope.Business, first.Value.Scope);
        Assert.Equal(TransactionScope.Personal, second.Value.Scope);
        Assert.Equal("chatgpt", first.Value.ServiceKey);
    }

    [Fact]
    public async Task Create_KeepsAUserCategoryWithTheSameNameAndOpensItsOwn()
    {
        var own = new Category(Guid.NewGuid(), UserId, "Abonelikler", CategoryType.Expense, TransactionScope.Personal);
        var card = Card();
        var categories = new FakeCategoryRepository(own);
        var useCase = CreateUseCase(new FakeRecurringRepository(), categories, card);

        var result = await useCase.ExecuteAsync(Command(card, 59.99m, "spotify"));

        Assert.True(result.IsSuccess);
        Assert.Equal(2, categories.Items.Count);
        Assert.Null(own.Role);
        Assert.NotEqual(own.Id, result.Value.CategoryId);
    }

    [Fact]
    public async Task Create_TrialThatWillBeCancelled_NeedsNoAmountOrSourceAndNeverGenerates()
    {
        var repository = new FakeRecurringRepository();
        var useCase = CreateUseCase(repository, new FakeCategoryRepository());

        var result = await useCase.ExecuteAsync(Command(
            null, null, "chatgpt", new DateOnly(2026, 11, 27), SubscriptionTrialIntent.Cancel));

        Assert.True(result.IsSuccess);
        var plan = Assert.Single(repository.Recurring);
        Assert.True(plan.HoldsForTrial);
        Assert.False(plan.GeneratesOccurrences);
        Assert.Null(plan.AmountValue);
        Assert.Null(plan.SourceType);
        Assert.Empty(await repository.ListDueAsync(UserId, new DateOnly(2027, 6, 1), CancellationToken.None));
    }

    [Fact]
    public async Task Create_TrialThatWillContinue_StillRequiresAmountAndSource()
    {
        var useCase = CreateUseCase(new FakeRecurringRepository(), new FakeCategoryRepository());

        var result = await useCase.ExecuteAsync(Command(
            null, null, "chatgpt", new DateOnly(2026, 11, 27), SubscriptionTrialIntent.Continue));

        Assert.False(result.IsSuccess);
    }

    [Fact]
    public async Task Create_TrialWithoutAServiceKey_IsRefused()
    {
        var card = Card();
        var useCase = CreateUseCase(new FakeRecurringRepository(), new FakeCategoryRepository(
            new Category(Guid.NewGuid(), UserId, "Kira", CategoryType.Expense)), card);
        var command = Command(card, 100m, trialEndsOn: new DateOnly(2026, 11, 27), intent: SubscriptionTrialIntent.Continue)
            with
        { ServiceKey = null };

        var result = await useCase.ExecuteAsync(command);

        Assert.False(result.IsSuccess);
        Assert.Equal("recurring.validation", result.Error.Code);
    }

    [Fact]
    public async Task EndSubscription_DropsFuturePendingAndKeepsTheOverdueOne()
    {
        var card = Card();
        var category = new Category(Guid.NewGuid(), UserId, "Abonelikler", CategoryType.Expense);
        var plan = new RecurringTransaction(
            Guid.NewGuid(), UserId, card, category, new Money(229.99m, CurrencyCode.TRY),
            RecurringTransactionKind.Expense, TransactionScope.Personal, RecurrenceFrequency.Monthly,
            new DateOnly(2026, 10, 28), description: "Netflix",
            subscription: new SubscriptionTerms("netflix"));
        var overdue = RecurringTransactionOccurrence.Create(Guid.NewGuid(), plan, new DateOnly(2026, 10, 28));
        plan.AdvanceAfter(new DateOnly(2026, 10, 28));
        var upcoming = RecurringTransactionOccurrence.Create(Guid.NewGuid(), plan, new DateOnly(2026, 11, 28));
        plan.AdvanceAfter(new DateOnly(2026, 11, 28));
        var repository = new FakeRecurringRepository(plan, null, null, overdue, upcoming);
        var useCase = new EndSubscriptionUseCase(new FakeCurrentUser(UserId), repository, new FixedTimeProvider(Now));

        var result = await useCase.ExecuteAsync(new EndSubscriptionCommand(plan.Id));

        Assert.True(result.IsSuccess);
        Assert.Equal([upcoming], repository.Removed);
        Assert.Equal([overdue], repository.Occurrences);
        Assert.False(plan.IsActive);
        Assert.Null(plan.NextOccurrenceDate);
        Assert.Equal(1, plan.GeneratedOccurrenceCount);
        Assert.Equal(new DateOnly(2026, 11, 24), plan.EndDate);
    }

    [Fact]
    public async Task EndSubscription_OnAPlainPlan_IsRefused()
    {
        var card = Card();
        var category = new Category(Guid.NewGuid(), UserId, "Kira", CategoryType.Expense);
        var plan = new RecurringTransaction(
            Guid.NewGuid(), UserId, card, category, new Money(100m, CurrencyCode.TRY),
            RecurringTransactionKind.Expense, TransactionScope.Personal, RecurrenceFrequency.Monthly,
            new DateOnly(2026, 12, 1));
        var useCase = new EndSubscriptionUseCase(
            new FakeCurrentUser(UserId), new FakeRecurringRepository(plan), new FixedTimeProvider(Now));

        var result = await useCase.ExecuteAsync(new EndSubscriptionCommand(plan.Id));

        Assert.False(result.IsSuccess);
        Assert.Equal("recurring.not_subscription", result.Error.Code);
    }

    [Fact]
    public async Task Summary_SplitsYearlyFeesIntoMonthsAndLeavesTrialsOut()
    {
        var card = Card();
        var category = new Category(Guid.NewGuid(), UserId, "Abonelikler", CategoryType.Expense);
        RecurringTransaction Plan(string key, decimal amount, RecurrenceFrequency frequency, SubscriptionTerms? terms = null) => new(
            Guid.NewGuid(), UserId, card, category, new Money(amount, CurrencyCode.TRY),
            RecurringTransactionKind.Expense, TransactionScope.Personal, frequency,
            new DateOnly(2026, 12, 1), subscription: terms ?? new SubscriptionTerms(key));
        var repository = new FakeRecurringRepository();
        repository.Recurring.Add(Plan("netflix", 229.99m, RecurrenceFrequency.Monthly));
        repository.Recurring.Add(Plan("google-one", 449.99m, RecurrenceFrequency.Yearly));
        repository.Recurring.Add(Plan("chatgpt", 899m, RecurrenceFrequency.Monthly,
            new SubscriptionTerms("chatgpt", new DateOnly(2026, 11, 27), SubscriptionTrialIntent.Continue, 1)));
        var paused = Plan("spotify", 59.99m, RecurrenceFrequency.Monthly);
        paused.Deactivate();
        repository.Recurring.Add(paused);
        repository.Recurring.Add(new RecurringTransaction(
            Guid.NewGuid(), UserId, card, category, new Money(14000m, CurrencyCode.TRY),
            RecurringTransactionKind.Expense, TransactionScope.Business, RecurrenceFrequency.Monthly,
            new DateOnly(2026, 12, 5)));

        var result = await new GetSubscriptionSummaryUseCase(new FakeCurrentUser(UserId), repository)
            .ExecuteAsync();

        Assert.True(result.IsSuccess);
        Assert.Equal(229.99m + 37.4992m, result.Value.MonthlyTotal);
        Assert.Equal(3, result.Value.Count);
        Assert.Equal(1, result.Value.TrialCount);
        Assert.Equal(new DateOnly(2026, 11, 27), result.Value.NextTrialEndsOn);
    }
}
