using Microsoft.EntityFrameworkCore;
using BusinessFinance.Application.Counterparties;
using BusinessFinance.Domain;
using BusinessFinance.Infrastructure.Persistence;
using Microsoft.Data.SqlClient;

namespace BusinessFinance.Infrastructure.Counterparties;

internal sealed class EfCounterpartyRepository(BusinessFinanceDbContext dbContext)
    : ICounterpartyRepository
{
    public async Task<IReadOnlyList<CounterpartyBalanceSummary>> ListBalancesAsync(
        Guid userId,
        CounterpartyBalanceFilter filter,
        bool? isActive,
        DateOnly asOfDate,
        CancellationToken cancellationToken)
    {
        var query = ProjectBalances(userId, asOfDate);

        if (isActive is bool active)
        {
            query = query.Where(row => row.IsActive == active);
        }

        query = filter switch
        {
            CounterpartyBalanceFilter.Open =>
                query.Where(row => row.Receivable != 0m || row.Payable != 0m),
            CounterpartyBalanceFilter.Settled =>
                query.Where(row => row.Receivable == 0m && row.Payable == 0m),
            _ => query
        };

        // Sıralama da veritabanında: açık hesabı en büyük olan başta, eşitlikte
        // ada göre. Bellekte sıralamak, listenin tamamını okumayı zorunlu
        // kılardı.
        var rows = await query
            .OrderByDescending(row => Math.Abs(row.Receivable - row.Payable))
            .ThenBy(row => row.Name)
            .ToArrayAsync(cancellationToken);

        return await SummariesAsync(rows, userId, asOfDate, cancellationToken);
    }

    public async Task<CounterpartyBalanceSummary?> FindBalanceAsync(
        Guid counterpartyId,
        Guid userId,
        DateOnly asOfDate,
        CancellationToken cancellationToken)
    {
        var row = await ProjectBalances(userId, asOfDate)
            .SingleOrDefaultAsync(candidate => candidate.Id == counterpartyId, cancellationToken);

        return row is null ? null : (await SummariesAsync([row], userId, asOfDate, cancellationToken))[0];
    }

    /// <summary>
    /// Bakiye satırlarına gecikmiş tutarı ve sıradaki vadeyi ekler: ödemeler
    /// önce en eski alımı düşürür (<see cref="CounterpartyAging"/>).
    /// </summary>
    private async Task<IReadOnlyList<CounterpartyBalanceSummary>> SummariesAsync(
        IReadOnlyList<BalanceRow> rows,
        Guid userId,
        DateOnly asOfDate,
        CancellationToken cancellationToken)
    {
        var payments = new Dictionary<(Guid, DebtDirection), decimal>();
        var openings = new Dictionary<(Guid, DebtDirection), decimal>();
        foreach (var row in rows)
        {
            payments[(row.Id, DebtDirection.Receivable)] = row.ReceivablePayments;
            payments[(row.Id, DebtDirection.Payable)] = row.PayablePayments;
            openings[(row.Id, DebtDirection.Receivable)] = row.OpeningReceivable;
            openings[(row.Id, DebtDirection.Payable)] = row.OpeningPayable;
        }

        var aging = await CounterpartyAging.ComputeAsync(
            dbContext, userId, [.. rows.Select(row => row.Id)], payments, openings, asOfDate, cancellationToken);
        return [.. rows.Select(row =>
        {
            var receivable = aging.GetValueOrDefault((row.Id, DebtDirection.Receivable));
            var payable = aging.GetValueOrDefault((row.Id, DebtDirection.Payable));
            return new CounterpartyBalanceSummary(
                row.Id,
                row.Name,
                row.IsActive,
                row.Receivable,
                row.Payable,
                receivable?.Overdue ?? 0m,
                payable?.Overdue ?? 0m,
                receivable?.NextDueDate,
                receivable?.NextDueAmount ?? 0m,
                payable?.NextDueDate,
                payable?.NextDueAmount ?? 0m,
                row.Scope,
                receivable?.OldestOverdueDate,
                payable?.OldestOverdueDate,
                // Devreden bakiye en eski kalemdir; ödemeler onu kapatamadıysa açıktır.
                new OpenItemCounts(
                    receivable?.OpenCharges ?? 0, receivable?.OpenLoans ?? 0,
                    row.OpeningReceivable > row.ReceivablePayments),
                new OpenItemCounts(
                    payable?.OpenCharges ?? 0, payable?.OpenLoans ?? 0,
                    row.OpeningPayable > row.PayablePayments));
        })];
    }

    public Task<Counterparty?> FindOwnedByIdAsync(
        Guid counterpartyId,
        Guid userId,
        CancellationToken cancellationToken)
    {
        return dbContext.Counterparties.SingleOrDefaultAsync(
            counterparty => counterparty.Id == counterpartyId && counterparty.UserId == userId,
            cancellationToken);
    }

    /// <summary>
    /// Adı yazılan karşı tarafı bulur, yoksa kurar ve <b>kaydetmeden</b> döner.
    /// </summary>
    /// <remarks>
    /// Kaydetmeyi çağıran yazma işlemi üstlenir; böylece yeni karşı taraf ile
    /// onu isteyen sözleşme aynı SaveChanges sınırında yazılır. Ayrı kaydetmek,
    /// sözleşme doğrulamada düştüğünde ortada sahipsiz bir karşı taraf
    /// bırakırdı.
    ///
    /// Pasif bir karşı taraf da bulunur ve olduğu gibi döner: yeni iş yapmayı
    /// engellemek karşı tarafın değil, kaydın kuralıdır ve orada uygulanır.
    /// </remarks>
    public async Task<Counterparty> FindOrCreateByNameAsync(
        Guid userId,
        string name,
        CancellationToken cancellationToken)
    {
        var normalized = name?.Trim() ?? string.Empty;
        var existing = await FindByNameAsync(userId, normalized, cancellationToken);
        if (existing is not null)
        {
            return existing;
        }

        // Ad boşsa ya da sınırı aşıyorsa burada patlar; doğrulama tek yerde,
        // Counterparty'nin kendisinde durur.
        var created = new Counterparty(Guid.NewGuid(), userId, normalized);
        await dbContext.Counterparties.AddAsync(created, cancellationToken);
        return created;
    }

    public async Task<IReadOnlyDictionary<Guid, string>> ListNamesAsync(
        Guid userId,
        IReadOnlyCollection<Guid> counterpartyIds,
        CancellationToken cancellationToken)
    {
        if (counterpartyIds.Count == 0)
        {
            return new Dictionary<Guid, string>();
        }

        return await dbContext.Counterparties
            .AsNoTracking()
            .Where(counterparty => counterparty.UserId == userId &&
                                   counterpartyIds.Contains(counterparty.Id))
            .ToDictionaryAsync(
                counterparty => counterparty.Id,
                counterparty => counterparty.Name,
                cancellationToken);
    }

    /// <remarks>
    /// Karşılaştırma adın anahtarıyla yapılır (<see cref="Counterparty.NameKeyOf"/>);
    /// teklik indeksi de aynı kolonu okur. Anahtar uygulamada hesaplandığı
    /// için sonuç veritabanı sağlayıcısına göre değişmez.
    /// </remarks>
    private async Task<Counterparty?> FindByNameAsync(
        Guid userId,
        string normalizedName,
        CancellationToken cancellationToken)
    {
        var key = Counterparty.NameKeyOf(normalizedName);
        return key.Length == 0
            ? null
            : await dbContext.Counterparties.SingleOrDefaultAsync(
                counterparty => counterparty.UserId == userId && counterparty.NameKey == key,
                cancellationToken);
    }

    public async Task<Counterparty?> FindOwnedByNameAsync(
        Guid userId,
        string name,
        CancellationToken cancellationToken)
    {
        // Belgeden okunan ad için: hoşgörülü eşleştirme bellekte yapılır
        // (`CounterpartyNameMatcher`). Kullanıcının kişi listesi küçüktür ve
        // yalnız ad ile kimlik okunur; sonuç bir öneridir, teklik kuralı
        // (`ExistsByNameAsync`) bu yolu kullanmaz.
        if (string.IsNullOrWhiteSpace(name))
        {
            return null;
        }

        // Pasif kişi önerilmez: kullanıcı onunla yeni iş yapmayı durdurmuş.
        var candidates = await dbContext.Counterparties.AsNoTracking()
            .Where(counterparty => counterparty.UserId == userId && counterparty.IsActive)
            .Select(counterparty => new { counterparty.Id, counterparty.Name })
            .ToArrayAsync(cancellationToken);
        var match = CounterpartyNameMatcher.FindBest(
            name, candidates.Select(candidate => (candidate.Id, candidate.Name)));
        return match is Guid id
            ? await dbContext.Counterparties.SingleOrDefaultAsync(
                counterparty => counterparty.Id == id && counterparty.UserId == userId,
                cancellationToken)
            : null;
    }

    public async Task<bool> ExistsByNameAsync(
        Guid userId,
        string normalizedName,
        Guid? exceptCounterpartyId,
        CancellationToken cancellationToken)
    {
        var existing = await FindByNameAsync(
            userId, normalizedName?.Trim() ?? string.Empty, cancellationToken);
        return existing is not null && existing.Id != exceptCounterpartyId;
    }

    public async Task AddAsync(Counterparty counterparty, CancellationToken cancellationToken)
    {
        await dbContext.Counterparties.AddAsync(counterparty, cancellationToken);
        await dbContext.SaveChangesAsync(cancellationToken);
    }

    public async Task UpdateOwnedAsync(
        Counterparty counterparty,
        Guid userId,
        CancellationToken cancellationToken)
    {
        if (counterparty.UserId != userId)
        {
            throw new InvalidOperationException("Owned counterparty was not found.");
        }

        await dbContext.SaveChangesAsync(cancellationToken);
    }

    /// <remarks>
    /// Hareket araması sözleşmeleri de kapsıyor: taksitli bir borcu olan karşı
    /// tarafın silinmesi, sözleşmeyi adsız bırakırdı.
    /// </remarks>
    public async Task<bool> DeleteIfWithoutHistoryAsync(
        Guid counterpartyId,
        Guid userId,
        CancellationToken cancellationToken)
    {
        var hasHistory =
            await dbContext.CounterpartyCharges.AnyAsync(
                charge => charge.UserId == userId && charge.CounterpartyId == counterpartyId,
                cancellationToken) ||
            await dbContext.CounterpartyPayments.AnyAsync(
                payment => payment.UserId == userId && payment.CounterpartyId == counterpartyId,
                cancellationToken) ||
            await dbContext.CounterpartyLoans.AnyAsync(
                loan => loan.UserId == userId && loan.CounterpartyId == counterpartyId,
                cancellationToken) ||
            await dbContext.CounterpartyWriteOffs.AnyAsync(
                writeOff => writeOff.UserId == userId && writeOff.CounterpartyId == counterpartyId,
                cancellationToken) ||
            await dbContext.DebtAgreements.AnyAsync(
                debt => debt.UserId == userId && debt.CounterpartyId == counterpartyId,
                cancellationToken) ||
            await dbContext.Obligations.AnyAsync(
                obligation => obligation.UserId == userId &&
                              obligation.CounterpartyId == counterpartyId,
                cancellationToken);

        if (hasHistory)
        {
            return false;
        }

        var counterparty = await dbContext.Counterparties.SingleOrDefaultAsync(
            item => item.Id == counterpartyId && item.UserId == userId,
            cancellationToken);
        if (counterparty is null)
        {
            return false;
        }

        dbContext.Counterparties.Remove(counterparty);
        await dbContext.SaveChangesAsync(cancellationToken);
        return true;
    }

    public async Task<bool> AddChargeAsync(
        CounterpartyCharge charge,
        CancellationToken cancellationToken,
        CounterpartyPayment? paidNow = null)
    {
        await dbContext.CounterpartyCharges.AddAsync(charge, cancellationToken);
        if (paidNow is not null)
        {
            await dbContext.CounterpartyPayments.AddAsync(paidNow, cancellationToken);
        }

        try
        {
            await dbContext.SaveChangesAsync(cancellationToken);
            return true;
        }
        catch (DbUpdateException exception) when (
            exception.InnerException is SqlException { Number: 2601 or 2627 })
        {
            // Aynı istek kimliğiyle ikinci yazma: var olan kayıt döner.
            dbContext.ChangeTracker.Clear();
            return false;
        }
    }

    public async Task<bool> AddPaymentAsync(
        CounterpartyPayment payment,
        PosSettlement? cardSettlement,
        CancellationToken cancellationToken,
        IReadOnlyCollection<CounterpartyCharge>? discountedCharges = null)
    {
        if (cardSettlement is not null)
        {
            await dbContext.PosSettlements.AddAsync(cardSettlement, cancellationToken);
        }

        // "Kalanı indirim say": alımların yeni indirimleri ödemeyle aynı yazmada.
        foreach (var charge in discountedCharges ?? [])
        {
            foreach (var discount in charge.Discounts)
            {
                if (dbContext.Entry(discount).State == EntityState.Detached)
                {
                    dbContext.CounterpartyChargeDiscounts.Add(discount);
                }
            }
        }

        await dbContext.CounterpartyPayments.AddAsync(payment, cancellationToken);
        try
        {
            await dbContext.SaveChangesAsync(cancellationToken);
            return true;
        }
        catch (DbUpdateException exception) when (
            exception.InnerException is SqlException { Number: 2601 or 2627 })
        {
            // Aynı istek kimliği aynı tahsilat kimliğini üretir; eşzamanlı
            // ikinci istek birincil anahtara çarpar ve ilkinin sonucunu okur.
            // POS kaydı da aynı SaveChanges'teydi; o da yazılmadı.
            dbContext.ChangeTracker.Clear();
            return false;
        }
    }

    public Task<PosSettlement?> FindCardSettlementAsync(
        Guid settlementId,
        Guid userId,
        CancellationToken cancellationToken) =>
        dbContext.PosSettlements.SingleOrDefaultAsync(
            settlement => settlement.Id == settlementId && settlement.UserId == userId,
            cancellationToken);

    public Task<CounterpartyCharge?> FindOwnedChargeAsync(
        Guid chargeId,
        Guid userId,
        CancellationToken cancellationToken)
    {
        return dbContext.CounterpartyCharges
            .Include(charge => charge.Discounts)
            .SingleOrDefaultAsync(
                charge => charge.Id == chargeId && charge.UserId == userId,
                cancellationToken);
    }

    public async Task<IReadOnlyList<CounterpartyOpenItem>> ListItemsNewestFirstAsync(
        Guid counterpartyId,
        Guid userId,
        DebtDirection direction,
        CancellationToken cancellationToken)
    {
        // Gecikme okumasıyla aynı sıra (gün, giriş anı); tek UNION ALL sorgusu.
        var rows = await dbContext.CounterpartyCharges.AsNoTracking()
            .Where(charge => charge.UserId == userId &&
                             charge.CounterpartyId == counterpartyId &&
                             charge.Direction == direction &&
                             !charge.IsCancelled)
            .Select(charge => new
            {
                charge.Id,
                IsCharge = true,
                Date = charge.ChargeDate,
                EntryAt = EF.Property<DateTimeOffset?>(charge, EntryTimestamp.PropertyName),
                Amount = charge.Amount.Amount -
                    (dbContext.CounterpartyChargeDiscounts
                        .Where(discount => discount.UserId == userId &&
                                           discount.ChargeId == charge.Id &&
                                           !discount.IsCancelled)
                        .Sum(discount => (decimal?)discount.Amount) ?? 0m)
            })
            .Concat(dbContext.CounterpartyLoans.AsNoTracking()
                .Where(loan => loan.UserId == userId &&
                               loan.CounterpartyId == counterpartyId &&
                               loan.Direction == direction &&
                               !loan.IsCancelled)
                .Select(loan => new
                {
                    loan.Id,
                    IsCharge = false,
                    Date = loan.LoanDate,
                    EntryAt = EF.Property<DateTimeOffset?>(loan, EntryTimestamp.PropertyName),
                    Amount = loan.Amount.Amount
                }))
            .ToArrayAsync(cancellationToken);

        // Giriş anı bilinmeyen eski kayıt günün en eskisidir (gecikmeyle aynı).
        return [.. rows
            .OrderByDescending(row => row.Date)
            .ThenByDescending(row => row.EntryAt ?? DateTimeOffset.MinValue)
            .ThenByDescending(row => row.Id)
            .Select(row => new CounterpartyOpenItem(row.Id, row.IsCharge, row.Date, row.Amount))];
    }

    public async Task<IReadOnlyList<CounterpartyRunningBalance>> ListRunningBalancesAsync(
        Guid counterpartyId,
        Guid userId,
        CancellationToken cancellationToken)
    {
        var person = await dbContext.Counterparties.AsNoTracking()
            .Where(row => row.UserId == userId && row.Id == counterpartyId)
            .Select(row => new { row.OpeningReceivable, row.OpeningPayable })
            .SingleOrDefaultAsync(cancellationToken);
        if (person is null)
        {
            return [];
        }

        // Tutar kişinin size borcu yönünden işaretli: alacağı artıran artı.
        var rows = await dbContext.CounterpartyCharges.AsNoTracking()
            .Where(row => row.UserId == userId && row.CounterpartyId == counterpartyId && !row.IsCancelled)
            .Select(row => new
            {
                row.Id,
                Date = row.ChargeDate,
                EntryAt = EF.Property<DateTimeOffset?>(row, EntryTimestamp.PropertyName),
                Delta = (row.Direction == DebtDirection.Receivable ? 1m : -1m) *
                    (row.Amount.Amount -
                     (dbContext.CounterpartyChargeDiscounts
                         .Where(discount => discount.UserId == userId &&
                                            discount.ChargeId == row.Id &&
                                            !discount.IsCancelled)
                         .Sum(discount => (decimal?)discount.Amount) ?? 0m))
            })
            .Concat(dbContext.CounterpartyPayments.AsNoTracking()
                .Where(row => row.UserId == userId && row.CounterpartyId == counterpartyId && !row.IsCancelled)
                .Select(row => new
                {
                    row.Id,
                    Date = row.PaymentDate,
                    EntryAt = EF.Property<DateTimeOffset?>(row, EntryTimestamp.PropertyName),
                    Delta = (row.Direction == DebtDirection.Receivable ? -1m : 1m) * row.Amount.Amount
                }))
            .Concat(dbContext.CounterpartyLoans.AsNoTracking()
                .Where(row => row.UserId == userId && row.CounterpartyId == counterpartyId && !row.IsCancelled)
                .Select(row => new
                {
                    row.Id,
                    Date = row.LoanDate,
                    EntryAt = EF.Property<DateTimeOffset?>(row, EntryTimestamp.PropertyName),
                    Delta = (row.Direction == DebtDirection.Receivable ? 1m : -1m) * row.Amount.Amount
                }))
            .Concat(dbContext.CounterpartyWriteOffs.AsNoTracking()
                .Where(row => row.UserId == userId && row.CounterpartyId == counterpartyId && !row.IsCancelled)
                .Select(row => new
                {
                    row.Id,
                    Date = row.WriteOffDate,
                    EntryAt = EF.Property<DateTimeOffset?>(row, EntryTimestamp.PropertyName),
                    Delta = (row.Direction == DebtDirection.Receivable ? -1m : 1m) * row.Amount.Amount
                }))
            .Concat(dbContext.Debts.AsNoTracking()
                .Where(row => row.UserId == userId && row.CounterpartyId == counterpartyId && !row.IsCancelled)
                .Select(row => new
                {
                    row.Id,
                    Date = row.StartDate,
                    EntryAt = EF.Property<DateTimeOffset?>(row, EntryTimestamp.PropertyName),
                    Delta = (row.Direction == DebtDirection.Receivable ? 1m : -1m) * row.TotalRepayment.Amount
                }))
            .Concat(dbContext.DebtPayments.AsNoTracking()
                .Where(payment => payment.UserId == userId && !payment.IsCancelled)
                .Join(
                    dbContext.Debts.AsNoTracking().Where(debt =>
                        debt.UserId == userId && debt.CounterpartyId == counterpartyId && !debt.IsCancelled),
                    payment => payment.DebtId,
                    debt => debt.Id,
                    (payment, debt) => new
                    {
                        payment.Id,
                        Date = payment.PaymentDate,
                        EntryAt = (DateTimeOffset?)payment.PaidAtUtc,
                        Delta = (debt.Direction == DebtDirection.Receivable ? -1m : 1m) * payment.Amount.Amount
                    }))
            .ToArrayAsync(cancellationToken);

        var balance = person.OpeningReceivable - person.OpeningPayable;
        var result = new List<CounterpartyRunningBalance>(rows.Length);
        foreach (var row in rows
                     .OrderBy(row => row.Date)
                     .ThenBy(row => row.EntryAt ?? DateTimeOffset.MinValue)
                     .ThenBy(row => row.Id))
        {
            balance += row.Delta;
            result.Add(new CounterpartyRunningBalance(row.Id, balance));
        }

        return result;
    }

    public async Task<IReadOnlyList<CounterpartyOpenLine>> ListOpenLinesAsync(
        Guid counterpartyId,
        Guid userId,
        DateOnly asOfDate,
        CancellationToken cancellationToken)
    {
        var row = await ProjectBalances(userId, asOfDate)
            .SingleOrDefaultAsync(candidate => candidate.Id == counterpartyId, cancellationToken);
        if (row is null)
        {
            return [];
        }

        var payments = new Dictionary<(Guid, DebtDirection), decimal>
        {
            [(row.Id, DebtDirection.Receivable)] = row.ReceivablePayments,
            [(row.Id, DebtDirection.Payable)] = row.PayablePayments
        };
        var openings = new Dictionary<(Guid, DebtDirection), decimal>
        {
            [(row.Id, DebtDirection.Receivable)] = row.OpeningReceivable,
            [(row.Id, DebtDirection.Payable)] = row.OpeningPayable
        };
        var items = new List<CounterpartyOpenLine>();
        await CounterpartyAging.ComputeAsync(
            dbContext, userId, [row.Id], payments, openings, asOfDate, cancellationToken, items);
        return items;
    }

    public async Task<IReadOnlyDictionary<Guid, IReadOnlySet<TransactionScope>>> ListRecordScopesAsync(
        Guid userId,
        CancellationToken cancellationToken)
    {
        var rows = await dbContext.CounterpartyCharges.AsNoTracking()
            .Where(charge => charge.UserId == userId && !charge.IsCancelled)
            .Select(charge => new { charge.CounterpartyId, charge.Scope })
            .Concat(dbContext.CounterpartyWriteOffs.AsNoTracking()
                .Where(writeOff => writeOff.UserId == userId && !writeOff.IsCancelled)
                .Select(writeOff => new { writeOff.CounterpartyId, writeOff.Scope }))
            .Distinct()
            .ToArrayAsync(cancellationToken);
        return rows
            .GroupBy(row => row.CounterpartyId)
            .ToDictionary(
                group => group.Key,
                group => (IReadOnlySet<TransactionScope>)group.Select(row => row.Scope).ToHashSet());
    }

    public async Task<IReadOnlyList<CounterpartyCharge>> FindOwnedChargesAsync(
        IReadOnlyCollection<Guid> chargeIds,
        Guid userId,
        CancellationToken cancellationToken) =>
        await dbContext.CounterpartyCharges
            .Include(charge => charge.Discounts)
            .Where(charge => charge.UserId == userId && chargeIds.Contains(charge.Id))
            .ToArrayAsync(cancellationToken);

    public async Task<IReadOnlyList<CounterpartyCharge>> FindChargesDiscountedByPaymentAsync(
        Guid paymentId,
        Guid userId,
        CancellationToken cancellationToken) =>
        await dbContext.CounterpartyCharges
            .Include(charge => charge.Discounts)
            .Where(charge => charge.UserId == userId &&
                             dbContext.CounterpartyChargeDiscounts.Any(
                                 discount => discount.UserId == userId &&
                                             discount.ChargeId == charge.Id &&
                                             discount.PaymentId == paymentId))
            .ToArrayAsync(cancellationToken);

    public async Task<IReadOnlyList<CounterpartyPayment>> FindPaidWithChargeAsync(
        Guid chargeId,
        Guid userId,
        CancellationToken cancellationToken) =>
        await dbContext.CounterpartyPayments
            .Where(payment => payment.UserId == userId &&
                              payment.PaidWithChargeId == chargeId &&
                              !payment.IsCancelled)
            .ToArrayAsync(cancellationToken);

    public Task<CounterpartyPayment?> FindOwnedPaymentAsync(
        Guid paymentId,
        Guid userId,
        CancellationToken cancellationToken)
    {
        return dbContext.CounterpartyPayments.SingleOrDefaultAsync(
            payment => payment.Id == paymentId && payment.UserId == userId,
            cancellationToken);
    }

    public Task SaveChargeAsync(CounterpartyCharge charge, CancellationToken cancellationToken)
    {
        // Kimliği uygulamada üretilen yeni indirim, gezintiden bulunduğunda
        // değiştirilmiş sanılabilir; eklendiği açıkça söylenir.
        foreach (var discount in charge.Discounts)
        {
            if (dbContext.Entry(discount).State == EntityState.Detached)
            {
                dbContext.CounterpartyChargeDiscounts.Add(discount);
            }
        }

        return dbContext.SaveChangesAsync(cancellationToken);
    }

    public async Task<bool> TrySavePaymentAsync(
        CounterpartyPayment payment,
        CancellationToken cancellationToken)
    {
        try
        {
            await dbContext.SaveChangesAsync(cancellationToken);
            return true;
        }
        catch (DbUpdateConcurrencyException)
        {
            // Kartla tahsilin POS kaydı bu sırada bir yatışa bağlandı; kaybeden
            // yazma hiçbir şey değiştirmez.
            dbContext.ChangeTracker.Clear();
            return false;
        }
    }

    /// <summary>
    /// Bakiye = borçlandırmalar − tahsilatlar, iki yön ayrı ayrı.
    /// </summary>
    /// <remarks>
    /// Cari bakiye <b>yalnız cari hareketlerden</b> oluşur. Kişiye bağlı
    /// yükümlülük (ödenmemiş fatura, tek seferlik alacak) o kişinin bilgisidir
    /// ve kendi kapanışıyla kapanır; bakiyeye girseydi aynı borç hem cari
    /// ödemeyle hem yükümlülüğün kapanışıyla iki kez ödenebilirdi. Açık
    /// yükümlülüklerin toplamı ayrı iki alanda, bilgi olarak döner.
    ///
    /// Toplamlar karşı tarafın satırının içinde, ilişkili alt sorgular olarak
    /// duruyor: karşı taraf sayısı ne olursa olsun veritabanına <b>tek</b>
    /// ifade gider. Kişi başına ayrı bir toplam sorgusu, elli kayıtlık bir
    /// listede yüz sorgu demek olurdu.
    ///
    /// İptal edilmiş hareket hiç sayılmaz; silme yerine iptal kuralının
    /// buradaki karşılığı bu filtredir.
    ///
    /// Ödemeler tek bir borçlandırmaya bağlanmadığı için gecikme dağıtımında
    /// önce vadesi geçmiş hareketleri kapatır. Bu nedenle gecikmiş tutar,
    /// gecikmiş borçlandırmaların toplamından o yöndeki bütün ödemelerin
    /// düşülmesiyle ve sıfırın altına kırpılarak hesaplanır.
    /// </remarks>
    private IQueryable<BalanceRow> ProjectBalances(Guid userId, DateOnly asOfDate)
    {
        return dbContext.Counterparties
            .AsNoTracking()
            .Where(counterparty => counterparty.UserId == userId)
            .Select(counterparty => new BalanceRow
            {
                Id = counterparty.Id,
                Name = counterparty.Name,
                IsActive = counterparty.IsActive,
                // Devreden bakiye ve alımlar, indirimler düşülmüş (ADR 0021 T3, T5).
                Scope = counterparty.Scope,
                Receivable =
                    counterparty.OpeningReceivable +
                    (dbContext.CounterpartyLoans
                        .Where(loan => loan.UserId == userId &&
                                          loan.CounterpartyId == counterparty.Id &&
                                          !loan.IsCancelled &&
                                          loan.Direction == DebtDirection.Receivable)
                        .Sum(loan => (decimal?)loan.Amount.Amount) ?? 0m) +
                    (dbContext.CounterpartyCharges
                        .Where(charge => charge.UserId == userId &&
                                         charge.CounterpartyId == counterparty.Id &&
                                         !charge.IsCancelled &&
                                         charge.Direction == DebtDirection.Receivable)
                        .Sum(charge => (decimal?)charge.Amount.Amount) ?? 0m) -
                    (dbContext.CounterpartyChargeDiscounts
                        .Where(discount => discount.UserId == userId &&
                                           discount.CounterpartyId == counterparty.Id &&
                                           !discount.IsCancelled &&
                                           discount.Direction == DebtDirection.Receivable)
                        .Sum(discount => (decimal?)discount.Amount) ?? 0m) -
                    (dbContext.CounterpartyPayments
                        .Where(payment => payment.UserId == userId &&
                                          payment.CounterpartyId == counterparty.Id &&
                                          !payment.IsCancelled &&
                                          payment.Direction == DebtDirection.Receivable)
                        .Sum(payment => (decimal?)payment.Amount.Amount) ?? 0m) -
                    // Vazgeçme kalanı ödeme gibi kapatır (ADR 0021 İ4).
                    (dbContext.CounterpartyWriteOffs
                        .Where(writeOff => writeOff.UserId == userId &&
                                           writeOff.CounterpartyId == counterparty.Id &&
                                           !writeOff.IsCancelled &&
                                           writeOff.Direction == DebtDirection.Receivable)
                        .Sum(writeOff => (decimal?)writeOff.Amount.Amount) ?? 0m),
                // Devreden bakiye ve alımlar, indirimler düşülmüş (ADR 0021 T3, T5).
                Payable =
                    counterparty.OpeningPayable +
                    (dbContext.CounterpartyLoans
                        .Where(loan => loan.UserId == userId &&
                                          loan.CounterpartyId == counterparty.Id &&
                                          !loan.IsCancelled &&
                                          loan.Direction == DebtDirection.Payable)
                        .Sum(loan => (decimal?)loan.Amount.Amount) ?? 0m) +
                    (dbContext.CounterpartyCharges
                        .Where(charge => charge.UserId == userId &&
                                         charge.CounterpartyId == counterparty.Id &&
                                         !charge.IsCancelled &&
                                         charge.Direction == DebtDirection.Payable)
                        .Sum(charge => (decimal?)charge.Amount.Amount) ?? 0m) -
                    (dbContext.CounterpartyChargeDiscounts
                        .Where(discount => discount.UserId == userId &&
                                           discount.CounterpartyId == counterparty.Id &&
                                           !discount.IsCancelled &&
                                           discount.Direction == DebtDirection.Payable)
                        .Sum(discount => (decimal?)discount.Amount) ?? 0m) -
                    (dbContext.CounterpartyPayments
                        .Where(payment => payment.UserId == userId &&
                                          payment.CounterpartyId == counterparty.Id &&
                                          !payment.IsCancelled &&
                                          payment.Direction == DebtDirection.Payable)
                        .Sum(payment => (decimal?)payment.Amount.Amount) ?? 0m) -
                    // Vazgeçme kalanı ödeme gibi kapatır (ADR 0021 İ4).
                    (dbContext.CounterpartyWriteOffs
                        .Where(writeOff => writeOff.UserId == userId &&
                                           writeOff.CounterpartyId == counterparty.Id &&
                                           !writeOff.IsCancelled &&
                                           writeOff.Direction == DebtDirection.Payable)
                        .Sum(writeOff => (decimal?)writeOff.Amount.Amount) ?? 0m),
                // Gecikme okuması vazgeçmeyi de en eski kalemden düşer.
                ReceivablePayments =
                    (dbContext.CounterpartyPayments
                        .Where(payment => payment.UserId == userId &&
                                          payment.CounterpartyId == counterparty.Id &&
                                          !payment.IsCancelled &&
                                          payment.Direction == DebtDirection.Receivable)
                        .Sum(payment => (decimal?)payment.Amount.Amount) ?? 0m) +
                    (dbContext.CounterpartyWriteOffs
                        .Where(writeOff => writeOff.UserId == userId &&
                                           writeOff.CounterpartyId == counterparty.Id &&
                                           !writeOff.IsCancelled &&
                                           writeOff.Direction == DebtDirection.Receivable)
                        .Sum(writeOff => (decimal?)writeOff.Amount.Amount) ?? 0m),
                OpeningReceivable = counterparty.OpeningReceivable,
                OpeningPayable = counterparty.OpeningPayable,
                // Gecikme okuması vazgeçmeyi de en eski kalemden düşer.
                PayablePayments =
                    (dbContext.CounterpartyPayments
                        .Where(payment => payment.UserId == userId &&
                                          payment.CounterpartyId == counterparty.Id &&
                                          !payment.IsCancelled &&
                                          payment.Direction == DebtDirection.Payable)
                        .Sum(payment => (decimal?)payment.Amount.Amount) ?? 0m) +
                    (dbContext.CounterpartyWriteOffs
                        .Where(writeOff => writeOff.UserId == userId &&
                                           writeOff.CounterpartyId == counterparty.Id &&
                                           !writeOff.IsCancelled &&
                                           writeOff.Direction == DebtDirection.Payable)
                        .Sum(writeOff => (decimal?)writeOff.Amount.Amount) ?? 0m)
            });
    }

    private sealed class BalanceRow
    {
        public Guid Id { get; init; }
        public string Name { get; init; } = string.Empty;
        public bool IsActive { get; init; }
        public TransactionScope? Scope { get; init; }
        public decimal Receivable { get; init; }
        public decimal OpeningReceivable { get; init; }
        public decimal OpeningPayable { get; init; }
        public decimal Payable { get; init; }
        public decimal ReceivablePayments { get; init; }
        public decimal PayablePayments { get; init; }
    }
}
