import 'package:business_finance_mobile/core/models/transaction_scope.dart';
import 'package:business_finance_mobile/features/cash/data/cash_register_models.dart';
import 'package:business_finance_mobile/features/cash/data/cash_repository.dart';
import 'package:business_finance_mobile/features/cash/presentation/cash_controller.dart';
import 'package:business_finance_mobile/features/cash/presentation/cash_count_view.dart';
import 'package:business_finance_mobile/features/cash/presentation/cash_days_page.dart';
import 'package:business_finance_mobile/features/cash/presentation/cash_overview_card.dart';
import 'package:business_finance_mobile/features/cash/presentation/cash_page.dart';
import 'package:business_finance_mobile/features/pos/data/pos_repository.dart';
import 'package:business_finance_mobile/features/pos/presentation/pos_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_harness.dart';

/// Kasa K2 (`stages/06.3-kasa/05-PLAN.md` §4): panolarla yan yana
/// karşılaştırma kareleri. Veri pano 31 / 37 / 41'deki örnekle aynı.
void main() {
  CashPage page(_Cash cash) => CashPage(
    cashController: CashCountController(
      cash,
      clock: () => DateTime(2026, 11, 30, 18),
    ),
    posController: PosController(_Pos()),
  );

  testWidgets('k2-01 kasa · gün sonu girilmedi', (tester) async {
    await captureScreen(
      tester,
      'k2-01-kasa',
      page(_Cash()..dayCloseDone = false),
      selectedTab: 2,
    );
  }, skip: !screenshotsEnabled);

  testWidgets('k2-02 kasa · fark çıktı', (tester) async {
    await captureScreen(
      tester,
      'k2-02-kasa-fark',
      page(_Cash()..difference = '-120.0000'),
      selectedTab: 2,
    );
  }, skip: !screenshotsEnabled);

  testWidgets('k2-03 kurulum · hesap var', (tester) async {
    await captureScreen(
      tester,
      'k2-03-kurulum-hesap-var',
      page(
        _Cash()
          ..registered = false
          ..candidates = const [
            CashRegisterCandidate(
              id: 'dukkan',
              name: 'Dükkan Kasası',
              balance: '18420.0000',
              defaultScope: TransactionScope.business,
            ),
            CashRegisterCandidate(
              id: 'nakit',
              name: 'Nakit',
              balance: '2150.0000',
            ),
          ],
      ),
      selectedTab: 2,
    );
  }, skip: !screenshotsEnabled);

  testWidgets('k2-04 kurulum · hesap yok', (tester) async {
    await captureScreen(
      tester,
      'k2-04-kurulum-hesap-yok',
      page(_Cash()..registered = false),
      selectedTab: 2,
    );
  }, skip: !screenshotsEnabled);

  testWidgets('k2-05 ilk gün · POS yok', (tester) async {
    await captureScreen(
      tester,
      'k2-05-ilk-gun',
      page(
        _Cash()
          ..flat = true
          ..dayCloseDone = false
          ..hasActivePos = false
          ..inTransit = const CashInTransit(
            total: '0.0000',
            count: 0,
            items: [],
          ),
      ),
      selectedTab: 2,
    );
  }, skip: !screenshotsEnabled);

  testWidgets('k2-06 günler', (tester) async {
    final cash = _Cash();
    final controller = CashCountController(cash);
    await captureScreen(
      tester,
      'k2-06-gunler',
      CashDaysPage(
        cashController: controller,
        daysController: CashDaysController(
          cash,
          clock: () => DateTime(2026, 11, 30, 18),
        ),
        onDayClose: () {},
      ),
      withNavBar: false,
    );
  }, skip: !screenshotsEnabled);
  testWidgets('k2-08 banknotla say', (tester) async {
    final controller = CashCountController(
      _Cash(),
      clock: () => DateTime(2026, 11, 30, 18),
    );
    await controller.load();
    await captureScreen(
      tester,
      'k2-08-banknotla-say',
      CashCountSheet(
        controller: controller,
        initialMode: CashCountMode.notes,
        initialNotes: const [42, 61, 18, 9, 0, 0],
        initialCoins: '25,50',
      ),
      withNavBar: false,
    );
  }, skip: !screenshotsEnabled);

  testWidgets('k2-07 kasa bu oturumda açıldı', (tester) async {
    final overview =
        await (_Cash()
              ..flat = true
              ..dayCloseDone = false)
            .loadOverview();
    void none() {}
    await captureScreen(
      tester,
      'k2-07-bugun-acildi',
      Material(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: CashOverviewCard(
            overview: overview,
            justOpened: true,
            onDayClose: none,
            onCount: none,
            onSaveDifference: none,
            onOpenDays: none,
            onPayFromCash: none,
            onTransfer: none,
            onTookForMyself: none,
          ),
        ),
      ),
      withNavBar: false,
    );
  }, skip: !screenshotsEnabled);
}

class _Cash implements CashRepositoryContract {
  bool registered = true;
  bool dayCloseDone = true;
  bool hasActivePos = true;
  bool flat = false;
  String? difference;
  List<CashRegisterCandidate> candidates = const [];
  CashInTransit inTransit = const CashInTransit(
    total: '11774.1800',
    count: 4,
    items: [
      CashInTransitItem(
        settlementId: 'm',
        kind: CashInTransitKind.sale,
        posName: 'Multinet',
        accountName: 'Ziraat',
        settlementDate: '2026-11-07',
        expectedTransferDate: '2026-11-22',
        isLate: true,
        netAmount: '1215.0000',
        dayCloseId: 'c',
      ),
      CashInTransitItem(
        settlementId: 'z',
        kind: CashInTransitKind.sale,
        posName: 'Ziraat POS',
        bankKey: 'ziraat',
        accountName: 'Ziraat',
        settlementDate: '2026-11-28',
        expectedTransferDate: '2026-12-01',
        isLate: false,
        netAmount: '3812.4000',
        dayCloseId: 'c',
      ),
      CashInTransitItem(
        settlementId: 'g',
        kind: CashInTransitKind.sale,
        posName: 'Garanti POS',
        bankKey: 'garanti',
        accountName: 'Garanti',
        settlementDate: '2026-11-29',
        expectedTransferDate: '2026-12-01',
        isLate: false,
        netAmount: '4296.7800',
        dayCloseId: 'c',
      ),
      CashInTransitItem(
        settlementId: 'a',
        kind: CashInTransitKind.collection,
        posName: 'Ziraat POS',
        bankKey: 'ziraat',
        counterpartyName: 'Ayşe Yılmaz',
        accountName: 'Ziraat',
        settlementDate: '2026-11-29',
        expectedTransferDate: '2026-12-02',
        isLate: false,
        netAmount: '2450.0000',
      ),
    ],
  );

  @override
  Future<CashRegisterOverview> loadOverview({String? date}) async {
    const values = [
      '17200.0000',
      '18050.0000',
      '19400.0000',
      '16900.0000',
      '17300.0000',
      '19900.0000',
      '18420.0000',
    ];
    return CashRegisterOverview(
      today: '2026-11-30',
      register: registered
          ? const CashRegisterAccount(
              id: 'kasa',
              name: 'Dükkan Kasası',
              balance: '18420.0000',
              currency: 'TRY',
              defaultScope: TransactionScope.business,
            )
          : null,
      candidates: registered ? const [] : candidates,
      count: registered
          ? CashCountToday(
              accountId: 'kasa',
              accountName: 'Dükkan Kasası',
              expectedBalance: flat ? '4250.0000' : '18420.0000',
              currency: 'TRY',
              todayInflow: flat ? '0.0000' : '350.0000',
              todayOutflow: flat ? '0.0000' : '1830.0000',
              count: difference == null
                  ? null
                  : CashCountItem(
                      id: 'bugun',
                      accountId: 'kasa',
                      accountName: 'Dükkan Kasası',
                      countDate: '2026-11-30',
                      countedAmount: '18300.0000',
                      currency: 'TRY',
                      isCancelled: false,
                      expectedBalance: '18420.0000',
                      difference: difference,
                    ),
            )
          : null,
      recentDays: registered
          ? [
              for (final (index, value) in values.indexed)
                CashRegisterRecentDay(
                  date: '2026-11-${24 + index}',
                  closingBalance: flat ? '4250.0000' : value,
                  hasDayClose: !flat && index != 6,
                  count: flat || index == 4 || index == 6
                      ? null
                      : CashRegisterCountSummary(
                          id: 'c$index',
                          counted: value,
                          adjustmentStatus: CashAdjustmentStatus.none,
                          difference: index == 3 ? '-120.0000' : '0.0000',
                        ),
                ),
            ]
          : const [],
      dayClose: CashRegisterDayCloseStep(
        isDone: dayCloseDone,
        cashTotal: '6110.0000',
        cardTotal: '4510.0000',
        hasAnyDayClose: true,
        total: dayCloseDone ? '10620.0000' : '0.0000',
        zNumber: dayCloseDone ? 3143 : null,
      ),
      inTransit: inTransit,
      hasActivePos: hasActivePos,
      currency: 'TRY',
    );
  }

  @override
  Future<CashRegisterMonth> loadMonth({String? month}) async {
    const register = CashRegisterAccount(
      id: 'kasa',
      name: 'Dükkan Kasası',
      balance: '18420.0000',
      currency: 'TRY',
    );
    final days = [
      for (var day = 1; day <= 29; day++)
        CashRegisterMonthDay(
          date: '2026-11-${day.toString().padLeft(2, '0')}',
          hasDayClose: true,
          dayCloseTotal: day == 27
              ? '11240.0000'
              : '${7200 + (day * 937) % 6100}.0000',
          cashTotal: '6110.0000',
          cardTotal: '5130.0000',
          pos: const [
            CashRegisterPosAmount(
              name: 'Ziraat POS',
              bankKey: 'ziraat',
              amount: '3812.4000',
            ),
            CashRegisterPosAmount(
              name: 'Garanti POS',
              bankKey: 'garanti',
              amount: '1317.6000',
            ),
          ],
          count: day == 14 || day == 22
              ? null
              : CashRegisterCountSummary(
                  id: 'c$day',
                  counted: '16900.0000',
                  expected: '17020.0000',
                  difference: switch (day) {
                    6 => '-50.0000',
                    18 => '20.0000',
                    27 => '-120.0000',
                    _ => '0.0000',
                  },
                  adjustmentStatus: switch (day) {
                    6 || 18 => CashAdjustmentStatus.recorded,
                    _ => CashAdjustmentStatus.none,
                  },
                  adjustmentKind: switch (day) {
                    6 => CashAdjustmentKind.tookForMyself,
                    18 => CashAdjustmentKind.income,
                    _ => null,
                  },
                ),
        ),
    ];
    return CashRegisterMonth(
      month: month ?? '2026-11',
      register: register,
      days: days,
      totals: const CashRegisterMonthTotals(
        elapsedDays: 30,
        dayCloseDays: 29,
        countedDays: 27,
        dayCloseTotal: '328936.0000',
        differenceTotal: '-150.0000',
        shortageTotal: '170.0000',
        surplusTotal: '20.0000',
      ),
      currency: 'TRY',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Pos implements PosRepositoryContract {
  @override
  Future<PosSettlementList> list({
    required bool inTransitOnly,
    String? from,
    String? to,
  }) async => const PosSettlementList(
    items: [],
    moneyInTransit: '0.0000',
    inTransitCount: 0,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
