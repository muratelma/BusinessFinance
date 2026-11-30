import 'package:business_finance_mobile/core/models/transaction_scope.dart';
import 'package:business_finance_mobile/core/theme/app_theme.dart';
import 'package:business_finance_mobile/features/activities/data/activity_models.dart';
import 'package:business_finance_mobile/features/activities/presentation/activity_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Satır kuralı (`05-EKRAN-TASARIMI.md` §6.45, 28 Kasım 2026): başlık kaydın
/// adı ya da kişi, alt satır `Tür • kişi • hesap`; ödemede açıklama satıra
/// girmez; tutar sığmayan satırda yer değiştirir; kapsam simgeyle yazılır.
void main() {
  group('içerik', () {
    testWidgets('ödemenin başlığı kişi, açıklaması satırda yok', (
      tester,
    ) async {
      await _pump(
        tester,
        _row(
          kind: ActivityKind.counterpartySettlement,
          direction: ActivityDirection.payable,
          title: 'Havale ile',
          description: 'Havale ile',
          source: 'Dükkan Kasası',
          destination: 'Toptancı Mehmet',
          person: 'Toptancı Mehmet',
        ),
      );

      expect(find.text('Toptancı Mehmet'), findsOneWidget);
      expect(find.textContaining('Havale ile'), findsNothing);
      expect(find.textContaining('Ödeme'), findsOneWidget);
      expect(find.textContaining('Dükkan Kasası'), findsOneWidget);
    });

    testWidgets('taksitli satışın başlığı kaydın adı, kişi alt satırda', (
      tester,
    ) async {
      await _pump(
        tester,
        _row(
          kind: ActivityKind.debtOpening,
          effect: ActivityEffect.income,
          direction: ActivityDirection.receivable,
          title: 'Mobilya takımı',
          person: 'Okan Kaya',
          installments: 6,
        ),
      );

      expect(find.text('Mobilya takımı'), findsOneWidget);
      expect(find.textContaining('Taksitli satış'), findsOneWidget);
      expect(find.textContaining('Okan Kaya'), findsOneWidget);
      // Halka: taksitli plan.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('silme Ne oldu? panelinin adıyla okunur', (tester) async {
      await _pump(
        tester,
        _row(
          kind: ActivityKind.counterpartyWriteOff,
          direction: ActivityDirection.receivable,
          title: 'Eksik teslimat',
          description: 'Eksik teslimat',
          person: 'Cem Kırtasiye',
          source: 'Cem Kırtasiye',
        ),
      );

      expect(find.text('Cem Kırtasiye'), findsOneWidget);
      expect(find.textContaining('Alacağı sildim'), findsOneWidget);
      expect(find.textContaining('Eksik teslimat'), findsNothing);
    });

    testWidgets('tek taksidi kapatan ödeme sırasını yazar', (tester) async {
      await _pump(
        tester,
        _row(
          kind: ActivityKind.debtPayment,
          direction: ActivityDirection.payable,
          title: 'Buzdolabı',
          person: 'Beyaz Eşya Mağazası',
          source: 'Dükkan Kasası',
          installments: 6,
          number: 3,
          closed: 3,
        ),
      );

      expect(find.textContaining('3. taksit'), findsOneWidget);
      // Taksit ödemesinde kişi yazılmaz; başlık kaydın adıdır.
      expect(find.textContaining('Beyaz Eşya'), findsNothing);
      final ring = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(ring.value, closeTo(0.5, 0.001));
    });

    testWidgets('borç para ₺ işaretiyle çizilir', (tester) async {
      await _pump(
        tester,
        _row(
          kind: ActivityKind.counterpartyLoan,
          direction: ActivityDirection.payable,
          title: 'Emre',
          person: 'Emre',
          source: 'Dükkan Kasası',
          destination: 'Emre',
        ),
      );

      expect(find.text('₺'), findsOneWidget);
      expect(find.textContaining('Borç aldım'), findsOneWidget);
    });
  });

  group('kapsam', () {
    testWidgets('süzgeç yokken kapsamı olan kayıtta simge çizilir', (
      tester,
    ) async {
      await _pump(
        tester,
        _row(
          kind: ActivityKind.counterpartyCharge,
          direction: ActivityDirection.receivable,
          title: 'Ayşe Terzi',
          person: 'Ayşe Terzi',
          source: 'Ayşe Terzi',
          scope: TransactionScope.business,
        ),
        showScope: true,
      );

      expect(find.byIcon(Icons.storefront_outlined), findsOneWidget);
    });

    testWidgets('kapsamı olmayan ödemede simge yok', (tester) async {
      await _pump(
        tester,
        _row(
          kind: ActivityKind.counterpartySettlement,
          direction: ActivityDirection.receivable,
          title: 'Hakan',
          person: 'Hakan',
          source: 'Kasa',
          destination: 'Hakan',
        ),
        showScope: true,
      );

      expect(find.byIcon(Icons.storefront_outlined), findsNothing);
      expect(find.byIcon(Icons.person_outline), findsNothing);
    });
  });

  group('düzen', () {
    // Test yazı tipinde her harf yazı boyu kadar geniştir; genişlikler buna
    // göre seçildi.
    final loan = _row(
      kind: ActivityKind.counterpartyLoan,
      direction: ActivityDirection.payable,
      title: 'Araba',
      person: 'Emre',
      source: 'Kasa',
      destination: 'Emre',
    );

    testWidgets('üç bilgili satırda tür her ekranda ayrı satırda', (
      tester,
    ) async {
      await _pump(tester, loan, width: 1600);

      expect(find.text('Borç aldım'), findsOneWidget);
      expect(find.text('Emre • Kasa'), findsOneWidget);
    });

    testWidgets('iki bilgili satır sığınca tek satırdır', (tester) async {
      await _pump(
        tester,
        _row(
          kind: ActivityKind.counterpartySettlement,
          direction: ActivityDirection.receivable,
          title: 'Ali',
          person: 'Ali',
          source: 'Kasa',
          destination: 'Ali',
        ),
        width: 1600,
      );

      expect(find.text('Tahsilat • Kasa'), findsOneWidget);
    });

    testWidgets('dar ekranda bilgi kaybolmaz', (tester) async {
      await _pump(tester, loan, width: 360);

      expect(find.textContaining('Borç aldım'), findsOneWidget);
      expect(find.textContaining('Emre'), findsOneWidget);
      expect(find.textContaining('Kasa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

Future<void> _pump(
  WidgetTester tester,
  FinancialActivity activity, {
  double width = 412,
  bool showScope = false,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: ActivityTile(
          activity: activity,
          showDate: false,
          showScope: showScope,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

FinancialActivity _row({
  required ActivityKind kind,
  ActivityEffect effect = ActivityEffect.neutral,
  ActivityDirection? direction,
  String title = '',
  String? description,
  String? source,
  String? destination,
  String? person,
  int? installments,
  int? number,
  int? closed,
  TransactionScope? scope,
}) => FinancialActivity(
  activityId: 'row-1',
  kind: kind,
  effect: effect,
  sourceGroup: ActivitySourceGroup.counterparty,
  origin: ActivityOrigin.manual,
  status: ActivityStatus.realized,
  activityDate: '2026-11-27',
  amount: '1000.0000',
  currency: 'TRY',
  title: title,
  description: description,
  sourceName: source,
  destinationName: destination,
  counterpartyName: person,
  direction: direction,
  installmentCount: installments,
  installmentNumber: number,
  installmentsClosed: closed,
  scope: scope,
  canCancel: false,
  supportsAttachments: false,
);
