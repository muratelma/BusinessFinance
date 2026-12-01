import 'package:business_finance_mobile/core/presentation/scope_controller.dart';
import 'package:business_finance_mobile/features/activities/data/activity_models.dart';
import 'package:business_finance_mobile/features/activities/data/activity_repository.dart';
import 'package:business_finance_mobile/features/activities/data/planned_activity_models.dart';
import 'package:business_finance_mobile/features/activities/presentation/planned_activity_page.dart';
import 'package:business_finance_mobile/features/planning/presentation/recurring_pay_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_harness.dart';

/// Planlananlar (24 Kasım 2026 incelemesi): 24–30 Kasım, Hepsi; üç geciken
/// kayıt, gelir, ekstre, vergi, tutarı belli olmayan vergi, karta yansıyacak
/// abonelik, kart taksidi ve kişinin vadesi.
void main() {
  Future<void> shoot(
    WidgetTester tester,
    String name, {
    bool openOverdue = false,
  }) async {
    final scope = ScopeController(readHasBusiness: () async => true);
    await tester.runAsync(scope.ensureLoaded);
    await captureScreen(
      tester,
      name,
      PlannedActivityPageView(
        repository: _Planned(),
        asOf: DateTime(2026, 11, 24),
        openOverdue: openOverdue,
        scopeController: scope,
      ),
      withNavBar: false,
      pushed: true,
    );
  }

  testWidgets('planlananlar', (tester) async {
    await shoot(tester, 'planlananlar-01-liste');
    await shoot(tester, 'planlananlar-02-gecikenler-acik', openOverdue: true);
  }, skip: !screenshotsEnabled);

  testWidgets('tekrarlayan ödeme paneli', (tester) async {
    await captureScreen(
      tester,
      'planlananlar-03-tekrarlayan-odeme',
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showRecurringPaySheet(
                context,
                title: 'Dükkân kirası',
                dueDate: '2026-11-20',
                amount: '14000.0000',
                isIncome: false,
                sourceId: 'garanti',
                sources: const [
                  RecurringPaySource(id: 'garanti', name: 'Garanti Vadesiz'),
                  RecurringPaySource(id: 'ziraat', name: 'Ziraat vadesiz'),
                  RecurringPaySource(
                    id: 'kart',
                    name: 'Ortak kart',
                    isCard: true,
                  ),
                ],
                today: DateTime(2026, 11, 24),
                onViewPlan: () {},
                onSubmit: (_, {required allowEarlierPending}) async =>
                    const RecurringPayResult.done(),
              ),
              child: const Text('aç'),
            ),
          ),
        ),
      ),
      withNavBar: false,
      before: (tester) async {
        await tester.tap(find.text('aç'));
      },
    );
  }, skip: !screenshotsEnabled);
}

PlannedActivity _item(
  String title,
  String due, {
  String? amount,
  PlannedKind kind = PlannedKind.recurringOccurrence,
  ActivityEffect effect = ActivityEffect.expense,
  bool payment = true,
  bool toCard = false,
  String? source,
  String? taxKind,
  bool overdue = false,
  int? sequence,
}) => PlannedActivity(
  plannedActivityId: '$title-$due',
  plannedKind: kind,
  effect: effect,
  timing: overdue ? PlannedTiming.overdue : PlannedTiming.upcoming,
  readiness: PlannedReadiness.ready,
  actionKind: PlannedAction.realize,
  dueDate: due,
  amount: amount,
  currency: 'TRY',
  title: title,
  isProjected: false,
  isPaymentObligation: payment,
  postsToCard: toCard,
  sourceId: 'src-$title',
  sourceName: source,
  taxKind: taxKind,
  actionTargetId: 'target-$title',
  actionSequence: sequence,
  recurringTransactionId: 'plan-$title',
);

final _items = [
  _item(
    'Ev faturaları',
    '2026-11-15',
    amount: '1200.0000',
    source: 'Ziraat vadesiz',
    overdue: true,
  ),
  _item(
    'Dükkân kirası',
    '2026-11-20',
    amount: '14000.0000',
    source: 'Garanti Vadesiz',
    overdue: true,
  ),
  _item(
    'Ahmet Usta',
    '2026-11-22',
    amount: '3500.0000',
    kind: PlannedKind.counterpartyReceivable,
    effect: ActivityEffect.income,
    payment: false,
    overdue: true,
  ),
  _item(
    'Aylık danışmanlık sözleşmesi',
    '2026-11-25',
    amount: '18000.0000',
    effect: ActivityEffect.income,
    payment: false,
    source: 'Garanti Vadesiz',
  ),
  _item(
    'Ortak kart',
    '2026-11-25',
    amount: '1200.0000',
    kind: PlannedKind.cardStatement,
  ),
  _item(
    'Muhtasar beyanname',
    '2026-11-26',
    amount: '1750.0000',
    source: 'Garanti Vadesiz',
    taxKind: 'withholding',
  ),
  _item(
    'Netflix',
    '2026-11-28',
    amount: '229.9900',
    toCard: true,
    payment: false,
    source: 'Ortak kart',
  ),
  _item(
    'Telefon · 3/12',
    '2026-11-28',
    amount: '2083.3300',
    kind: PlannedKind.cardInstallment,
    payment: false,
    source: 'Ortak kart',
    sequence: 3,
  ),
  _item(
    'İşyeri sigortası (yıllık)',
    '2026-11-28',
    amount: '12000.0000',
    source: 'Garanti Vadesiz',
  ),
  _item('Emlak vergisi', '2026-11-30', taxKind: 'property'),
];

class _Planned extends Fake implements ActivityRepositoryContract {
  @override
  Future<PlannedActivityPage> listPlannedRange({
    required DateTime from,
    required DateTime to,
    DateTime? today,
    dynamic scope,
    PlannedTypeFilter type = PlannedTypeFilter.all,
    String? sourceId,
  }) async => PlannedActivityPage(
    asOfDate: '2026-11-24',
    daysAhead: 7,
    totalCount: _items.length,
    nearestDueDate: _items.first.dueDate,
    items: _items,
    period: const PlannedPeriod(
      from: '2026-11-24',
      to: '2026-11-30',
      paymentTotal: '4150.0000',
      paymentCount: 4,
      unknownAmountCount: 1,
      incomingTotal: '18000.0000',
      incomingCount: 1,
      cardPostingTotal: '2313.3200',
      cardPostingCount: 2,
      earlierOverdueCount: 3,
      earlierOverduePaymentTotal: '15200.0000',
      earlierOverdueUnknownAmountCount: 0,
    ),
  );
}
