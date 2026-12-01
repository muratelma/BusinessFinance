import '../../../core/models/transaction_scope.dart';
import '../../../core/network/api_client.dart';
import 'activity_models.dart';
import 'planned_activity_models.dart';

abstract interface class ActivityRepositoryContract {
  /// [scope] boşsa filtre gönderilmez. Doluyken feed **kapsamsız satırları da
  /// eler**: transfer, kart ödemesi ve kart ekstresi kapsam taşımaz ve ikisini
  /// birden iki tarafta göstermek aynı para hareketini iki kez saydırırdı.
  Future<ActivityPage> list({
    int pageNumber,
    int pageSize,
    ActivityFilter filter,
    DateTime? today,
    TransactionScope? scope,
  });

  /// Cancels the movement through the endpoint that owns its write model.
  Future<void> cancel(FinancialActivity activity, {bool withPaidNow = false});

  /// Hareketin dokunduğu hesabın bakiyesi ya da kartın borcu, o hareketten
  /// hemen sonra. Hareket para taşımıyorsa, iptal edilmişse ya da ne zaman
  /// girildiği bilinmiyorsa boş liste.
  Future<List<ActivityBalance>> balancesAfter(FinancialActivity activity);

  /// Reads what has not happened yet, within one of the offered horizons.
  Future<PlannedActivityPage> listPlanned({
    required PlannedHorizon horizon,
    DateTime? today,
    TransactionScope? scope,
    bool includeTrialEnds = false,
  });

  /// Planlananlar ekranının okuması: [from]–[to] (iki gün dahil) içindeki açık
  /// kayıtlar, seçimden önce gecikenler ve dönem özeti. Tür seçimi sunucuda
  /// uygulanır ki liste ile özet aynı seçimden kurulsun.
  Future<PlannedActivityPage> listPlannedRange({
    required DateTime from,
    required DateTime to,
    DateTime? today,
    TransactionScope? scope,
    PlannedTypeFilter type = PlannedTypeFilter.all,

    /// Ödeme kaynağı (hesap ya da kart); kaynağı olmayan satırlar düşer.
    String? sourceId,
  });

  /// Planlanan bir satırı gerçek harekete çevirir.
  ///
  /// [cancel]'ın kardeşi: planlanan görünüm de bir okuma modeli, o yüzden
  /// eylem satırı üreten yazma modeline geri gider. Yönlendirme burada, veri
  /// katmanında; ekran hangi uç noktanın çağrılacağını bilmez.

  /// [paidOn] tekrarlayan kalemin yazılacağı gündür; kart taksidi kendi
  /// gününe yazılır ve onu almaz. [allowEarlierPending] sıra atlamanın açık
  /// onayıdır (`recurring.earlier_item_pending`).
  Future<void> realizePlanned(
    PlannedActivity activity, {
    String? paidOn,
    String? amount,
    String? accountId,
    String? creditCardId,
    bool allowEarlierPending = false,
  });
}

class ActivityRepository implements ActivityRepositoryContract {
  const ActivityRepository(this._apiClient);
  final ApiClient _apiClient;

  @override
  Future<ActivityPage> list({
    int pageNumber = 1,
    int pageSize = 20,
    ActivityFilter filter = const ActivityFilter(),
    DateTime? today,
    TransactionScope? scope,
  }) async {
    final dateFrom = filter.dateRange.dateFrom(today ?? DateTime.now());
    final dateTo = filter.dateRange.dateTo(today ?? DateTime.now());
    final query = <String, String>{
      'pageNumber': '$pageNumber',
      'pageSize': '$pageSize',
      // Absent means no filter. The default range sends nothing, so the feed
      // reaches back through the whole history instead of stopping at a window
      // the user never chose.
      'dateFrom': ?dateFrom,
      'dateTo': ?dateTo,
      if (filter.quickFilter.sourceGroup != null)
        'sourceGroup': filter.quickFilter.sourceGroup!.apiValue,
      if (filter.quickFilter.origin != null)
        'origin': filter.quickFilter.origin!.apiValue,
      if (filter.effect != null) 'effect': filter.effect!.apiValue,
      if (filter.accountId != null) 'accountId': filter.accountId!,
      if (filter.creditCardId != null) 'creditCardId': filter.creditCardId!,
      if (filter.categoryId != null) 'categoryId': filter.categoryId!,
      if (!filter.includeCancelled) 'includeCancelled': 'false',
      'scope': ?scope?.apiValue,
      'search': ?filter.search,
    };
    final response = await _apiClient.get(
      Uri(
        path: '/api/v1/financial-activities',
        queryParameters: query,
      ).toString(),
    );
    return ActivityPage.fromJson(response.requireObject());
  }

  @override
  Future<List<ActivityBalance>> balancesAfter(
    FinancialActivity activity,
  ) async {
    final response = await _apiClient.get(
      '/api/v1/financial-activities/${activity.kind.apiValue}'
      '/${activity.activityId}/balances',
    );
    final items = response.requireObject()['items'];
    if (items is! List) {
      throw const FormatException('Bakiye listesi beklenen biçimde değil.');
    }
    return [
      for (final item in items)
        ActivityBalance.fromJson(item as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> cancel(
    FinancialActivity activity, {
    bool withPaidNow = false,
  }) async {
    // The feed is a read model, so cancelling goes back to the write model that
    // produced the row. Debt movements have no reversal at all, which is why the
    // server reports canCancel false for them and there is no path here.
    final path = switch (activity.kind) {
      ActivityKind.accountTransaction =>
        '/api/v1/transactions/${activity.activityId}',
      ActivityKind.transfer => '/api/v1/transfers/${activity.activityId}',
      ActivityKind.cardCharge =>
        '/api/v1/credit-card-charges/${activity.activityId}',
      ActivityKind.cardPayment =>
        '/api/v1/credit-card-payments/${activity.activityId}',
      // Açılış satırı sözleşmenin kendisidir; iptali borcu silmek olurdu ve
      // ödenmiş taksitler sahipsiz kalırdı.
      ActivityKind.debtPayment ||
      ActivityKind.debtCollection ||
      ActivityKind.debtOpening => throw StateError(
        'Borç hareketi iptal edilemez: ${activity.activityId}',
      ),
      // Tek ödemeli kayıt bir borçtur ve bir bütün olarak iptal edilir:
      // kapanmışsa kapanışı da onunla birlikte iptal olur. Kapanış satırı tek
      // başına geri alınmaz; sunucu onun için canCancel:false döndürür.
      ActivityKind.obligation =>
        '/api/v1/debts/${activity.activityId}?asOfDate=${_today()}',
      ActivityKind.obligationSettlement => throw StateError(
        'Kapanış tek başına iptal edilemez: ${activity.activityId}',
      ),
      // POS tahsilatı kendi ekranından iptal edilir: iptal satışı, komisyonu
      // ve yoldaki tutarı birlikte kaldırır. Yatış da kendi panelinden geri
      // alınır: geri alma kapattığı tahsilatları yola döndürür. Sunucu bu
      // ikisi için canCancel:false döndürüyor, yani bu dal normalde hiç
      // çalışmaz.
      ActivityKind.posSale || ActivityKind.posDeposit => throw StateError(
        'POS tahsilatı feed üzerinden iptal edilemez: ${activity.activityId}',
      ),
      // Cari hareketin ikisi de iptal edilebilir: tek başına duran kayıtlar,
      // geri dönüşü olmayan bir planın sonucu değiller.
      // Satışla alınan peşin tutar varsayılan olarak kalır; kullanıcı
      // isterse birlikte iptal edilir (`?withPaidNow=true`).
      ActivityKind.counterpartyCharge =>
        '/api/v1/counterparty-charges/${activity.activityId}'
            '${withPaidNow ? '?withPaidNow=true' : ''}',
      ActivityKind.counterpartySettlement =>
        '/api/v1/counterparty-payments/${activity.activityId}',
      ActivityKind.counterpartyLoan =>
        '/api/v1/counterparty-loans/${activity.activityId}',
      ActivityKind.counterpartyWriteOff =>
        '/api/v1/counterparty-write-offs/${activity.activityId}',
    };
    await _apiClient.delete(path);
  }

  @override
  Future<void> realizePlanned(
    PlannedActivity activity, {
    String? paidOn,
    String? amount,
    String? accountId,
    String? creditCardId,
    bool allowEarlierPending = false,
  }) async {
    final target = activity.actionTargetId;
    if (!activity.isDirectlyRealizable || target == null) {
      throw StateError(
        'Bu satır tek dokunuşla gerçekleştirilemez: ${activity.listKey}',
      );
    }
    // Henüz occurrence üretilmemiş tekrarlanan satır planı ve tarihi adresler;
    // sunucu eksik kaydı kendi üretip gerçekleştirir. Üretmek bir kullanıcı
    // kararı değil, sistemin idempotentlik için tuttuğu defter işi.
    if (activity.plannedKind == PlannedKind.recurringOccurrence &&
        activity.isProjected) {
      await _apiClient.post(
        '/api/v1/recurring-transactions/$target/occurrences/realize',
        body: {
          'scheduledDate': activity.dueDate,
          'paidOn': ?paidOn,
          'amount': ?amount,
          'accountId': ?accountId,
          'creditCardId': ?creditCardId,
          if (allowEarlierPending) 'allowEarlierPending': true,
        },
      );
      return;
    }

    final path = switch (activity.plannedKind) {
      PlannedKind.recurringOccurrence =>
        '/api/v1/recurring-transactions/occurrences/$target/realize',
      PlannedKind.cardInstallment =>
        '/api/v1/installment-plans/$target/items/${activity.actionSequence}/realize',
      // Bunlar `realize` değil ödeme/tahsilat; buraya hiç gelmemeleri gerekir.
      PlannedKind.cardStatement ||
      PlannedKind.debtInstallment ||
      PlannedKind.receivableInstallment ||
      PlannedKind.payableObligation ||
      PlannedKind.counterpartyPayable ||
      PlannedKind.counterpartyReceivable ||
      PlannedKind.trialEnd ||
      PlannedKind.receivableObligation => throw StateError(
        'Bu tür ödeme ekranından yürütülür: ${activity.plannedKind.apiValue}',
      ),
    };
    await _apiClient.post(
      path,
      body:
          activity.plannedKind == PlannedKind.recurringOccurrence &&
              (paidOn != null ||
                  amount != null ||
                  accountId != null ||
                  creditCardId != null)
          ? {
              'paidOn': ?paidOn,
              'amount': ?amount,
              'accountId': ?accountId,
              'creditCardId': ?creditCardId,
              if (allowEarlierPending) 'allowEarlierPending': true,
            }
          : null,
    );
  }

  @override
  Future<PlannedActivityPage> listPlanned({
    required PlannedHorizon horizon,
    DateTime? today,
    TransactionScope? scope,
    bool includeTrialEnds = false,
  }) async {
    final asOf = today ?? DateTime.now();
    final month = asOf.month.toString().padLeft(2, '0');
    final day = asOf.day.toString().padLeft(2, '0');
    final response = await _apiClient.get(
      Uri(
        path: '/api/v1/financial-activities/planned',
        queryParameters: {
          'asOfDate': '${asOf.year}-$month-$day',
          'daysAhead': '${horizon.days}',
          if (horizon == PlannedHorizon.week) 'countTodayInHorizon': 'true',
          // Kişinin hesabındaki vadeler her ufukta okunur: İşlemler'in özeti
          // ve hatırlatmalar da Özet ve Planlananlar'la aynı listeyi görür.
          'includeCounterpartyDues': 'true',
          if (horizon == PlannedHorizon.week) 'includeScopedStatements': 'true',
          // Deneme bitişi tutarsız bir tarihtir; yalnız hatırlatmalar ister.
          if (includeTrialEnds) 'includeTrialEnds': 'true',
          'scope': ?scope?.apiValue,
        },
      ).toString(),
    );
    return PlannedActivityPage.fromJson(response.requireObject());
  }

  @override
  Future<PlannedActivityPage> listPlannedRange({
    required DateTime from,
    required DateTime to,
    DateTime? today,
    TransactionScope? scope,
    PlannedTypeFilter type = PlannedTypeFilter.all,
    String? sourceId,
  }) async {
    String iso(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    final response = await _apiClient.get(
      Uri(
        path: '/api/v1/financial-activities/planned',
        queryParameters: {
          'asOfDate': iso(today ?? DateTime.now()),
          'from': iso(from),
          'to': iso(to),
          // Kesilmiş ekstre her kapsamda tam kalanıyla görünür (D5) ve
          // kişinin vadeleri listede yer alır; Özet'in okumasıyla aynı.
          'includeScopedStatements': 'true',
          'includeCounterpartyDues': 'true',
          // Abonelik denemesinin son günü kendi gününde, tutarsız satırdır.
          'includeTrialEnds': 'true',
          'scope': ?scope?.apiValue,
          'type': ?type.apiValue,
          'sourceId': ?sourceId,
        },
      ).toString(),
    );
    return PlannedActivityPage.fromJson(response.requireObject());
  }
}

/// Cihazın bugünü (`yyyy-MM-dd`); borç iptalinin cevabı o güne göre okunur.
String _today() {
  final day = DateTime.now();
  return '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}
