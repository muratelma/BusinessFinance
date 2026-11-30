using BusinessFinance.Api.Contracts;

namespace BusinessFinance.Api.Features.Accounts;

public sealed record CreateAccountRequest(
    string Name,
    string Type,
    string Currency,
    string OpeningBalance = "0",
    string? DefaultScope = null);

/// <summary>
/// Hesabın tam güncel hâli. <see cref="DefaultScope"/> boş gönderilirse
/// varsayılan kapsam kaldırılır; alan yetkilidir, "dokunma" anlamına gelmez.
/// </summary>
public sealed record UpdateAccountRequest(
    string Name,
    bool IsActive,
    string? DefaultScope = null);

public sealed record AccountResponse(
    Guid Id,
    string Name,
    string Type,
    string Currency,
    bool IsActive,
    string OpeningBalance,
    string Balance,
    string? DefaultScope,
    // Hesap kasa olarak işaretli mi (Kasa D1-a); kullanıcı başına en çok bir.
    bool IsCashRegister = false);

/// <summary>Hesabı bir kayıt kullanıyor mu: kullanılmış hesap silinmez.</summary>
public sealed record UsageResponse(bool InUse);

public sealed record AccountListResponse(
    IReadOnlyList<AccountResponse> Items,
    PaginationMetadata Pagination);
