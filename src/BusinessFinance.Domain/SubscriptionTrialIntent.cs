namespace BusinessFinance.Domain;

/// <summary>
/// Ücretsiz denemenin sonunda kullanıcının niyeti. Uygulama sağlayıcıdaki
/// üyeliği bilmez; niyet yalnız ücretin planlanıp planlanmayacağını söyler.
/// </summary>
public enum SubscriptionTrialIntent : byte
{
    /// <summary>Deneme bitince ücretli devam edecek: ilk vade deneme bitişidir.</summary>
    Continue = 1,

    /// <summary>Deneme bitmeden iptal edecek: plan ücret üretmez.</summary>
    Cancel = 2
}
