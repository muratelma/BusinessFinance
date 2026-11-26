import 'dart:convert';

import 'package:flutter/material.dart';
import '../../helpers/accessibility.dart';
import 'package:business_finance_mobile/core/theme/app_theme.dart';
import 'package:business_finance_mobile/core/widgets/app_money_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:business_finance_mobile/core/config/api_config.dart';
import 'package:business_finance_mobile/core/network/api_client.dart';
import 'package:business_finance_mobile/core/network/api_exception.dart';
import 'package:business_finance_mobile/core/presentation/financial_data_changes.dart';
import 'package:business_finance_mobile/features/planning/data/planning_models.dart';
import 'package:business_finance_mobile/features/planning/data/planning_repository.dart';
import 'package:business_finance_mobile/features/planning/presentation/planning_controller.dart';
import 'package:business_finance_mobile/features/planning/presentation/planning_page.dart';
import 'package:business_finance_mobile/features/planning/presentation/recurring_month_strip.dart';
import 'package:business_finance_mobile/features/planning/presentation/recurring_plan_detail_page.dart';
import 'package:business_finance_mobile/features/planning/presentation/recurring_plans_page.dart';
import 'package:business_finance_mobile/features/planning/presentation/recurring_repeat_sheets.dart';
import 'package:business_finance_mobile/features/planning/presentation/recurring_rhythm_edit.dart';

void main() {
  test('deneme sorusu hatırlatma gününden başlar, bitince geçmiş yazar', () {
    RecurringPlanView view(DateTime today) => RecurringPlanView.of(
      const RecurringTransactionItem(
        id: 't1',
        sourceType: 'account',
        accountId: 'account',
        creditCardId: null,
        categoryId: 'category',
        amount: null,
        currency: 'TRY',
        kind: 'expense',
        frequency: 'monthly',
        startDate: '2026-11-18',
        endDate: null,
        occurrenceLimit: null,
        generatedOccurrenceCount: 0,
        nextOccurrenceDate: '2026-11-18',
        monthEndBehavior: 'clamp-to-last-day',
        description: 'Exxen',
        isActive: true,
        serviceKey: 'exxen',
        trialEndsOn: '2026-11-18',
        trialIntent: 'cancel',
        trialReminderDays: 3,
      ),
      PlanningSnapshot(
        recurringTransactions: const [],
        occurrences: const [],
        upcomingPayments: const [],
        report: AdvancedReport.fromJson(_reportJson),
        accounts: const [],
        categories: const [],
        creditCards: const [],
      ),
      today,
    );

    expect(view(DateTime(2026, 11, 14)).awaitsTrialAnswer, isFalse);
    final reminded = view(DateTime(2026, 11, 15));
    expect(reminded.awaitsTrialAnswer, isTrue);
    expect(reminded.trialQuestionTitle, "Deneme 18 Kasım'da bitiyor");
    expect(
      view(DateTime(2026, 11, 17)).trialQuestionTitle,
      'Deneme yarın bitiyor',
    );
    final ended = view(DateTime(2026, 11, 19));
    expect(ended.trialEnded, isTrue);
    expect(ended.trialQuestionTitle, 'Deneme 18 Kasım günü bitti');
  });

  group('ay şeridi', () {
    // Ayın sonundaki yakın günler: kenara dayanan küme sola kayar, hiçbir
    // işaret sessizce düşmez (27 Kasım 2026: 29 ve 30 nokta kalıyordu).
    test('işaretler çakışmadan ve şeridin içinde dizilir', () {
      const width = 348.0;
      const size = RecurringMonthStrip.markSize;
      double want(int day) => (day - 1) / 29 * width - size / 2;
      for (final days in [
        [27, 29, 30],
        [1, 2, 3],
        [15, 19, 20, 27, 29, 30],
        [28, 28, 29, 29, 30, 30],
      ]) {
        final lefts = RecurringMonthStrip.layoutMarks([
          for (final day in days) want(day),
        ], width);
        expect(lefts, everyElement(isNotNull), reason: '$days');
        for (var i = 0; i < lefts.length; i++) {
          expect(lefts[i]!, greaterThanOrEqualTo(0));
          expect(lefts[i]! + size, lessThanOrEqualTo(width + 0.001));
          if (i > 0) {
            expect(lefts[i]! - lefts[i - 1]!, greaterThanOrEqualTo(size));
          }
        }
      }
      // Tek başına duran işaret kendi gününün üstünde kalır.
      final alone = RecurringMonthStrip.layoutMarks([want(15)], width);
      expect(alone.single, want(15));
    });

    RecurringTransactionItem plan(
      String id, {
      String amount = '100.0000',
      bool starred = false,
      String frequency = 'monthly',
      String? serviceKey,
    }) => RecurringTransactionItem(
      id: id,
      sourceType: 'account',
      accountId: 'account',
      creditCardId: null,
      categoryId: 'category',
      amount: amount,
      currency: 'TRY',
      kind: 'expense',
      frequency: frequency,
      startDate: '2026-11-01',
      endDate: null,
      occurrenceLimit: null,
      generatedOccurrenceCount: 0,
      nextOccurrenceDate: '2026-12-01',
      monthEndBehavior: 'clamp-to-last-day',
      description: id,
      isActive: true,
      serviceKey: serviceKey,
      isStarredInRecurring: starred,
      isStarredInSubscriptions: starred,
    );
    RecurringStripDue due(String id, String date, {bool overdue = false}) =>
        RecurringStripDue(
          planId: id,
          date: date,
          overdue: overdue,
          income: false,
        );
    RecurringMonthStrip strip(
      List<RecurringTransactionItem> plans,
      List<RecurringStripDue> dues, {
      bool subscriptionsOnly = false,
      DateTime? today,
    }) => RecurringMonthStrip.of(
      summary: RecurringSummary(
        month: 11,
        paymentTotal: '0.0000',
        paymentCount: 0,
        unknownAmountCount: 0,
        cardPostingTotal: '0.0000',
        cardPostingCount: 0,
        incomingTotal: '0.0000',
        incomingCount: 0,
        subscriptionMonthlyTotal: '0.0000',
        subscriptionCount: 0,
        trialCount: 0,
        dues: dues,
      ),
      snapshot: PlanningSnapshot(
        recurringTransactions: plans,
        occurrences: const [],
        upcomingPayments: const [],
        report: AdvancedReport.fromJson(_reportJson),
        accounts: const [],
        categories: const [],
        creditCards: const [],
      ),
      today: today ?? DateTime(2026, 11, 26),
      subscriptionsOnly: subscriptionsOnly,
    );
    List<int> marked(RecurringMonthStrip s) => [
      for (final e in s.entries)
        if (e.mark != null) e.day,
    ];

    test('yıldızlılar işaretlenir, diğerleri yalnız nokta', () {
      final s = strip(
        [plan('a', starred: true), plan('b', amount: '9000.0000'), plan('c')],
        [
          due('a', '2026-11-05'),
          due('b', '2026-11-10'),
          due('c', '2026-11-20'),
        ],
      );
      expect(s.entries.map((e) => e.day), [5, 10, 20]);
      expect(marked(s), [5]);
    });

    test('yıldız yoksa ücreti en yüksek altı plan işaretlenir', () {
      final plans = [
        for (var i = 1; i <= 8; i++) plan('p$i', amount: '${i}00.0000'),
      ];
      final s = strip(plans, [
        for (var i = 1; i <= 8; i++)
          due('p$i', '2026-11-${(i * 3).toString().padLeft(2, '0')}'),
      ]);
      // En düşük iki ücret (p1, p2: 3 ve 6 Kasım) işaretsiz kalır.
      expect(marked(s), [9, 12, 15, 18, 21, 24]);
    });

    test(
      'günlük plan ve başka ayın vadesi şeride girmez; abonelik süzülür',
      () {
        final s = strip(
          [
            plan('d', frequency: 'daily'),
            plan('m'),
            plan('n', serviceKey: 'netflix'),
          ],
          [
            due('d', '2026-11-03'),
            due('m', '2026-10-15', overdue: true),
            due('m', '2026-11-15', overdue: true),
            due('n', '2026-11-05'),
          ],
        );
        expect(s.entries.map((e) => e.day), [5, 15]);
        expect(s.entries.last.overdue, isTrue);
        final subs = strip(
          [plan('m'), plan('n', serviceKey: 'netflix')],
          [due('m', '2026-11-15'), due('n', '2026-11-05')],
          subscriptionsOnly: true,
        );
        expect(subs.entries.map((e) => e.day), [5]);
      },
    );

    testWidgets('şerit ayın gerçek son gününü yazar', (tester) async {
      Future<void> pump(DateTime today) => tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SizedBox(
              width: 360,
              child: strip(const [], const [], today: today),
            ),
          ),
        ),
      );
      await pump(DateTime(2026, 2, 10));
      expect(find.text('28'), findsOneWidget);
      await pump(DateTime(2026, 12, 10));
      expect(find.text('31'), findsOneWidget);
      expect(find.text('Bugün'), findsOneWidget);
    });
  });

  group('düzenlemede ritim', () {
    RecurringOccurrenceItem occurrence(String date, String status) =>
        RecurringOccurrenceItem(
          id: 'occ-$date',
          recurringTransactionId: 'p1',
          categoryId: 'category',
          amount: '125.5000',
          currency: 'TRY',
          kind: 'expense',
          scheduledDate: date,
          description: 'Kira',
          status: status,
        );
    PlanningSnapshot snapshot(List<RecurringOccurrenceItem> items) =>
        PlanningSnapshot(
          recurringTransactions: const [],
          occurrences: items,
          upcomingPayments: const [],
          report: AdvancedReport.fromJson(_reportJson),
          accounts: const [],
          categories: const [],
          creditCards: const [],
        );
    final plan = _plan(id: 'p1', description: 'Kira');
    final today = DateTime(2026, 9, 20);

    RecurringRhythmEdit edit(List<RecurringOccurrenceItem> items) =>
        RecurringRhythmEdit(
          plan: plan,
          snapshot: snapshot(items),
          today: today,
          openDates: const ['2026-09-15', '2026-10-15'],
        );

    test('dokunulmamış ritim değişmiş sayılmaz', () {
      final rhythm = edit(const []);
      expect(rhythm.original.day, 15);
      expect(rhythm.original.firstDue, DateTime(2026, 9, 15));
      expect(rhythm.changed('monthly', rhythm.original), isFalse);
      expect(rhythm.changed('weekly', rhythm.original), isTrue);
    });

    test('yeni vade son ödemeden sonra ve bugünden başlar', () {
      expect(edit(const []).earliest, today);
      final paidAhead = edit([occurrence('2026-10-15', 'realized')]);
      expect(paidAhead.earliest, DateTime(2026, 10, 16));
    });

    test('yeni ilk vadeden önceki ödenmemiş vadeler silinir', () {
      final rhythm = edit([
        occurrence('2026-08-15', 'realized'),
        occurrence('2026-09-15', 'planned'),
      ]);
      final moved = DueChoice(day: 25, firstDue: DateTime(2026, 9, 25));
      expect(rhythm.changed('monthly', moved), isTrue);
      expect(rhythm.dropped(moved), ['2026-09-15']);
      expect(rhythm.notice(moved), 'Ödenmemiş 15 Eylül vadesi silinir.');
      // Gelmemiş vade kayıyorsa "ödenmemiş" denmez.
      final later = DueChoice(day: 25, firstDue: DateTime(2026, 10, 25));
      expect(
        rhythm.notice(later),
        'Ödenmemiş 2 vade silinir: 15 Eylül, 15 Ekim.',
      );
      final fresh = edit(const []);
      expect(
        fresh.notice(DueChoice(day: 20, firstDue: DateTime(2026, 9, 20))),
        'Ödenmemiş 15 Eylül vadesi silinir.',
      );
      final ahead = RecurringRhythmEdit(
        plan: plan,
        snapshot: snapshot(const []),
        today: DateTime(2026, 9, 10),
        openDates: const ['2026-09-15'],
      );
      expect(
        ahead.notice(DueChoice(day: 20, firstDue: DateTime(2026, 9, 20))),
        '15 Eylül vadesi silinir.',
      );
      expect(RecurringRhythmEdit.fields('monthly', moved, endDate: null), {
        'frequency': 'monthly',
        'startDate': '2026-09-25',
        'endDate': null,
        'monthEndBehavior': 'clamp-to-last-day',
        'dayOfMonth': 25,
        'months': null,
      });
    });
  });

  testWidgets('planlama ekranı erişilebilirlik kapısını geçer', (tester) async {
    await pumpAtLargestTextScale(
      tester,
      MaterialApp(
        theme: AppTheme.light(),
        home: PlanningPage(repository: _FakePlanningRepository()),
      ),
    );

    expectNoOverflow(tester);
    await expectMeetsAccessibility(tester);
  });

  test('repository preserves money strings and sends report filters', () async {
    final requestedPaths = <String>[];
    final repository = PlanningRepository(
      ApiClient(
        config: ApiConfig.fromEnvironment(value: 'https://api.test'),
        httpClient: MockClient((request) async {
          requestedPaths.add(request.url.toString());
          return http.Response(
            jsonEncode(_responseFor(request.url.path)),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final snapshot = await repository.load(
      year: 2026,
      month: 8,
      asOfDate: '2026-08-11',
      daysAhead: 30,
    );

    expect(snapshot.recurringTransactions, hasLength(2));

    // A plan written before credit-card sources existed carries no sourceType
    // and is account funded by definition.
    final legacy = snapshot.recurringTransactions.first;
    expect(legacy.amount, '125.5000');
    expect(legacy.sourceType, 'account');
    expect(legacy.accountId, 'account');
    expect(legacy.creditCardId, isNull);

    // A card-sourced plan sends a null accountId. Reading it as a required
    // string broke the whole planning and reports screen, because both are fed
    // by this one load.
    final cardPlan = snapshot.recurringTransactions.last;
    expect(cardPlan.sourceType, 'credit-card');
    expect(cardPlan.accountId, isNull);
    expect(cardPlan.creditCardId, 'card');

    // The occurrence carries its category, so every screen can name the item the
    // same way instead of one saying "Düzenli gider" and another "Fatura".
    expect(snapshot.occurrences.single.categoryId, 'category');
    expect(snapshot.occurrences.single.canRealize, isTrue);

    expect(snapshot.report.netWorth, '4800.0000');
    // Only active cards are offered as a recurring source: an inactive one
    // cannot take a charge, so it would only fail at realization time.
    expect(snapshot.creditCards, hasLength(1));
    expect(snapshot.creditCards.single.name, 'Test Kart');
    expect(
      requestedPaths,
      contains(
        'https://api.test/api/v1/reports/advanced?year=2026&month=8&asOfDate=2026-08-11&trendMonths=6&daysAhead=30',
      ),
    );
  });

  test(
    'recurring writes preserve money and use PATCH for active state',
    () async {
      late http.Request captured;
      final repository = PlanningRepository(
        ApiClient(
          config: ApiConfig.fromEnvironment(value: 'https://api.test'),
          httpClient: MockClient((request) async {
            captured = request;
            return http.Response('{}', 201);
          }),
        ),
      );

      await repository.createRecurring({
        'accountId': 'account',
        'categoryId': 'category',
        'amount': '125.5000',
        'currency': 'TRY',
      });

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(captured.url.path, '/api/v1/recurring-transactions');
      expect(body['amount'], '125.5000');
      expect(body['amount'], isA<String>());

      await repository.setRecurringActive('recurring-id', false);
      expect(captured.method, 'PATCH');
      expect(
        captured.url.path,
        '/api/v1/recurring-transactions/recurring-id/active',
      );
      expect(jsonDecode(captured.body), {'isActive': false});
    },
  );

  test('controller distinguishes unauthorized and stale cached data', () async {
    final unauthorized = PlanningController(
      _FakePlanningRepository(
        error: const ApiException(
          statusCode: 401,
          code: 'authentication.required',
          message: 'Oturum gerekli.',
        ),
      ),
      now: () => DateTime(2026, 8, 11),
    );
    await unauthorized.load();
    expect(unauthorized.unauthorized, isTrue);

    final repository = _FakePlanningRepository();
    final cached = PlanningController(
      repository,
      now: () => DateTime(2026, 8, 11),
    );
    await cached.load();
    repository.error = const ApiException(
      statusCode: 503,
      code: 'network.unavailable',
      message: 'Bağlantı kurulamadı.',
    );
    await cached.load();
    expect(cached.snapshot, isNotNull);
    expect(cached.isStale, isTrue);
  });

  // Kayıt ödendiği güne yazılır: iki uç da seçilen günü taşır. Gün
  // verilmezse gövde eskisi gibidir.
  test('gerçekleştirme isteği seçilen günü taşır', () async {
    final requests = <http.Request>[];
    final repository = PlanningRepository(
      ApiClient(
        config: ApiConfig.fromEnvironment(value: 'https://api.test'),
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response('{}', 200);
        }),
      ),
    );

    await repository.realizeOccurrence('occ-1', paidOn: '2026-10-11');
    await repository.realizeDue('plan-1', '2026-10-20', paidOn: '2026-10-12');
    await repository.realizeDue('plan-1', '2026-10-20');
    await repository.realizeDue(
      'plan-1',
      '2026-12-20',
      paidOn: '2026-10-12',
      allowEarlierPending: true,
    );
    await repository.realizeOccurrence('occ-2', allowEarlierPending: true);

    expect(
      requests[0].url.path,
      '/api/v1/recurring-transactions/occurrences/occ-1/realize',
    );
    expect(jsonDecode(requests[0].body), {'paidOn': '2026-10-11'});
    expect(
      requests[1].url.path,
      '/api/v1/recurring-transactions/plan-1/occurrences/realize',
    );
    expect(jsonDecode(requests[1].body), {
      'scheduledDate': '2026-10-20',
      'paidOn': '2026-10-12',
    });
    expect(jsonDecode(requests[2].body), {'scheduledDate': '2026-10-20'});
    // Sıra atlamanın onayı yalnız verildiğinde gövdeye girer.
    expect(jsonDecode(requests[3].body), {
      'scheduledDate': '2026-12-20',
      'paidOn': '2026-10-12',
      'allowEarlierPending': true,
    });
    expect(jsonDecode(requests[4].body), {'allowEarlierPending': true});
  });

  test(
    'realizing an occurrence invalidates transactions, dashboard and budgets',
    () async {
      final changes = FinancialDataChanges();
      final controller = PlanningController(
        _FakePlanningRepository(),
        financialDataChanges: changes,
        now: () => DateTime(2026, 8, 13),
      );

      final realized = await controller.realizeOccurrence('occurrence');

      expect(realized, isTrue);
      expect(changes.dashboardRevision, 1);
      expect(changes.budgetsRevision, 1);
    },
  );

  /// A plan that never produced money can be removed, so the list does not turn
  /// into a growing pile of disabled rows the user cannot clear.
  testWidgets('a plan can be deleted after confirming', (tester) async {
    tester.view.physicalSize = const Size(500, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakePlanningRepository(
      plans: [_plan(id: 'p1', description: 'Netflix')],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    // Silme satırda değil: planın ayrıntı sayfasında, metinli eylem.
    expect(find.text('Planı sil'), findsNothing);
    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Planı sil'));
    await tester.pumpAndSettle();
    expect(find.text('Plan silinsin mi?'), findsOneWidget);

    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(repository.deletedPlans, isEmpty);

    await tester.tap(find.text('Planı sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Planı sil'));
    await tester.pumpAndSettle();

    expect(repository.deletedPlans, ['p1']);
  });

  /// Plan satırında hiç denetim yok.
  ///
  /// İki deneme de cihazda yanlış çıktı: önce üç satırlık bir `SwitchListTile`
  /// ve altında tam genişlikte bir `Sil` şeridi, sonra rozet alanına taşınan
  /// bir silme butonu. Duraklatma ve silme artık satıra dokununca açılan
  /// panelde; liste tek işi yapıyor ve tutar sağ bloğuna döndü.
  // Vergi araştırması V-U8 ve V-U9: üç aylık plan "quarterly" yazıyordu ve
  // vadesi gelmiş bekleyen kalem varken satır iki ay sonrasını gösteriyordu.
  testWidgets('plan satırı en erken bekleyen kalemi ve sıklığı Türkçe yazar', (
    tester,
  ) async {
    final quarterly = RecurringTransactionItem(
      id: 'p1',
      sourceType: 'account',
      accountId: 'account',
      creditCardId: null,
      categoryId: 'category',
      amount: '8500.0000',
      currency: 'TRY',
      kind: 'expense',
      frequency: 'quarterly',
      startDate: '2026-08-17',
      endDate: null,
      occurrenceLimit: null,
      generatedOccurrenceCount: 1,
      nextOccurrenceDate: '2026-11-17',
      monthEndBehavior: 'clamp-to-last-day',
      description: 'Geçici vergi',
      isActive: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(
          repository: _FakePlanningRepository(
            plans: [quarterly],
            occurrences: const [
              RecurringOccurrenceItem(
                id: 'occ-1',
                recurringTransactionId: 'p1',
                categoryId: 'category',
                amount: '8500.0000',
                currency: 'TRY',
                kind: 'expense',
                scheduledDate: '2026-08-17',
                description: 'Geçici vergi',
                status: 'planned',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Üç ayda bir gider'), findsOneWidget);
    expect(find.textContaining('quarterly'), findsNothing);
    // En eski açık vade gösterilir; bugünden önceyse gecikme olarak.
    expect(find.textContaining('17 Ağu'), findsOneWidget);
    expect(find.textContaining('17 Kas'), findsNothing);
  });

  testWidgets('plan satırı denetim taşımıyor, ayrıntıyı açıyor', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(
          repository: _FakePlanningRepository(
            plans: [_plan(id: 'p1', description: 'Netflix')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Sil'), findsNothing);
    expect(find.text('Duraklat'), findsNothing);
    // Tutar satırın sağ bloğunda.
    expect(find.byType(AppMoneyText), findsWidgets);

    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();

    // Satır planın ayrıntısını açar; yönetim orada metinli eylemlerdir.
    expect(find.text('Planı duraklat'), findsOneWidget);
    expect(find.text('Planı sil'), findsOneWidget);
  });

  testWidgets(
    'yıldız ayrıntının başlığından verilir; sınır doluysa istek gitmez',
    (tester) async {
      Future<_FakePlanningRepository> open(
        List<RecurringTransactionItem> plans,
      ) async {
        final repository = _FakePlanningRepository(plans: plans);
        await tester.pumpWidget(
          // Her açılış yeni ağaç: sayfa yeni depoyla kurulur.
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.light(),
            home: RecurringPlansPage(repository: repository),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kira'));
        await tester.pumpAndSettle();
        return repository;
      }

      final free = await open([_plan(id: 'p1', description: 'Kira')]);
      // Başlıkta iki eş simge: yıldız ve kalem (pano 51 D).
      expect(find.byTooltip('Düzenle'), findsOneWidget);
      await tester.tap(find.byTooltip('Şeritte göster'));
      await tester.pumpAndSettle();
      expect(free.stars, [('p1', SummaryStrip.recurring, true)]);
      // İlk yıldızda şeridin artık yalnız yıldızlıları göstereceği söylenir.
      expect(
        find.textContaining('Tekrarlayanlar şeridine eklendi.'),
        findsOneWidget,
      );
      expect(find.textContaining('yalnız yıldızlılar görünür'), findsOneWidget);

      final full = await open([
        _plan(id: 'p1', description: 'Kira'),
        for (var i = 0; i < 6; i++)
          _plan(id: 's$i', description: 'Yıldızlı $i', starred: true),
      ]);
      await tester.tap(find.byTooltip('Şeritte göster'));
      await tester.pumpAndSettle();
      expect(full.stars, isEmpty);
      // Yer tutan kayıtlar adlarıyla yazılır.
      expect(
        find.text(
          'Tekrarlayanlar şeridinde 6 kayıt var: Yıldızlı 0, Yıldızlı 1, '
          'Yıldızlı 2, Yıldızlı 3, Yıldızlı 4, Yıldızlı 5. Önce birinin '
          'yıldızını kaldırın.',
        ),
        findsOneWidget,
      );

      // Duraklatılan plan şeride vade getirmez: yıldızı yoktur, yer tutmaz.
      expect(
        _plan(id: 'p1', description: 'Kira', isActive: false).canStar,
        isFalse,
      );
    },
  );

  testWidgets('abonelikte yıldız iki şeridi ayrı seçen menüyü açar', (
    tester,
  ) async {
    final repository = _FakePlanningRepository(
      plans: [_plan(id: 'p1', description: 'Kira', serviceKey: 'netflix')],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kira'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Özet şeridinde göster'));
    await tester.pumpAndSettle();
    expect(find.text('Tekrarlayanlar'), findsWidgets);
    await tester.tap(find.text('Abonelikler').last);
    await tester.pumpAndSettle();
    expect(repository.stars, [('p1', SummaryStrip.subscriptions, true)]);
    expect(
      find.textContaining('Abonelikler şeridine eklendi.'),
      findsOneWidget,
    );
  });

  /// Paused plans stay available but folded away, so a dozen of them cannot bury
  /// the plans that still run.
  testWidgets('paused plans are collapsed behind a counted section', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(
          repository: _FakePlanningRepository(
            plans: [
              _plan(id: 'p1', description: 'Netflix'),
              _plan(id: 'p2', description: 'Eski spor salonu', isActive: false),
              _plan(id: 'p3', description: 'Eski dergi', isActive: false),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('Duraklatılan ve bitenler'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    // Folded away until asked for.
    expect(find.text('Eski spor salonu'), findsNothing);

    await tester.tap(find.text('Duraklatılan ve bitenler'));
    await tester.pumpAndSettle();

    expect(find.text('Eski spor salonu'), findsOneWidget);
    expect(find.text('Eski dergi'), findsOneWidget);
  });

  /// Sınırına ulaşan plan sunucuda aktif değildir ama duraklatılmış da
  /// değildir: son kalemi beklerken çalışan planların arasında durur, o da
  /// ödenince katlanır ve `Sürdür` sunmaz.
  testWidgets('a plan that ran out is not shown as paused', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(
          repository: _FakePlanningRepository(
            plans: [
              _plan(id: 'p1', description: 'Depozito', completed: true),
              _plan(id: 'p2', description: 'Biten kurs', completed: true),
            ],
            occurrences: const [
              RecurringOccurrenceItem(
                id: 'occ-1',
                recurringTransactionId: 'p1',
                categoryId: 'category',
                amount: '125.5000',
                currency: 'TRY',
                kind: 'bill-payment',
                scheduledDate: '2026-08-15',
                description: 'Depozito',
                status: 'planned',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Son kalemi bekleyen plan açıkta ve sıradaki gününü yazıyor.
    expect(find.text('Depozito'), findsOneWidget);
    expect(find.textContaining('15 Ağu'), findsOneWidget);
    expect(find.text('Biten kurs'), findsNothing);

    await tester.tap(find.text('Duraklatılan ve bitenler'));
    await tester.pumpAndSettle();

    expect(find.text('Tamamlandı'), findsOneWidget);
    expect(find.text('Duraklatıldı'), findsNothing);

    await tester.tap(find.text('Biten kurs'));
    await tester.pumpAndSettle();

    expect(find.text('Planı sürdür'), findsNothing);
    expect(find.text('Planı sil'), findsOneWidget);
  });

  testWidgets('Tekrarlayanlar arar; sonuçsuz arama yazılan adla plan açar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(
          repository: _FakePlanningRepository(
            plans: [
              _plan(id: 'p1', description: 'İşyeri kirası'),
              _plan(id: 'p2', description: 'Netflix'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tekrarlayanlar'), findsOneWidget);
    // Türkçe büyük/küçük harf farkı aramada ad farkı değildir.
    await tester.enterText(find.byType(TextField), 'işyeri');
    await tester.pumpAndSettle();
    expect(find.text('İşyeri kirası'), findsOneWidget);
    expect(find.text('Netflix'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Spor salonu');
    await tester.pumpAndSettle();
    expect(find.text('“Spor salonu” adında plan yok'), findsOneWidget);

    await tester.tap(find.text('“Spor salonu” adıyla plan ekle'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(TextFormField),
        matching: find.text('Spor salonu'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('plan ayrıntısı açık vadeleri, geçmişi ve yönetimi gösterir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    RecurringOccurrenceItem occurrence(String id, String date, String status) =>
        RecurringOccurrenceItem(
          id: id,
          recurringTransactionId: 'p1',
          categoryId: 'category',
          amount: '125.5000',
          currency: 'TRY',
          kind: 'bill-payment',
          scheduledDate: date,
          description: 'Kira',
          status: status,
        );
    final repository = _FakePlanningRepository(
      plans: [_plan(id: 'p1', description: 'Kira')],
      occurrences: [
        occurrence('o1', '2026-06-15', 'realized'),
        occurrence('o2', '2026-07-15', 'realized'),
        occurrence('o3', '2026-05-15', 'realized'),
        occurrence('o4', '2026-08-15', 'planned'),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kira'));
    await tester.pumpAndSettle();

    expect(find.textContaining("Her ayın 15'i"), findsOneWidget);
    expect(find.text('Açık vadeler'), findsOneWidget);
    // Bekleyen Ağustos vadesi gecikmiş; sıradaki Eylül de görünür.
    expect(find.text('Ağustos vadesi'), findsOneWidget);
    expect(find.textContaining('gün gecikti'), findsWidgets);
    expect(find.text('Eylül vadesi'), findsOneWidget);
    expect(find.text('Ödedim ›'), findsWidgets);
    // Geçmişte son ikisi ve Tümü; geçmişi olan plan da silinebilir
    // (kayıtları İşlemler'de kalır, 24 Kasım 2026).
    expect(find.text('15 Temmuz 2026'), findsOneWidget);
    expect(find.text('15 Haziran 2026'), findsOneWidget);
    expect(find.text('15 Mayıs 2026'), findsNothing);
    expect(find.text('Tümü'), findsOneWidget);
    expect(find.text('Planı sil'), findsOneWidget);
    expect(find.text('Planı duraklat'), findsOneWidget);
    expect(find.text('Planı sona erdir'), findsNothing);

    await tester.tap(find.text('Ağustos vadesi'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.textContaining(RegExp(r'^(Ödemeyi|Geliri|Harcamayı) kaydet$')),
    );
    await tester.pumpAndSettle();
    expect(repository.realizedOccurrences, ['o4']);
  });

  testWidgets('planı vadeden itibaren düzenler ve sona erdirir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakePlanningRepository(
      plans: [_plan(id: 'p1', description: 'Kira')],
      accounts: const [PlanningChoice(id: 'account', name: 'Banka')],
      categories: const [
        PlanningChoice(id: 'category', name: 'Kira', type: 'expense'),
      ],
      occurrences: const [
        RecurringOccurrenceItem(
          id: 'o1',
          recurringTransactionId: 'p1',
          categoryId: 'category',
          amount: '125.5000',
          currency: 'TRY',
          kind: 'bill-payment',
          scheduledDate: '2026-08-15',
          description: 'Kira',
          status: 'planned',
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kira').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Düzenle'));
    await tester.pumpAndSettle();
    expect(find.text('Planı düzenle'), findsOneWidget);
    expect(find.text('Değişiklik hangi vadeden geçerli'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Tutar'), '150');
    await tester.tap(find.text('Değişiklikleri kaydet'));
    await tester.pumpAndSettle();
    final update = repository.updates.single;
    expect(update.$2['amount'], '150.0000');
    expect(update.$2['effectiveFrom'], '2026-08-15');
    expect(update.$2['frequency'], 'monthly');

    // Bitiş Düzenle'dedir: son vade açık vadelerden seçilir ve plan o
    // vadeden sonra biter ("Planı sona erdir" ayrı eylem değildir).
    await tester.tap(find.byTooltip('Düzenle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bitiş'));
    await tester.pumpAndSettle();
    // Son vade paneli: açık vadeler kutucuk; ilki 15 Ağustos.
    await tester.tap(find.text('15 Ağu').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Son vadeyi kaydet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Değişiklikleri kaydet'));
    await tester.pumpAndSettle();
    expect(repository.ends.single, ('p1', '2026-08-15'));
  });

  testWidgets('reports expose chart semantics and a visible text alternative', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: PlanningPage(repository: _FakePlanningRepository()),
      ),
    );
    await tester.pumpAndSettle();

    // Sayfa yalnız raporları gösterir (eski sekmeler kalktı).
    expect(find.text('Raporlar'), findsOneWidget);
    expect(find.text('Tekrarlayanlar'), findsNothing);

    expect(find.byKey(const Key('cash-flow-chart')), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const Key('cash-flow-chart'))).label,
      contains('Nakit akışı grafiği. 7.2026 net ₺1.400,00'),
    );
    expect(find.byKey(const Key('cash-flow-chart-labels')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('cash-flow-chart-labels')),
        matching: find.text('07.2026'),
      ),
      findsOneWidget,
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cash-flow-text-alternative')), findsOneWidget);
    expect(find.text('Gelir ₺2.000,00 • gider ₺600,00'), findsOneWidget);
    semantics.dispose();
  });

  /// Hesap bakiyesi ile kart borcu aynı tonda yazılıyordu.
  ///
  /// İkisi zıt şeyler: biri elinizdeki para, diğeri yükümlülük. Aynı renkte
  /// alt alta duran iki liste, "5.150 var" ile "350 borçluyum" arasındaki farkı
  /// tek bakışta göstermiyordu.
  testWidgets('kart borçları gider tonunda, hesap bakiyeleri nötr', (
    tester,
  ) async {
    // Dağılım bölümleri raporlar sekmesinin en altında; ekran büyütülüyor ki
    // testin ölçtüğü şey kaydırma değil ton olsun.
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: PlanningPage(repository: _FakePlanningRepository()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Raporlar'));
    await tester.pumpAndSettle();

    final sections = tester
        .widgetList<AppMoneyText>(find.byType(AppMoneyText))
        .where(
          (money) => money.amount == '350.0000' || money.amount == '5150.0000',
        )
        .toList(growable: false);

    final debt = sections.firstWhere((money) => money.amount == '350.0000');
    final balance = sections.firstWhere((money) => money.amount == '5150.0000');
    expect(debt.effect, AppMoneyEffect.expense);
    // Bakiye rol taşımıyor: `neutral` tonu maviyi getiriyor (ADR 0008) ve
    // bakiye listesi renkli bir role sahipmiş gibi okunuyordu.
    expect(balance.effect, isNull);
  });

  /// Bitiş tarihi formun `Tekrar` grubundadır; seçilince plan o gün biter.
  /// Vade günü ve ilk vade tek panelde seçilir ve birbiriyle çelişemez.
  testWidgets('plan formu bitiş tarihini ve vadeyi gönderiyor', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakePlanningRepository(
      accounts: const [PlanningChoice(id: 'account', name: 'Banka')],
      categories: const [
        PlanningChoice(id: 'category', name: 'Kira', type: 'expense'),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RecurringPlansPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tekrarlayan plan ekle'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Tutar'), '4500');
    await tester.tap(find.text('Ödeme kaynağı'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Banka').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kira').last);
    await tester.pumpAndSettle();

    // Vade: ayın 5'i; ilk vade o günün sıradaki tarihlerinden seçilir.
    await tester.tap(find.text('Vade'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vadeyi kaydet'));
    await tester.pumpAndSettle();

    // Bitiş: "Belirli bir vadede bitsin" planın vadelerini kutucuk açar;
    // ilk kutucuk ilk ödemedir.
    await tester.ensureVisible(find.text('Bitiş'));
    await tester.tap(find.text('Bitiş'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belirli bir vadede bitsin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3. ödeme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bitişi kaydet'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Planı kaydet'));
    await tester.tap(find.text('Planı kaydet'));
    await tester.pumpAndSettle();

    final created = repository.createdRecurring;
    expect(created, isNotNull);
    expect(created!['dayOfMonth'], 5);
    expect((created['startDate'] as String).endsWith('-05'), isTrue);
    expect(created['endDate'], isNotNull);
    expect(created['endDate'], isA<String>());
    expect(created.containsKey('occurrenceLimit'), isFalse);
  });
}

Object _responseFor(String path) => switch (path) {
  '/api/v1/recurring-transactions' => {
    'items': [
      {
        'id': 'recurring',
        'accountId': 'account',
        'categoryId': 'category',
        'amount': '125.5000',
        'currency': 'TRY',
        'kind': 'bill-payment',
        'frequency': 'monthly',
        'startDate': '2026-08-15',
        'endDate': null,
        'occurrenceLimit': 12,
        'generatedOccurrenceCount': 2,
        'nextOccurrenceDate': '2026-08-15',
        'monthEndBehavior': 'clamp-to-last-day',
        'description': 'İnternet',
        'isActive': true,
      },
      // Card sourced: accountId is null and the card carries the source. Written
      // by the server since credit-card recurring plans landed.
      {
        'id': 'recurring-card',
        'sourceType': 'credit-card',
        'accountId': null,
        'creditCardId': 'card',
        'categoryId': 'category',
        'amount': '149.9000',
        'currency': 'TRY',
        'kind': 'bill-payment',
        'frequency': 'monthly',
        'startDate': '2026-08-15',
        'endDate': null,
        'occurrenceLimit': null,
        'generatedOccurrenceCount': 0,
        'nextOccurrenceDate': '2026-09-15',
        'monthEndBehavior': 'clamp-to-last-day',
        'description': 'Streaming',
        'isActive': true,
      },
    ],
  },
  '/api/v1/recurring-transactions/occurrences' => {
    'items': [
      {
        'id': 'occurrence',
        'recurringTransactionId': 'recurring',
        'occurrenceKey': 'k',
        'sourceType': 'account',
        'accountId': 'account',
        'creditCardId': null,
        'categoryId': 'category',
        'amount': '125.5000',
        'currency': 'TRY',
        'kind': 'bill-payment',
        'scheduledDate': '2026-08-15',
        'description': null,
        'status': 'planned',
        'budgetTransactionId': null,
        'creditCardChargeId': null,
        'realizedAtUtc': null,
      },
    ],
  },
  '/api/v1/upcoming-payments' => {'items': <Object>[]},
  '/api/v1/reports/advanced' => _reportJson,
  '/api/v1/accounts' => {
    'items': [
      {'id': 'account', 'name': 'Ana hesap'},
    ],
  },
  '/api/v1/categories' => {
    'items': [
      {'id': 'category', 'name': 'Fatura', 'type': 'expense'},
    ],
  },
  '/api/v1/credit-cards' => {
    'items': [
      {'id': 'card', 'name': 'Test Kart', 'isActive': true},
      // Inactive cards are dropped: they cannot take a charge.
      {'id': 'closed-card', 'name': 'Kapalı Kart', 'isActive': false},
    ],
  },
  _ => throw StateError('Unexpected path: $path'),
};

const _reportJson = {
  'asOfDate': '2026-08-11',
  'currency': 'TRY',
  'netWorth': {
    'liquidAssets': '5150.0000',
    'creditCardDebt': '350.0000',
    'receivableDebt': '0.0000',
    'payableDebt': '0.0000',
    'netWorth': '4800.0000',
    'moneyInTransit': '0.0000',
  },
  'periodComparison': {
    'current': {
      'year': 2026,
      'month': 8,
      'income': '3000.0000',
      'expense': '1100.0000',
      'net': '1900.0000',
    },
    'previous': {
      'year': 2026,
      'month': 7,
      'income': '2000.0000',
      'expense': '600.0000',
      'net': '1400.0000',
    },
    'incomeChange': '1000.0000',
    'expenseChange': '500.0000',
    'netChange': '500.0000',
  },
  'cashFlowTrend': [
    {
      'year': 2026,
      'month': 7,
      'income': '2000.0000',
      'expense': '600.0000',
      'net': '1400.0000',
    },
    {
      'year': 2026,
      'month': 8,
      'income': '3000.0000',
      'expense': '1100.0000',
      'net': '1900.0000',
    },
  ],
  'budgetVariances': <Object>[],
  'futureLoad': {
    'fromDate': '2026-08-11',
    'throughDate': '2026-09-10',
    'recurringAmount': '125.0000',
    'creditCardStatementAmount': '350.0000',
    'installmentAmount': '100.0000',
    'totalAmount': '575.0000',
  },
  'accountDistribution': [
    {
      'accountId': 'account',
      'accountName': 'Ana hesap',
      'balance': '5150.0000',
    },
  ],
  'cardDistribution': [
    {
      'creditCardId': 'card',
      'creditCardName': 'Ana kart',
      'debt': '350.0000',
      'availableLimit': '1650.0000',
    },
  ],
};

RecurringTransactionItem _plan({
  required String id,
  required String description,
  bool isActive = true,
  bool completed = false,
  bool starred = false,
  String? serviceKey,
}) => RecurringTransactionItem(
  id: id,
  sourceType: 'account',
  accountId: 'account',
  creditCardId: null,
  categoryId: 'category',
  amount: '125.5000',
  currency: 'TRY',
  kind: 'bill-payment',
  frequency: 'monthly',
  startDate: '2026-08-15',
  endDate: null,
  occurrenceLimit: completed ? 1 : null,
  generatedOccurrenceCount: completed ? 1 : 0,
  nextOccurrenceDate: completed ? null : '2026-09-15',
  monthEndBehavior: 'clamp-to-last-day',
  description: description,
  isActive: isActive && !completed,
  isStarredInRecurring: starred,
  serviceKey: serviceKey,
);

class _FakePlanningRepository implements PlanningRepositoryContract {
  _FakePlanningRepository({
    this.error,
    this.plans = const [],
    this.occurrences = const [],
    this.accounts = const [],
    this.categories = const [],
  });

  ApiException? error;
  final List<RecurringTransactionItem> plans;
  final List<RecurringOccurrenceItem> occurrences;
  final List<UpcomingPaymentItem> upcomingPayments = const [];
  final List<PlanningChoice> accounts;
  final List<PlanningChoice> categories;

  @override
  Future<PlanningSnapshot> load({
    required int year,
    required int month,
    required String asOfDate,
    required int daysAhead,
  }) async {
    if (error case final value?) throw value;
    return PlanningSnapshot(
      recurringTransactions: plans,
      occurrences: occurrences,
      upcomingPayments: upcomingPayments,
      report: AdvancedReport.fromJson(_reportJson),
      accounts: accounts,
      categories: categories,
      creditCards: const [],
    );
  }

  Map<String, Object?>? createdRecurring;

  final List<(String, Map<String, Object?>)> updates = [];
  final List<(String, String)> ends = [];

  @override
  Future<void> updateRecurring(String id, Map<String, Object?> input) async {
    updates.add((id, input));
  }

  @override
  Future<void> endRecurring(String id, String lastDueDate) async {
    ends.add((id, lastDueDate));
  }

  @override
  Future<void> createRecurring(Map<String, Object?> input) async {
    createdRecurring = input;
  }

  final List<String> realizedOccurrences = [];
  final List<String> realizedDue = [];
  final List<String?> paidOn = [];

  @override
  Future<void> realizeOccurrence(
    String id, {
    String? paidOn,
    String? amount,
    String? accountId,
    String? creditCardId,
    bool allowEarlierPending = false,
  }) async {
    _guardOrder(allowEarlierPending);
    realizedOccurrences.add(id);
    this.paidOn.add(paidOn);
  }

  /// Sunucu "önceki kalem bekliyor" der; onaylı istek geçer.
  bool earlierItemPending = false;
  final List<bool> allowEarlierPending = [];

  void _guardOrder(bool allowed) {
    allowEarlierPending.add(allowed);
    if (earlierItemPending && !allowed) {
      throw const ApiException(
        statusCode: 409,
        code: 'recurring.earlier_item_pending',
        message: 'Bu plandan daha önceki bir kalem hâlâ bekliyor.',
        pendingScheduledDate: '2026-10-20',
        pendingCount: 2,
      );
    }
  }

  @override
  Future<void> realizeDue(
    String planId,
    String scheduledDate, {
    String? paidOn,
    String? amount,
    String? accountId,
    String? creditCardId,
    bool allowEarlierPending = false,
  }) async {
    _guardOrder(allowEarlierPending);
    realizedDue.add('$planId@$scheduledDate');
    this.paidOn.add(paidOn);
  }

  final List<String> deletedPlans = [];

  @override
  Future<void> deleteRecurring(String id) async {
    deletedPlans.add(id);
  }

  final List<String> endedSubscriptions = [];

  @override
  Future<void> endSubscription(String id) async {
    endedSubscriptions.add(id);
  }

  @override
  Future<void> setRecurringActive(String id, bool isActive) async {}

  final List<(String, SummaryStrip, bool)> stars = [];

  @override
  Future<void> setRecurringStar(
    String id,
    SummaryStrip strip,
    bool isStarred,
  ) async {
    stars.add((id, strip, isStarred));
  }
}
