using System.Linq.Expressions;
using System.Reflection;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using BusinessFinance.Application.Accounts.DeleteAccount;
using BusinessFinance.Domain;
using BusinessFinance.Infrastructure.Persistence;

namespace BusinessFinance.Infrastructure.Accounts;

internal sealed class EfUnusedAccountDeletion(BusinessFinanceDbContext dbContext)
    : IUnusedAccountDeletion
{
    public async Task<UnusedAccountDeletionResult> DeleteOwnedIfUnusedAsync(
        Guid accountId,
        Guid userId,
        CancellationToken cancellationToken)
    {
        var account = await dbContext.Accounts.SingleOrDefaultAsync(
            candidate => candidate.Id == accountId && candidate.UserId == userId,
            cancellationToken);
        if (account is null)
        {
            return UnusedAccountDeletionResult.NotFound;
        }

        if (await HasFinancialReferencesAsync(accountId, userId, cancellationToken))
        {
            return UnusedAccountDeletionResult.InUse;
        }

        dbContext.Accounts.Remove(account);
        try
        {
            await dbContext.SaveChangesAsync(cancellationToken);
            return UnusedAccountDeletionResult.Deleted;
        }
        catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
        {
            dbContext.Entry(account).State = EntityState.Unchanged;
            return UnusedAccountDeletionResult.InUse;
        }
    }

    public async Task<bool?> IsInUseAsync(
        Guid accountId,
        Guid userId,
        CancellationToken cancellationToken)
    {
        var owned = await dbContext.Accounts.AnyAsync(
            candidate => candidate.Id == accountId && candidate.UserId == userId,
            cancellationToken);
        return owned
            ? await HasFinancialReferencesAsync(accountId, userId, cancellationToken)
            : null;
    }

    /// <summary>
    /// Hesaba bağlanan her yabancı anahtar modelden okunur ve her biri için
    /// tek bir "var mı" sorgusu çalışır. Elle tutulan tablo listesi yeni bir
    /// kayıt türü eklendiğinde eksik kalıyordu (POS tahsilatı, kişi ödemesi,
    /// kasa sayımı); silme yine de yabancı anahtar hatasıyla korunuyordu ama
    /// "kullanılıyor mu" sorusu yanlış cevap verirdi (27 Kasım 2026). Sorgu
    /// süzgeçleri (silinmiş plan) yok sayılır: o kayıt da hesabı tutar.
    /// </summary>
    private async Task<bool> HasFinancialReferencesAsync(
        Guid accountId,
        Guid userId,
        CancellationToken cancellationToken)
    {
        var account = dbContext.Model.FindEntityType(typeof(Account))!;
        var keys = dbContext.Model.GetEntityTypes()
            .Where(type => !type.IsOwned() && !type.HasSharedClrType)
            .SelectMany(type => type.GetForeignKeys())
            .Where(key => key.PrincipalEntityType == account && !key.IsOwnership);
        foreach (var key in keys)
        {
            var columns = key.Properties
                .Select((property, index) => (
                    property.Name,
                    property.ClrType,
                    Value: key.PrincipalKey.Properties[index].Name switch
                    {
                        nameof(Account.Id) => accountId,
                        nameof(Account.UserId) => userId,
                        var other => throw new InvalidOperationException(
                            $"Unexpected account key property {other}.")
                    }))
                .ToArray();
            var task = (Task<bool>)AnyReferenceMethod
                .MakeGenericMethod(key.DeclaringEntityType.ClrType)
                .Invoke(this, [columns, cancellationToken])!;
            if (await task)
            {
                return true;
            }
        }

        return false;
    }

    private static readonly MethodInfo AnyReferenceMethod = typeof(EfUnusedAccountDeletion)
        .GetMethod(nameof(AnyReferenceAsync), BindingFlags.NonPublic | BindingFlags.Instance)!;

    private Task<bool> AnyReferenceAsync<TEntity>(
        (string Name, Type ClrType, Guid Value)[] columns,
        CancellationToken cancellationToken)
        where TEntity : class
    {
        var entity = Expression.Parameter(typeof(TEntity), "entity");
        Expression? body = null;
        foreach (var (name, clrType, value) in columns)
        {
            var property = Expression.Call(
                typeof(EF), nameof(EF.Property), [clrType], entity, Expression.Constant(name));
            var equals = Expression.Equal(property, Expression.Constant(value, clrType));
            body = body is null ? equals : Expression.AndAlso(body, equals);
        }

        return dbContext.Set<TEntity>()
            .IgnoreQueryFilters()
            .AnyAsync(Expression.Lambda<Func<TEntity, bool>>(body!, entity), cancellationToken);
    }

    private static bool IsForeignKeyViolation(DbUpdateException exception)
    {
        return exception.InnerException is SqlException { Number: 547 };
    }
}
