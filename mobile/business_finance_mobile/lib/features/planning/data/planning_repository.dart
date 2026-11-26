import '../../../core/models/json_readers.dart';
import '../../../core/network/api_client.dart';
import 'planning_models.dart';

abstract interface class PlanningRepositoryContract {
  Future<PlanningSnapshot> load({
    required int year,
    required int month,
    required String asOfDate,
    required int daysAhead,
  });
  Future<void> createRecurring(Map<String, Object?> input);

  /// Planı günceller; `effectiveFrom` verilirse daha önceki dönemler eski
  /// tutar ve kaynakla kalır (D1).
  Future<void> updateRecurring(String id, Map<String, Object?> input);

  /// Planı [lastDueDate] vadesinden sonra bitirir (D2).
  Future<void> endRecurring(String id, String lastDueDate);
  Future<void> setRecurringActive(String id, bool isActive);

  /// Planı bir özet şeridinde yıldızlar ya da yıldızını kaldırır; sınırdaysa
  /// sunucu `recurring.star_limit` döner.
  Future<void> setRecurringStar(String id, SummaryStrip strip, bool isStarred);

  /// Removes a plan that never produced a movement. The server refuses with
  /// 409 when it did, so history is never orphaned.
  Future<void> deleteRecurring(String id);

  /// "Aboneliği iptal ettim" / "Denemeyi iptal ettim": bugünden sonraki
  /// vadeler beklenmez, vadesi gelmiş bekleyen ödenebilir kalır.
  Future<void> endSubscription(String id);

  /// [paidOn] kaydın yazılacağı gündür; verilirse vadesi gelmemiş kalem de
  /// gerçekleşir. Verilmezse kayıt vade gününe yazılır. [allowEarlierPending]
  /// sıra atlamanın açık onayıdır; onaysız istek, önceki bir kalem bekliyorsa
  /// `recurring.earlier_item_pending` ile döner.
  Future<void> realizeOccurrence(
    String id, {
    String? paidOn,
    String? amount,
    String? accountId,
    String? creditCardId,
    bool allowEarlierPending = false,
  });

  /// Henüz occurrence üretilmemiş bir tekrarlayan kaydı planı ve tarihiyle
  /// gerçekleştirir; sunucu eksik kaydı kendi üretir.
  Future<void> realizeDue(
    String planId,
    String scheduledDate, {
    String? paidOn,
    String? amount,
    String? accountId,
    String? creditCardId,
    bool allowEarlierPending = false,
  });
}

class PlanningRepository implements PlanningRepositoryContract {
  const PlanningRepository(this._client);

  final ApiClient _client;

  @override
  Future<PlanningSnapshot> load({
    required int year,
    required int month,
    required String asOfDate,
    required int daysAhead,
  }) async {
    final upcomingQuery = Uri(
      queryParameters: {'asOfDate': asOfDate, 'daysAhead': '$daysAhead'},
    ).query;
    final reportQuery = Uri(
      queryParameters: {
        'year': '$year',
        'month': '$month',
        'asOfDate': asOfDate,
        'trendMonths': '6',
        'daysAhead': '$daysAhead',
      },
    ).query;
    // Özet ayrı okunur: okunamazsa ekran özetsiz çizilir, liste düşmez.
    final summary = _loadSummary(asOfDate);
    final responses = await Future.wait([
      _client.get('/api/v1/recurring-transactions'),
      _client.get('/api/v1/recurring-transactions/occurrences'),
      _client.get('/api/v1/upcoming-payments?$upcomingQuery'),
      _client.get('/api/v1/reports/advanced?$reportQuery'),
      _client.get('/api/v1/accounts?pageNumber=1&pageSize=100&isActive=true'),
      _client.get('/api/v1/categories?isActive=true'),
      _client.get('/api/v1/credit-cards'),
    ]);

    // Vergi planları Tekrarlayanlar'da görünmez; kendi ekranları var
    // (ADR 0018 T2). Tutarı boş olabilen vergi planı ve kalemi burada hiç
    // okunmaz. Yaklaşan ödemelerde kalırlar ama eylemleri Vergi takibi'ne
    // gider.
    final plans = _items(responses[0].requireObject());
    final taxPlanIds = {
      for (final plan in plans)
        if (plan['taxKind'] != null) JsonReaders.string(plan, 'id'),
    };
    final occurrences = _items(responses[1].requireObject());
    final taxSourceIds = {
      ...taxPlanIds,
      for (final occurrence in occurrences)
        if (taxPlanIds.contains(occurrence['recurringTransactionId']))
          JsonReaders.string(occurrence, 'id'),
    };
    return PlanningSnapshot(
      recurringTransactions: plans
          .where((plan) => plan['taxKind'] == null)
          .map(RecurringTransactionItem.fromJson)
          .toList(growable: false),
      occurrences: occurrences
          .where(
            (occurrence) =>
                !taxPlanIds.contains(occurrence['recurringTransactionId']),
          )
          .map(RecurringOccurrenceItem.fromJson)
          .toList(growable: false),
      upcomingPayments: _items(responses[2].requireObject())
          .map(
            (item) => UpcomingPaymentItem.fromJson(
              item,
              isTax:
                  item['sourceType'] == 'recurring-occurrence' &&
                  taxSourceIds.contains(item['sourceId']),
            ),
          )
          .toList(growable: false),
      report: AdvancedReport.fromJson(responses[3].requireObject()),
      accounts: _items(
        responses[4].requireObject(),
      ).map(PlanningChoice.fromJson).toList(growable: false),
      categories: _items(
        responses[5].requireObject(),
      ).map(PlanningChoice.categoryFromJson).toList(growable: false),
      creditCards: _items(responses[6].requireObject())
          .where((card) => card['isActive'] == true)
          .map(PlanningChoice.fromJson)
          .toList(growable: false),
      recurringSummary: await summary,
    );
  }

  /// Bu ayın tekrarlayan toplamları Planlananlar'ın dönem özetinden (aynı
  /// sorgu, tür `recurring`), abonelik toplamı kendi ucundan okunur.
  Future<RecurringSummary?> _loadSummary(String asOfDate) async {
    try {
      final today = DateTime.parse(asOfDate);
      String iso(DateTime d) =>
          '${d.year}-${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
      final from = DateTime(today.year, today.month);
      final to = DateTime(today.year, today.month + 1, 0);
      final responses = await Future.wait([
        _client.get(
          Uri(
            path: '/api/v1/financial-activities/planned',
            queryParameters: {
              'asOfDate': asOfDate,
              'from': iso(from),
              'to': iso(to),
              'type': 'recurring',
            },
          ).toString(),
        ),
        _client.get('/api/v1/recurring-transactions/subscription-summary'),
      ]);
      final planned = responses[0].requireObject();
      final period = planned['period'];
      if (period is! Map<String, dynamic>) return null;
      return RecurringSummary.fromJson(
        month: today.month,
        period: period,
        subscriptions: responses[1].requireObject(),
        items: planned['items'] as List<dynamic>? ?? const [],
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<void> endSubscription(String id) async =>
      _client.post('/api/v1/recurring-transactions/$id/end-subscription');

  @override
  Future<void> createRecurring(Map<String, Object?> input) async =>
      _client.post('/api/v1/recurring-transactions', body: input);

  @override
  Future<void> updateRecurring(String id, Map<String, Object?> input) async =>
      _client.put('/api/v1/recurring-transactions/$id', body: input);

  @override
  Future<void> endRecurring(String id, String lastDueDate) async =>
      _client.post(
        '/api/v1/recurring-transactions/$id/end',
        body: {'lastDueDate': lastDueDate},
      );

  @override
  Future<void> setRecurringActive(String id, bool isActive) async =>
      _client.patch(
        '/api/v1/recurring-transactions/$id/active',
        body: {'isActive': isActive},
      );

  @override
  Future<void> setRecurringStar(
    String id,
    SummaryStrip strip,
    bool isStarred,
  ) async => _client.patch(
    '/api/v1/recurring-transactions/$id/star',
    body: {'strip': strip.apiValue, 'isStarred': isStarred},
  );

  @override
  Future<void> deleteRecurring(String id) async =>
      _client.delete('/api/v1/recurring-transactions/$id');

  @override
  Future<void> realizeOccurrence(
    String id, {
    String? paidOn,
    String? amount,
    String? accountId,
    String? creditCardId,
    bool allowEarlierPending = false,
  }) async => _client.post(
    '/api/v1/recurring-transactions/occurrences/$id/realize',
    body:
        paidOn == null &&
            amount == null &&
            accountId == null &&
            creditCardId == null &&
            !allowEarlierPending
        ? null
        : {
            'paidOn': ?paidOn,
            'amount': ?amount,
            'accountId': ?accountId,
            'creditCardId': ?creditCardId,
            if (allowEarlierPending) 'allowEarlierPending': true,
          },
  );

  @override
  Future<void> realizeDue(
    String planId,
    String scheduledDate, {
    String? paidOn,
    String? amount,
    String? accountId,
    String? creditCardId,
    bool allowEarlierPending = false,
  }) async => _client.post(
    '/api/v1/recurring-transactions/$planId/occurrences/realize',
    body: {
      'scheduledDate': scheduledDate,
      'paidOn': ?paidOn,
      'amount': ?amount,
      'accountId': ?accountId,
      'creditCardId': ?creditCardId,
      if (allowEarlierPending) 'allowEarlierPending': true,
    },
  );

  List<Map<String, dynamic>> _items(Map<String, dynamic> json) =>
      JsonReaders.list(
        json,
        'items',
      ).map((item) => JsonReaders.object(item, 'item')).toList(growable: false);
}
