import 'dart:convert';

import 'package:business_finance_mobile/core/config/api_config.dart';
import 'package:business_finance_mobile/core/network/api_client.dart';
import 'package:business_finance_mobile/core/theme/app_theme.dart';
import 'package:business_finance_mobile/features/cash/data/cash_register_models.dart';
import 'package:business_finance_mobile/features/cash/data/cash_repository.dart';
import 'package:business_finance_mobile/features/cash/presentation/cash_controller.dart';
import 'package:business_finance_mobile/features/cash/presentation/cash_days_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../helpers/accessibility.dart';

void main() {
  group('kasa okumaları', () {
    test('özet okuması para metnini olduğu gibi taşır', () async {
      late Uri asked;
      final repository = CashRepository(
        _client((request) async {
          asked = request.url;
          return _json(_overviewJson);
        }),
      );

      final overview = await repository.loadOverview(date: '2026-11-30');

      expect(asked.path, '/api/v1/cash-register/overview');
      expect(asked.queryParameters['date'], '2026-11-30');
      expect(overview.needsSetup, isFalse);
      expect(overview.register!.name, 'Dükkan Kasası');
      expect(overview.count!.expectedBalance, '18420.0000');
      expect(overview.recentDays, hasLength(2));
      expect(overview.recentDays.first.count!.differenceSign, -1);
      expect(
        overview.recentDays.first.count!.adjustmentKind,
        CashAdjustmentKind.tookForMyself,
      );
      expect(overview.dayClose.total, '10620.0000');
      expect(overview.dayClose.zNumber, 3143);
      expect(
        overview.inTransit.items.single.kind,
        CashInTransitKind.collection,
      );
      expect(overview.inTransit.items.single.bankKey, 'ziraat');
      expect(overview.inTransit.lastDeposit!.amount, '5146.2000');
      expect(
        () => CashRegisterOverview.fromJson({
          ..._overviewJson,
          'inTransit': {..._inTransitJson, 'total': 11774.18},
        }),
        throwsFormatException,
      );
    });

    test('kasasız özet kurulumun adaylarını taşır', () {
      final overview = CashRegisterOverview.fromJson({
        ..._overviewJson,
        'register': null,
        'count': null,
        'recentDays': <Object>[],
        'candidates': [
          {
            'id': 'nakit',
            'name': 'Nakit',
            'balance': '2150.0000',
            'defaultScope': null,
          },
        ],
      });

      expect(overview.needsSetup, isTrue);
      expect(overview.candidates.single.defaultScope, isNull);
    });

    test('kurulum ya hesap ya tutar gönderir', () async {
      final bodies = <Map<String, dynamic>>[];
      final repository = CashRepository(
        _client((request) async {
          expect(request.url.path, '/api/v1/cash-register');
          bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
          return _json(_registerJson);
        }),
      );

      await repository.setUpRegister(accountId: 'nakit');
      await repository.setUpRegister(openingBalance: '4250.0000');

      expect(bodies[0], {'accountId': 'nakit'});
      expect(bodies[1], {'openingBalance': '4250.0000'});
    });

    test('Günler ayı yyyy-MM ile sorar', () async {
      late Uri asked;
      final repository = CashRepository(
        _client((request) async {
          asked = request.url;
          return _json(_monthJson());
        }),
      );

      final month = await repository.loadMonth(month: '2026-11');

      expect(asked.path, '/api/v1/cash-register/days');
      expect(asked.queryParameters['month'], '2026-11');
      expect(month.month, '2026-11');
      expect(month.days.last.pos.single.bankKey, 'ziraat');
      expect(month.totals.countedDays, 2);
    });
  });

  // Pano 34: hücrede 99.999'a kadar tam, 100 binden itibaren "bin",
  // milyondan itibaren "mn".
  test('takvim hücresi büyük tutarı kısaltır', () {
    expect(cashCellAmount('9870.0000'), '9.870');
    expect(cashCellAmount('99999.9900'), '99.999');
    expect(cashCellAmount('112450.0000'), '112 bin');
    expect(cashCellAmount('1250000.0000'), '1,25 mn');
    expect(cashCellAmount('1000000.0000'), '1 mn');
    expect(cashCellAmount('12500000.0000'), '12 mn');
  });

  group('Günler', () {
    testWidgets('takvim, iki kutu ve farkı olan günler', (tester) async {
      final repository = _Days(_monthJson());
      await _open(tester, repository);

      expect(find.text('Kasım 2026'), findsOneWidget);
      expect(find.text('9.870'), findsOneWidget);
      expect(find.text('112 bin'), findsOneWidget);
      expect(find.text('Girilen: 2 / 30 gün'), findsOneWidget);
      expect(find.text('Sayılan: 2 / 30 gün'), findsOneWidget);
      expect(find.text('−₺120'), findsWidgets);
      expect(find.text('Kasa eksik çıktı'), findsOneWidget);
      expect(find.text('Kendime aldım'), findsOneWidget);
      // Geçmiş sayımın farkı yeniden kaydedilemez; kasa yeniden sayılır.
      expect(find.text('Kaydet'), findsNothing);
      expect(repository.lastMonth, '2026-11');
      // Gelecek aya gidilmez.
      final next = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.chevron_right).first,
          matching: find.byType(IconButton),
        ),
      );
      expect(next.onPressed, isNull);
    });

    testWidgets('güne dokununca ayrıntı POS\'lara bölünür', (tester) async {
      await _open(tester, _Days(_monthJson()));

      await tester.tap(find.text('112 bin'));
      await tester.pumpAndSettle();

      expect(find.text('2 Kasım Pazartesi'), findsOneWidget);
      expect(find.text('Ziraat POS'), findsOneWidget);
      expect(find.text('Toplam'), findsOneWidget);
      expect(find.text('₺112.450,00'), findsOneWidget);
      // Takvimin işaret açıklamasında ve ayrıntıda.
      expect(find.text('Eksik'), findsNWidgets(2));
    });

    testWidgets('önceki aya gidilir', (tester) async {
      final repository = _Days(_monthJson());
      await _open(tester, repository);

      await tester.tap(find.byTooltip('Önceki ay'));
      await tester.pumpAndSettle();

      expect(repository.lastMonth, '2026-10');
      expect(find.text('Ekim 2026'), findsOneWidget);
    });

    testWidgets('hiç kaydı olmayan ay nasıl dolacağını söyler', (tester) async {
      await _open(tester, _Days(_monthJson(empty: true)));

      expect(find.text('Her gün takvimde bir kutu olur'), findsOneWidget);
      expect(find.text('Bugünün gün sonunu gir'), findsOneWidget);
      expect(find.text('Farkı olan günler'), findsNothing);
    });

    testWidgets('bu ay fark yoksa olumlu tek satır', (tester) async {
      await _open(tester, _Days(_monthJson(noDifference: true)));

      expect(find.text('Fark yok'), findsOneWidget);
      expect(find.text('Bu ay her sayım tuttu'), findsOneWidget);
    });

    testWidgets('Günler büyük metinde taşmaz', (tester) async {
      final cash = CashCountController(_Days(_monthJson()));
      final days = CashDaysController(
        cash.repository,
        clock: () => DateTime(2026, 11, 30, 18),
      );
      await pumpAtLargestTextScale(
        tester,
        MaterialApp(
          theme: AppTheme.light(),
          home: CashDaysPage(
            cashController: cash,
            daysController: days,
            onDayClose: () {},
          ),
        ),
        surfaceSize: const Size(360, 1400),
      );

      expectNoOverflow(tester);
      await expectMeetsAccessibility(tester);
    });
  });
}

Future<void> _open(WidgetTester tester, _Days repository) async {
  tester.view.physicalSize = const Size(412, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cash = CashCountController(repository);
  final days = CashDaysController(
    repository,
    clock: () => DateTime(2026, 11, 30, 18),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: CashDaysPage(
        cashController: cash,
        daysController: days,
        onDayClose: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

http.Response _json(Object body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

ApiClient _client(MockClientHandler handler) => ApiClient(
  config: ApiConfig.fromEnvironment(value: 'https://api.test'),
  httpClient: MockClient(handler),
);

class _Days implements CashRepositoryContract {
  _Days(this.json);

  final Map<String, dynamic> json;
  String? lastMonth;

  @override
  Future<CashRegisterMonth> loadMonth({String? month}) async {
    lastMonth = month;
    return CashRegisterMonth.fromJson({...json, 'month': month ?? '2026-11'});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _registerJson = <String, Object?>{
  'id': 'kasa',
  'name': 'Dükkan Kasası',
  'balance': '18420.0000',
  'defaultScope': 'business',
  'currency': 'TRY',
};

const _inTransitJson = <String, Object?>{
  'total': '2450.0000',
  'count': 1,
  'items': [
    {
      'settlementId': 's1',
      'kind': 'collection',
      'posDefinitionId': 'pos',
      'posName': 'Ziraat POS',
      'bankKey': 'ziraat',
      'counterpartyName': 'Ayşe Yılmaz',
      'accountName': 'Ziraat',
      'settlementDate': '2026-11-29',
      'expectedTransferDate': '2026-12-02',
      'isLate': false,
      'netAmount': '2450.0000',
      'dayCloseId': null,
    },
  ],
  'lastDeposit': {
    'id': 'd1',
    'date': '2026-11-27',
    'amount': '5146.2000',
    'accountName': 'Ziraat',
  },
};

final _overviewJson = <String, Object?>{
  'today': '2026-11-30',
  'register': _registerJson,
  'candidates': <Object>[],
  'count': {
    'accountId': 'kasa',
    'accountName': 'Dükkan Kasası',
    'expectedBalance': '18420.0000',
    'currency': 'TRY',
    'count': null,
    'previousCount': null,
    'todayInflow': '350.0000',
    'todayOutflow': '1830.0000',
  },
  'recentDays': [
    {
      'date': '2026-11-29',
      'closingBalance': '19900.0000',
      'hasDayClose': true,
      'count': {
        'id': 'c1',
        'counted': '19850.0000',
        'expected': '19900.0000',
        'difference': '-50.0000',
        'adjustmentStatus': 'recorded',
        'adjustmentKind': 'tookForMyself',
      },
    },
    {
      'date': '2026-11-30',
      'closingBalance': '18420.0000',
      'hasDayClose': false,
      'count': null,
    },
  ],
  'dayClose': {
    'isDone': true,
    'cashTotal': '6110.0000',
    'cardTotal': '4510.0000',
    'hasAnyDayClose': true,
    'total': '10620.0000',
    'zNumber': 3143,
  },
  'inTransit': _inTransitJson,
  'hasActivePos': true,
  'currency': 'TRY',
};

Map<String, dynamic> _monthJson({
  bool empty = false,
  bool noDifference = false,
}) => {
  'month': '2026-11',
  'register': _registerJson,
  'days': empty
      ? <Object>[]
      : [
          {
            'date': '2026-11-01',
            'hasDayClose': true,
            'dayCloseTotal': '9870.0000',
            'cashTotal': '9870.0000',
            'cardTotal': '0.0000',
            'pos': <Object>[],
            'count': {
              'id': 'c1',
              'counted': '1000.0000',
              'expected': '1000.0000',
              'difference': '0.0000',
              'adjustmentStatus': 'none',
              'adjustmentKind': null,
            },
          },
          {
            'date': '2026-11-02',
            'hasDayClose': true,
            'dayCloseTotal': '112450.0000',
            'cashTotal': '108637.6000',
            'cardTotal': '3812.4000',
            'pos': [
              {
                'posDefinitionId': 'pos',
                'name': 'Ziraat POS',
                'bankKey': 'ziraat',
                'amount': '3812.4000',
              },
            ],
            'count': {
              'id': 'c2',
              'counted': '16900.0000',
              'expected': noDifference ? '16900.0000' : '17020.0000',
              'difference': noDifference ? '0.0000' : '-120.0000',
              'adjustmentStatus': noDifference ? 'none' : 'recorded',
              'adjustmentKind': noDifference ? null : 'tookForMyself',
            },
          },
        ],
  'totals': {
    'elapsedDays': 30,
    'dayCloseDays': empty ? 0 : 2,
    'countedDays': empty ? 0 : 2,
    'dayCloseTotal': empty ? '0.0000' : '122320.0000',
    'differenceTotal': noDifference || empty ? '0.0000' : '-120.0000',
    'shortageTotal': noDifference || empty ? '0.0000' : '120.0000',
    'surplusTotal': '0.0000',
  },
  'currency': 'TRY',
};
