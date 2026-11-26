import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:business_finance_mobile/core/theme/app_theme.dart';
import 'package:business_finance_mobile/core/widgets/app_confirm_dialog.dart';

void main() {
  /// Paneli açan sayfa; [open] sonucu [result]a yazar.
  Future<void> pump(
    WidgetTester tester,
    Future<void> Function(BuildContext context) open,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => open(context),
              child: const Text('aç'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
  }

  Future<bool> Function(BuildContext) confirm(void Function(bool) done) =>
      (context) async {
        final value = await AppConfirmDialog.show(
          context: context,
          subject: const AppConfirmSubject(
            title: 'Spotify',
            detail: 'Abonelik · ₺59,99 · Her ayın 10\'u',
          ),
          title: 'Abonelik silinsin mi?',
          lines: const [
            AppConfirmLine.removed('Bekleyen 1 vade silinir'),
            AppConfirmLine.kept("Geçmiş 1 ödeme İşlemler'de kalır"),
            AppConfirmLine.restored('Gün yeniden açılır'),
            AppConfirmLine.note('Bu işlem geri alınamaz.'),
          ],
          confirmLabel: 'Aboneliği sil',
          destructive: true,
        );
        done(value);
        return value;
      };

  testWidgets('kayıt, soru ve sonuç satırları ayrı ayrı yazılır', (
    tester,
  ) async {
    await pump(tester, confirm((_) {}));

    expect(find.text('Spotify'), findsOneWidget);
    expect(find.text("Abonelik · ₺59,99 · Her ayın 10'u"), findsOneWidget);
    expect(find.text('Abonelik silinsin mi?'), findsOneWidget);
    expect(find.text('Bekleyen 1 vade silinir'), findsOneWidget);
    expect(find.text("Geçmiş 1 ödeme İşlemler'de kalır"), findsOneWidget);
    expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    expect(find.byIcon(Icons.replay), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
    // Eylemin adı ne olacağını söyler; altında vazgeçmek.
    expect(find.widgetWithText(FilledButton, 'Aboneliği sil'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Vazgeç'), findsOneWidget);
  });

  testWidgets('onay verilince true döner', (tester) async {
    bool? result;
    await pump(tester, confirm((value) => result = value));
    await tester.tap(find.text('Aboneliği sil'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
    expect(find.text('Abonelik silinsin mi?'), findsNothing);
  });

  testWidgets('vazgeçilince false döner', (tester) async {
    bool? result;
    await pump(tester, confirm((value) => result = value));
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();

    expect(result, isFalse);
  });

  testWidgets('panelin dışına dokunmak onay sayılmaz', (tester) async {
    // Dışarı dokunup kapatmak bir karar değildir; null asla onaya dönüşmemeli.
    bool? result;
    await pump(tester, confirm((value) => result = value));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(result, isFalse);
  });

  testWidgets('kaydı olmayan kararda başlık çizilmez', (tester) async {
    await pump(
      tester,
      (context) => AppConfirmDialog.show(
        context: context,
        title: 'Çıkış yapılsın mı?',
        lines: const [AppConfirmLine.kept('Kayıtlarınız sunucuda kalır')],
        confirmLabel: 'Çıkış yap',
      ),
    );

    expect(find.text('Çıkış yapılsın mı?'), findsOneWidget);
    expect(find.text('Kayıtlarınız sunucuda kalır'), findsOneWidget);
  });

  testWidgets('iki seçenekli soru seçilenin değerini, vazgeçmek null döner', (
    tester,
  ) async {
    final results = <bool?>[];
    Future<void> open(BuildContext context) async {
      results.add(
        await AppConfirmDialog.choose<bool>(
          context: context,
          title: 'Peşin alınan ₺1.000,00 da iptal edilsin mi?',
          choices: const [
            AppConfirmChoice(
              value: true,
              label: 'İkisini de iptal et',
              detail: 'Kayıt yanlış girildiyse.',
              icon: Icons.layers_clear_outlined,
            ),
            AppConfirmChoice(
              value: false,
              label: 'Yalnız satışı iptal et',
              detail: 'İş olmadıysa.',
              icon: Icons.remove_circle_outline,
            ),
          ],
        ),
      );
    }

    await pump(tester, open);
    expect(find.text('Kayıt yanlış girildiyse.'), findsOneWidget);
    await tester.tap(find.text('Yalnız satışı iptal et'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();

    expect(results, [false, null]);
  });
}
