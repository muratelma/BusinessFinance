namespace BusinessFinance.Domain;

public sealed class Account
{
    public const int MaximumNameLength = 100;

    public Guid Id { get; }
    public Guid UserId { get; }
    public string Name { get; private set; }

    /// <summary>
    /// Adın karşılaştırma anahtarı (<see cref="NameKeys"/>): "bu ad zaten var
    /// mı?" denetimi ve veritabanındaki teklik bunu okur.
    /// </summary>
    public string NameKey { get; private set; }
    public AccountType Type { get; }
    public CurrencyCode Currency { get; }
    public decimal OpeningBalance { get; }
    public bool IsActive { get; private set; }

    /// <summary>
    /// Bu hesap üzerinden girilen kayıtların varsayılan kapsamı.
    /// </summary>
    /// <remarks>
    /// Boş olması meşrudur ve eksik veri değildir: tek hesabıyla her şeyi
    /// yöneten esnaf için kapsam kategoriden türer. Boş bırakmak "kapsamı
    /// bilmiyorum" değil, "bu hesap kapsamı belirlemiyor" demektir.
    /// </remarks>
    public TransactionScope? DefaultScope { get; private set; }

    /// <summary>
    /// Bu hesap kasadır: gün sonu nakit satışı buraya yazar, "zaten girilmiş"
    /// okumaları ve Kasa sayfası yalnız bunu okur (Kasa D1-a, 24 Kasım 2026).
    /// </summary>
    /// <remarks>
    /// Kullanıcı başına en çok bir tanedir (ana POS deseni: başkası
    /// işaretlenince eskisinden kalkar; SQL'de süzgeçli tekil indeks). Yalnız
    /// etkin nakit hesap kasa olabilir ve kapsamı <c>Şahsi</c> olamaz (D1-d).
    /// Pasife alınan hesabın işareti düşer. Var olan hesaplarda işaret yoktur;
    /// geçmişi bilinmeyen bilgi uydurulmaz.
    /// </remarks>
    public bool IsCashRegister { get; private set; }

    public Account(
        Guid id,
        Guid userId,
        string name,
        AccountType type,
        CurrencyCode currency,
        decimal openingBalance = 0m,
        TransactionScope? defaultScope = null)
    {
        if (id == Guid.Empty)
        {
            throw new ArgumentException("Account id cannot be empty.", nameof(id));
        }

        if (userId == Guid.Empty)
        {
            throw new ArgumentException("User id cannot be empty.", nameof(userId));
        }

        if (string.IsNullOrWhiteSpace(name))
        {
            throw new ArgumentException("Account name is required.", nameof(name));
        }

        var normalizedName = name.Trim();
        if (normalizedName.Length > MaximumNameLength)
        {
            throw new ArgumentException(
                $"Account name cannot exceed {MaximumNameLength} characters.",
                nameof(name));
        }

        if (type is not AccountType.Cash and not AccountType.Bank)
        {
            throw new ArgumentOutOfRangeException(
                nameof(type),
                type,
                "Account type is not supported.");
        }

        if (currency != CurrencyCode.TRY)
        {
            throw new ArgumentOutOfRangeException(
                nameof(currency),
                currency,
                "Only TRY currency is currently supported.");
        }

        if (openingBalance < 0)
        {
            throw new ArgumentOutOfRangeException(
                nameof(openingBalance),
                "Opening balance cannot be negative.");
        }

        Id = id;
        UserId = userId;
        Name = normalizedName;
        NameKey = NameKeys.Of(normalizedName);
        Type = type;
        Currency = currency;
        OpeningBalance = openingBalance;
        IsActive = true;
        DefaultScope = TransactionScopeGuard.ValidateOptional(
            defaultScope,
            nameof(defaultScope));
    }

    /// <summary>
    /// Varsayılan kapsamı belirler; <c>null</c> vermek etiketi kaldırır.
    /// </summary>
    public void SetDefaultScope(TransactionScope? defaultScope)
    {
        var validated = TransactionScopeGuard.ValidateOptional(
            defaultScope,
            nameof(defaultScope));
        if (IsCashRegister && validated == TransactionScope.Personal)
        {
            throw new InvalidOperationException(
                "The cash register cannot be a personal account.");
        }

        DefaultScope = validated;
    }

    /// <summary>
    /// Hesabı kasa olarak işaretler. Önceki kasanın işaretini kaldırmak
    /// çağıranın işidir (aynı yazmada).
    /// </summary>
    public void MarkAsCashRegister()
    {
        if (Type != AccountType.Cash || !IsActive)
        {
            throw new InvalidOperationException(
                "Only an active cash account can be the cash register.");
        }

        if (DefaultScope == TransactionScope.Personal)
        {
            throw new InvalidOperationException(
                "The cash register cannot be a personal account.");
        }

        IsCashRegister = true;
    }

    public void ClearCashRegister()
    {
        IsCashRegister = false;
    }


    public void Rename(string name)
    {
        if (string.IsNullOrWhiteSpace(name))
        {
            throw new ArgumentException("Account name is required.", nameof(name));
        }

        var normalizedName = name.Trim();
        if (normalizedName.Length > MaximumNameLength)
        {
            throw new ArgumentException(
                $"Account name cannot exceed {MaximumNameLength} characters.",
                nameof(name));
        }

        NameKey = NameKeys.AfterRename(Name, NameKey, normalizedName);
        Name = normalizedName;
    }

    /// <summary>
    /// Bu kaydı, aynı adı taşıyan daha eski bir kayıttan ayrı tutar; yalnız
    /// yükseltme ve geri yükleme içindir (<see cref="NameKeys.Apart"/>).
    /// </summary>
    public void KeepApartFromSameName() => NameKey = NameKeys.Apart(Name, Id);

    public void Deactivate()
    {
        IsActive = false;
        // Pasif hesap kasa olamaz; Kasa yeniden sorar (D1-a, Ö6).
        IsCashRegister = false;
    }

    public void Activate()
    {
        IsActive = true;
    }
}
