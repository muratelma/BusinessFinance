namespace BusinessFinance.Application.Accounts.DeleteAccount;

public enum UnusedAccountDeletionResult
{
    Deleted,
    NotFound,
    InUse
}

public interface IUnusedAccountDeletion
{
    Task<UnusedAccountDeletionResult> DeleteOwnedIfUnusedAsync(
        Guid accountId,
        Guid userId,
        CancellationToken cancellationToken);

    /// <summary>
    /// Hesabı herhangi bir kayıt kullanıyor mu (silinemez, pasife alınır).
    /// Hesap yoksa ya da başkasınınsa <c>null</c>.
    /// </summary>
    Task<bool?> IsInUseAsync(
        Guid accountId,
        Guid userId,
        CancellationToken cancellationToken);
}
