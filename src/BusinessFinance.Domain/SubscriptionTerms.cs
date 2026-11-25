namespace BusinessFinance.Domain;

/// <summary>
/// Planı abonelik yapan bilgiler: hizmet anahtarı ve varsa ücretsiz deneme.
/// </summary>
/// <remarks>
/// Deneme ya bütünüyle vardır (bitiş günü ve niyet) ya hiç yoktur; hatırlatma
/// yalnız denemede anlamlıdır. Hatırlatma bir para hareketi değildir.
/// </remarks>
public sealed record SubscriptionTerms
{
    public SubscriptionTerms(
        string serviceKey,
        DateOnly? trialEndsOn = null,
        SubscriptionTrialIntent? trialIntent = null,
        int? trialReminderDays = null)
    {
        var key = serviceKey?.Trim() ?? string.Empty;
        if (key.Length == 0 || key.Length > RecurringTransaction.MaximumServiceKeyLength ||
            !key.All(c => c is >= 'a' and <= 'z' or >= '0' and <= '9' or '-'))
        {
            throw new ArgumentException(
                "Service key must be lowercase letters, digits or hyphens.",
                nameof(serviceKey));
        }

        if ((trialEndsOn is null) != (trialIntent is null))
        {
            throw new ArgumentException("A trial needs both an end date and an intent.", nameof(trialIntent));
        }

        if (trialIntent is SubscriptionTrialIntent intent && !Enum.IsDefined(intent))
        {
            throw new ArgumentOutOfRangeException(nameof(trialIntent), trialIntent, "Trial intent is not supported.");
        }

        if (trialReminderDays is int days &&
            (trialEndsOn is null || days < 0 || days > RecurringTransaction.MaximumTrialReminderDays))
        {
            throw new ArgumentOutOfRangeException(nameof(trialReminderDays), "Reminder days are out of range.");
        }

        ServiceKey = key;
        TrialEndsOn = trialEndsOn;
        TrialIntent = trialIntent;
        TrialReminderDays = trialReminderDays;
    }

    public string ServiceKey { get; }
    public DateOnly? TrialEndsOn { get; }
    public SubscriptionTrialIntent? TrialIntent { get; }
    public int? TrialReminderDays { get; }
}
