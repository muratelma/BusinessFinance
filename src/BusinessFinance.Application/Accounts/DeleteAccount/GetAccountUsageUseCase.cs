using BusinessFinance.Application.Abstractions.Authentication;
using BusinessFinance.Application.Abstractions.Results;

namespace BusinessFinance.Application.Accounts.DeleteAccount;

/// <summary>
/// Silme onayından önce sorulur: kullanılmış hesap silinmez, pasife alınır.
/// Uygulama paneli buna göre açar (27 Kasım 2026); silme ucu yine kendi
/// denetimini yapar.
/// </summary>
public sealed class GetAccountUsageUseCase(
    ICurrentUser currentUser,
    IUnusedAccountDeletion accountDeletion)
{
    public async Task<ApplicationResult<bool>> ExecuteAsync(
        Guid accountId,
        CancellationToken cancellationToken = default)
    {
        if (currentUser.UserId is not Guid userId || userId == Guid.Empty)
        {
            return ApplicationResult<bool>.Failure(AccountErrors.AuthenticationRequired);
        }

        var inUse = await accountDeletion.IsInUseAsync(accountId, userId, cancellationToken);
        return inUse is bool value
            ? ApplicationResult<bool>.Success(value)
            : ApplicationResult<bool>.Failure(AccountErrors.NotFound(accountId));
    }
}
