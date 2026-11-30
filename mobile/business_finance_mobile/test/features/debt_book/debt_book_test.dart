import 'package:business_finance_mobile/core/models/transaction_scope.dart';
import 'package:business_finance_mobile/core/network/api_exception.dart';
import 'package:business_finance_mobile/core/presentation/cancelled_visibility.dart';
import 'package:business_finance_mobile/core/presentation/scope_controller.dart';
import 'package:business_finance_mobile/core/theme/app_theme.dart';
import 'package:business_finance_mobile/features/debt_book/data/debt_book_models.dart';
import 'package:business_finance_mobile/features/debt_book/data/debt_book_repository.dart';
import 'package:business_finance_mobile/features/activities/data/activity_models.dart';
import 'package:business_finance_mobile/core/theme/app_radius.dart';
import 'package:business_finance_mobile/core/widgets/app_category_field.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/counterparty_page_controller.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/credit_entry_form_view.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_actions.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_entry_page.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/counterparty_page_view.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_entry_form_view.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_entry_sheet.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_entry_submitter.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_record_controller.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_record_edit.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_settle_sheet.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_book_controller.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_book_view.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_people_page.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_closed_page.dart';
import 'package:business_finance_mobile/features/debt_book/presentation/debt_record_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// `Borç ve alacak` (Faz 5): sunucu cevabının okunması, kapsam ve yenileme,
/// listenin sekme/süzgeç/arama davranışı ve taşma.
void main() {
  _recordEditTests();
  group('DebtBook.fromJson', () {
    test('satırları, kişileri ve toplamları sunucudan okur', () {
      final book = DebtBook.fromJson(_json);

      expect(book.receivableTotal, '7000.0000');
      expect(book.payableOverdue, '500.0000');
      expect(book.closedReceivableCount, 2);
      final ayse = book.items.first;
      expect(ayse.isLedger, isTrue);
      expect(ayse.section, DebtBookSection.overdue);
      expect(ayse.scope, TransactionScope.business);
      expect(ayse.hasOverdue, isTrue);
      final kredi = book.items[1];
      expect(kredi.isInstallment, isTrue);
      expect(kredi.paidInstallmentCount, 3);
      // Tek ödemeli kayıtta da taksit sayısı gelir; taksitli sayılmaz.
      final single = DebtBookItem.fromJson({
        ..._json['items'][1] as Map<String, dynamic>,
        'planKind': 'single',
        'installmentCount': 1,
        'openInstallmentCount': 1,
      });
      expect(single.isInstallment, isFalse);
      // Tanınmayan bölüm listeyi bozmaz, `Vadesiz`e düşer.
      expect(book.items[2].section, DebtBookSection.undated);
      expect(book.people.single.isActive, isFalse);
    });

    test('kişi sayfası cevabı okunur (sunucunun gerçek cevabı)', () {
      final page = CounterpartyPageData.fromJson(const {
        'id': '5ec0b59c-fced-498e-87e3-45c49009b493',
        'name': 'Deneme Kişi',
        'note': null,
        'isActive': true,
        'scope': 'business',
        'openingReceivable': '0.0000',
        'openingPayable': '0.0000',
        'owedToYou': '1000.0000',
        'owedByYou': '0.0000',
        'overdueReceivable': '0.0000',
        'overduePayable': '0.0000',
        'nextReceivableDueDate': null,
        'nextReceivableDueAmount': '0.0000',
        'nextPayableDueDate': null,
        'nextPayableDueAmount': '0.0000',
        'collect': {'full': '1000.0000', 'overdue': '0.0000'},
        'pay': {'full': '0.0000', 'overdue': '0.0000'},
        'records': <Object>[],
      });
      expect(page.collect.full, '1000.0000');
      expect(page.pay.hasFull, isFalse);
      expect(page.owesYou, isTrue);
      expect(page.scope, TransactionScope.business);
    });

    test('tutarın tamamı avanssa satır avans yazar', () {
      const item = DebtBookItem(
        isLedger: true,
        id: 'cp',
        side: DebtSide.payable,
        section: DebtBookSection.undated,
        title: 'Mehmet Usta',
        remaining: '2000.0000',
        overdue: '0.0000',
        advanceAmount: '2000.0000',
      );
      expect(item.isAllAdvance, isTrue);
      expect(item.kindLabel, 'Alınan avans');
    });

    test('tür adı kuralı: tam ad, sayı, iki tür, kayıt sayısı', () {
      DebtBookItem ledger({
        int charges = 0,
        int loans = 0,
        bool opening = false,
      }) => DebtBookItem(
        isLedger: true,
        id: 'cp',
        side: DebtSide.receivable,
        section: DebtBookSection.undated,
        title: 'Ayşe',
        remaining: '100.0000',
        overdue: '0.0000',
        openCharges: charges,
        openLoans: loans,
        openingOpen: opening,
      );
      expect(ledger(charges: 1).kindLabel, 'Veresiye satış');
      expect(ledger(charges: 3).kindLabel, '3 satış');
      expect(ledger(charges: 1, loans: 1).kindLabel, 'Satış ve borç para');
      expect(ledger(charges: 2, loans: 1, opening: true).kindLabel, '4 kayıt');
      expect(ledger(loans: 1).kindLabel, 'Verilen borç');
    });
  });

  group('DebtBookController', () {
    test('kapsamı anahtardan okur ve değişince yeniden okur', () async {
      final scope = ScopeController();
      await scope.applyHasBusiness(true);
      final repository = _Repository();
      final controller = DebtBookController(
        repository,
        scopeController: scope,
        now: () => DateTime(2026, 11, 23),
      );
      await controller.load();
      expect(repository.calls.single, (asOf: '2026-11-23', scope: null));

      await scope.select(TransactionScope.business);
      await pumpEventQueue();
      expect(repository.calls.last.scope, TransactionScope.business);
      expect(controller.book, isNotNull);
      controller.dispose();
    });

    test('yenileme düşerse eski liste kalır ve uyarı verilir', () async {
      final repository = _Repository();
      final controller = DebtBookController(repository);
      await controller.load();
      repository.fail = true;
      await controller.load();
      expect(controller.book, isNotNull);
      expect(controller.isStale, isTrue);
      expect(controller.unauthorized, isFalse);
      controller.dispose();
    });
  });

  group('akış türleri', () {
    test('borç para ve vazgeçme tanınır, yönle adlanır', () {
      expect(
        ActivityKind.fromApi('counterparty-loan'),
        ActivityKind.counterpartyLoan,
      );
      expect(
        ActivityKind.counterpartyLoan.labelFor(ActivityDirection.receivable),
        'Borç verdim',
      );
      expect(
        ActivityKind.counterpartyWriteOff.labelFor(ActivityDirection.payable),
        'Borç silindi',
      );
      expect(
        ActivityKind.counterpartyWriteOff.labelFor(
          ActivityDirection.receivable,
        ),
        'Alacağı sildim',
      );
    });
  });

  group('CounterpartyPageController', () {
    CounterpartyPageController controller(_Repository repository) =>
        CounterpartyPageController(
          repository,
          counterpartyId: 'cp-hasan',
          now: () => DateTime(2026, 11, 23),
        );

    // Ortak `İptal edilenleri göster` (30 Kasım 2026): kişinin hareketleri
    // İşlemler'le aynı seçimi okur ve değiştirir; süzgeç sayılmaz.
    test('iptal edilenler ortak seçime uyar, süzgeç sayılmaz', () async {
      final repository = _Repository();
      final visibility = CancelledVisibility();
      final page = CounterpartyPageController(
        repository,
        counterpartyId: 'cp-hasan',
        cancelledVisibility: visibility,
        now: () => DateTime(2026, 11, 23),
      );
      await page.load();
      expect(repository.movementCalls.last.filter.includeCancelled, isFalse);
      expect(page.filter.isEmpty, isTrue);

      await page.applyFilter(page.filter.withCancelled(true));
      expect(visibility.show, isTrue);
      expect(repository.movementCalls.last.filter.includeCancelled, isTrue);
      expect(page.filter.isEmpty, isTrue);
      expect(page.filter.labels, isEmpty);

      // İşlemler'de kapatıldı: kişinin hareketleri de yeniden okunur.
      final calls = repository.movementCalls.length;
      await visibility.set(false);
      await Future<void>.delayed(Duration.zero);
      expect(repository.movementCalls.length, calls + 1);
      expect(repository.movementCalls.last.filter.includeCancelled, isFalse);
      page.dispose();
    });

    test(
      'özet ve hareketler; sayfa sayfa yüklenir, süzgeç sunucuya gider',
      () async {
        final repository = _Repository();
        final page = controller(repository);
        await page.load();
        expect(page.page?.name, _person.name);
        expect(page.movements, hasLength(2));
        // Hareketi olan kişi silinmez; menü pasife almayı sunar.
        expect(page.hasHistory, isTrue);
        expect(page.movements.first.kind, ActivityKind.counterpartyLoan);
        expect(page.hasMore, isTrue);
        await page.loadMore();
        expect(page.movements, hasLength(3));
        expect(page.hasMore, isFalse);

        await page.applyFilter(
          const PersonMovementFilter(
            kind: PersonMovementKind.trade,
            side: DebtSide.payable,
          ),
        );
        final last = repository.movementCalls.last;
        expect(last.page, 1);
        expect(last.filter.kind.apiValue, 'counterparty-charge');
        expect(last.filter.side, DebtSide.payable);
        page.dispose();
      },
    );

    test('kişinin kendisi: düzenle, pasife al, açılış bakiyesi, sil', () async {
      final repository = _Repository();
      final page = controller(repository);
      await page.load();

      // Düzenlemede etkinlik değişmez; tür boşsa gönderilmez.
      expect(await page.edit(name: 'Hasan Bakkal', note: 'Çarşı'), isNull);
      expect(repository.created.last.$1, 'update:cp-hasan');
      expect(repository.created.last.$2, {
        'name': 'Hasan Bakkal',
        'isActive': true,
        'note': 'Çarşı',
        'scope': null,
      });

      // Pasife almak adı ve notu korur.
      expect(await page.setActive(false), isNull);
      expect((repository.created.last.$2! as Map)['isActive'], isFalse);
      expect((repository.created.last.$2! as Map)['name'], _person.name);

      expect(
        await page.setOpening(receivable: '500.0000', payable: '0.0000'),
        isNull,
      );
      expect(repository.created.last.$1, 'opening:cp-hasan');

      expect(await page.delete(), isNull);
      expect(repository.created.last.$1, 'delete:cp-hasan');

      // Sunucunun reddi cümlesiyle döner.
      repository.refuse = 'Hareketi olan kişi silinemez.';
      expect(await page.delete(), 'Hareketi olan kişi silinemez.');
      page.dispose();
    });

    test('tahsilat ve ödeme yerine göre kurulur', () async {
      final repository = _Repository();
      final page = controller(repository);
      DebtSettlement settlement(String source, {bool discount = false}) =>
          DebtSettlement(
            side: source.startsWith('card')
                ? DebtSide.payable
                : DebtSide.receivable,
            amount: '250.0000',
            date: '2026-11-23',
            sourceId: source,
            clientRequestId: 'req-1',
            closeRemainderAsDiscount: discount,
          );
      expect(await page.settle(settlement('account:a1')), isNull);
      expect(await page.settle(settlement('pos:p1')), isNull);
      expect(await page.settle(settlement('card:c1', discount: true)), isNull);

      expect(repository.settled[0], containsPair('accountId', 'a1'));
      expect(repository.settled[0], containsPair('direction', 'receivable'));
      expect(repository.settled[0], containsPair('clientRequestId', 'req-1'));
      expect(repository.settled[1]['card'], {'posDefinitionId': 'p1'});
      expect(repository.settled[1].containsKey('accountId'), isFalse);
      expect(repository.settled[2], containsPair('creditCardId', 'c1'));
      expect(repository.settled[2], containsPair('direction', 'payable'));
      expect(
        repository.settled[2],
        containsPair('closeRemainderAsDiscount', true),
      );
      page.dispose();
    });

    test('reddedilen kayıt panelde söylenecek cümleyi döner', () async {
      final repository = _Repository()..refuse = 'credit_cards.limit_exceeded';
      final page = controller(repository);
      final message = await page.settle(
        const DebtSettlement(
          side: DebtSide.payable,
          amount: '9000.0000',
          date: '2026-11-23',
          sourceId: 'card:c1',
          clientRequestId: 'req-2',
        ),
      );
      expect(message, isNotNull);
      page.dispose();
    });

    test('indirim satışın kimliğiyle yazılır', () async {
      final repository = _Repository();
      final page = controller(repository);
      await page.load();
      final charge = page.movements[1];
      expect(
        await page.discount(
          charge,
          amount: '200.0000',
          date: '2026-11-23',
          clientRequestId: 'req-3',
        ),
        isNull,
      );
      expect(repository.discounts.single.$1, charge.activityId);
      expect(
        repository.discounts.single.$2,
        containsPair('amount', '200.0000'),
      );
      page.dispose();
    });
  });

  group('DebtEntrySubmitter (kayıt nereye gider)', () {
    DebtEntryDraft draft(
      DebtEntryKind kind, {
      DebtPersonChoice? person,
      int? installments,
      bool carriedOver = false,
      DebtSide? side,
      String? upfront,
    }) => DebtEntryDraft(
      kind: kind,
      side: side ?? kind.side ?? DebtSide.payable,
      person: person,
      amount: '1000.0000',
      date: '2026-11-23',
      categoryId: 'cat',
      accountId: 'acc',
      dueDate: '2026-12-23',
      description: 'Deneme',
      upfrontAmount: upfront,
      upfrontAccountId: upfront == null ? null : 'acc',
      installmentCount: installments,
      firstDueDate: installments == null ? null : '2026-12-23',
      carriedOver: carriedOver,
      clientRequestId: 'req',
    );
    const ayse = DebtPersonChoice(id: 'cp-ayse', name: 'Ayşe');

    test('kişili satış borçlandırmadır, peşin tutar aynı yazmada', () async {
      final repository = _Repository();
      final error = await DebtEntrySubmitter(repository).submit(
        draft(DebtEntryKind.sale, person: ayse, upfront: '400.0000'),
        asOfDate: '2026-11-23',
      );
      expect(error, isNull);
      final (target, body) = repository.created.single;
      expect(target, 'charge:cp-ayse');
      expect(body, containsPair('direction', 'receivable'));
      expect((body! as Map)['paidNow'], {
        'amount': '400.0000',
        'accountId': 'acc',
      });
    });

    test('borç para kişinin hesabına, avans tahsilattır', () async {
      final repository = _Repository();
      final submitter = DebtEntrySubmitter(repository);
      await submitter.submit(
        draft(DebtEntryKind.lend, person: ayse),
        asOfDate: '2026-11-23',
      );
      await submitter.submit(
        draft(DebtEntryKind.advance, person: ayse, side: DebtSide.payable),
        asOfDate: '2026-11-23',
      );
      expect(repository.created[0].$1, 'loan:cp-ayse');
      expect(repository.created[1].$1, 'payment:cp-ayse');
      expect(repository.created[1].$2, containsPair('direction', 'receivable'));
    });

    test(
      'taksitli ya da kişisiz kayıt ayrı borçtur; yeni kişi önce kurulur',
      () async {
        final repository = _Repository();
        final submitter = DebtEntrySubmitter(repository);
        await submitter.submit(
          draft(
            DebtEntryKind.borrow,
            person: const DebtPersonChoice(name: 'Banka'),
            installments: 12,
          ),
          asOfDate: '2026-11-23',
        );
        await submitter.submit(
          draft(DebtEntryKind.purchase),
          asOfDate: '2026-11-23',
        );
        expect(repository.created[0].$1, 'counterparty');
        final loan = repository.created[1].$2! as Map;
        expect(loan['counterpartyId'], 'cp-new');
        expect(loan['planKind'], 'installments');
        expect(loan['sourceType'], 'cash');
        expect(loan['installmentCount'], 12);
        final bill = repository.created[2].$2! as Map;
        expect(bill['counterpartyId'], isNull);
        expect(bill['planKind'], 'single');
        expect(bill['sourceType'], 'expense');
        // Sunucu toplam geri ödemeyi ya da taksit tutarını ister; taksit
        // tutarı yazılmadıysa toplam, tutarın kendisidir.
        expect(bill['totalRepayment'], bill['principal']);
        expect(bill['installmentAmount'], isNull);
        expect(loan['totalRepayment'], loan['principal']);
      },
    );

    test(
      'kişili ve uygulamadan önce: açılış bakiyesi, öbür taraf korunur',
      () async {
        final repository = _Repository();
        await DebtEntrySubmitter(repository).submit(
          draft(DebtEntryKind.purchase, person: ayse, carriedOver: true),
          asOfDate: '2026-11-23',
        );
        final (target, body) = repository.created.single;
        expect(target, 'opening:cp-ayse');
        expect(body, {
          'receivable': _person.openingReceivable,
          'payable': '1000.0000',
        });
      },
    );
  });

  group('Kredi formu', () {
    Future<void> pumpForm(
      WidgetTester tester, {
      List<DebtEntryDraft>? sent,
      List<Map<String, Object?>>? previews,
      bool scopeVisible = false,
    }) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          CreditEntryFormView(
            today: DateTime(2026, 11, 30),
            scopeVisible: scopeVisible,
            initialPerson: const DebtPersonChoice(
              id: 'cp-ziraat',
              name: 'Ziraat Bankası',
            ),
            initialAccountId: 'a1',
            onPreview: (query) async {
              previews?.add(query);
              return null;
            },
            onSubmit: (draft) async {
              sent?.add(draft);
              return null;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> fill(WidgetTester tester, String label, String value) =>
        tester.enterText(find.widgetWithText(TextFormField, label), value);

    // 12 × 2.400 = 28.800, çekilen 30.000'den az: istek gitmez, neden
    // söylenir (önceden genel "eksik veya hatalı alan" hatası çıkıyordu,
    // 30 Kasım 2026).
    testWidgets('taksitlerin toplamı çekilen tutardan az olamaz', (
      tester,
    ) async {
      final sent = <DebtEntryDraft>[];
      await pumpForm(tester, sent: sent);
      expect(find.text('Kredi çektim'), findsOneWidget);
      expect(find.text('Taksitli'), findsNothing);
      await tester.tap(find.text('İhtiyaç'));
      await fill(tester, 'Çekilen tutar', '30000');
      await fill(tester, 'Taksit tutarı (faiz dahil)', '2400');
      await fill(tester, 'Taksit sayısı', '12');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(sent, isEmpty);
      expect(
        find.textContaining('Taksitlerin toplamı aldığınız tutardan az'),
        findsOneWidget,
      );
    });

    // Tür adın ve kapsamın ön değerini verir: İhtiyaç ve Konut Şahsi,
    // İşletme İşletme; Taşıt'ta kullanıcı seçer (kullanıcı, 30 Kasım).
    testWidgets('tür adı ve kapsamı doldurur; taşıtta kapsam sorulur', (
      tester,
    ) async {
      await pumpForm(tester, scopeVisible: true);
      await tester.tap(find.text('Konut'));
      await tester.pumpAndSettle();
      expect(find.text('Konut kredisi'), findsOneWidget);
      expect(find.text('Şahsi'), findsOneWidget);

      await tester.tap(find.text('İşletme'));
      await tester.pumpAndSettle();
      expect(find.text('İşletme kredisi'), findsOneWidget);
      // Kutunun adı ve kapsam alanının değeri.
      expect(find.text('İşletme'), findsNWidgets(2));

      await tester.tap(find.text('Taşıt'));
      await tester.pumpAndSettle();
      expect(find.text('Taşıt kredisi'), findsOneWidget);
      expect(find.text('Şahsi'), findsNothing);

      // Kullanıcının yazdığı ad türle ezilmez.
      await fill(tester, 'Kredinin adı', 'Clio kredisi');
      await tester.tap(find.text('İhtiyaç'));
      await tester.pumpAndSettle();
      expect(find.text('Clio kredisi'), findsOneWidget);
      expect(find.text('Şahsi'), findsOneWidget);

      await fill(tester, 'Çekilen tutar', '30000');
      await fill(tester, 'Taksit tutarı (faiz dahil)', '2750');
      await fill(tester, 'Taksit sayısı', '12');
      await tester.pumpAndSettle();
      // Yazılınca etiket kısalır.
      expect(find.text('Taksit tutarı'), findsOneWidget);
      await tester.tap(find.text('Taşıt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Kapsamı seçin.'), findsOneWidget);
    });

    testWidgets(
      'kredi taslağı: işaret, ad, taksit ve ilk taksit bir ay sonra',
      (tester) async {
        final sent = <DebtEntryDraft>[];
        final previews = <Map<String, Object?>>[];
        await pumpForm(tester, sent: sent, previews: previews);
        await tester.tap(find.text('Taşıt'));
        await fill(tester, 'Çekilen tutar', '30000');
        await fill(tester, 'Taksit tutarı (faiz dahil)', '2750');
        await fill(tester, 'Taksit sayısı', '12');
        await tester.pumpAndSettle();
        // Önizleme çekilen tutarı da gönderir: hesaba geçen ve faiz ve
        // masraflar sunucudan gelir.
        expect(previews.last, containsPair('principal', '30000'));
        expect(previews.last, containsPair('firstDueDate', '2026-12-30'));
        await tester.tap(find.text('Kaydet'));
        await tester.pumpAndSettle();
        final draft = sent.single;
        expect(draft.isCredit, isTrue);
        expect(draft.side, DebtSide.payable);
        expect(draft.person?.id, 'cp-ziraat');
        expect(draft.description, 'Taşıt kredisi');
        expect(draft.amount, '30000');
        expect(draft.installmentAmount, '2750');
        expect(draft.installmentCount, 12);
        expect(draft.firstDueDate, '2026-12-30');
        expect(draft.accountId, 'a1');
        expect(draft.openingFee, isNull);
      },
    );

    testWidgets('banka alanı öbür alanlarla aynı boyda', (tester) async {
      await pumpForm(tester);
      final field = tester.getSize(
        find.ancestor(
          of: find.text('Ziraat Bankası'),
          matching: find.byType(InputDecorator),
        ),
      );
      final amount = tester.getSize(
        find.ancestor(
          of: find.text('Çekilen tutar'),
          matching: find.byType(InputDecorator),
        ),
      );
      expect(field.height, AppSizes.fieldHeight);
      expect(amount.height, AppSizes.fieldHeight);
    });
  });

  group('Kayıt formu (F1, §6.49)', () {
    Future<List<DebtEntryDraft>> pumpForm(
      WidgetTester tester,
      DebtEntryKind kind, {
      bool installments = false,
    }) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final sent = <DebtEntryDraft>[];
      await tester.pumpWidget(
        _host(
          DebtEntryFormView(
            kind: kind,
            today: DateTime(2026, 11, 30),
            personName: 'Ayşe Terzi',
            initialAmount: '6000.0000',
            initialAccountId: 'a1',
            initialCategoryId: 'c1',
            categoryOptions: const [AppCategoryOption(id: 'c1', name: 'Satış')],
            initialInstallments: installments,
            initialInstallmentCount: installments ? 5 : null,
            preview: installments
                ? const [
                    DebtPreviewInstallment(
                      sequence: 1,
                      dueDate: '2026-12-30',
                      amount: '1200.0000',
                    ),
                  ]
                : const [],
            onSubmit: (draft) async {
              sent.add(draft);
              return null;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      return sent;
    }

    // Soru kişinin altında; kişinin hesabında isteğe bağlı, taksitli ayrı
    // kayıtta zorunlu (A2/A3). Açıklama alanı yok.
    testWidgets('satışta soru taksitlide zorunlu, adı kaydın adı olur', (
      tester,
    ) async {
      await pumpForm(tester, DebtEntryKind.sale);
      expect(find.text('Ne sattınız? (isteğe bağlı)'), findsOneWidget);
      expect(find.text('Açıklama (isteğe bağlı)'), findsNothing);
    });

    testWidgets('taksitli satışta soru yazılmadan kaydedilmez', (tester) async {
      final sent = await pumpForm(
        tester,
        DebtEntryKind.sale,
        installments: true,
      );
      expect(find.text('Ne sattınız?'), findsOneWidget);
      // Taksitli seçiliyken başlık `Ne oldu?` panelinin adıdır.
      expect(find.text('Taksitli satış'), findsWidgets);
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(sent, isEmpty);
      expect(find.text('Ne sattığınızı yazın.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ne sattınız?'),
        'Mobilya takımı',
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(sent.single.description, 'Mobilya takımı');
      expect(sent.single.installmentCount, 5);
    });

    // Taksitli satış kişisiz yazılmaz (müşteriden taksitle alınacak para);
    // kişisiz kayıt yalnız alımda ve taksitli borç parada kalır.
    testWidgets('taksitli satışta kişi zorunlu', (tester) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final sent = <DebtEntryDraft>[];
      await tester.pumpWidget(
        _host(
          DebtEntryFormView(
            kind: DebtEntryKind.sale,
            today: DateTime(2026, 11, 30),
            initialAmount: '6000.0000',
            initialCategoryId: 'c1',
            categoryOptions: const [AppCategoryOption(id: 'c1', name: 'Satış')],
            initialInstallments: true,
            initialInstallmentCount: 5,
            initialDescription: 'Mobilya takımı',
            preview: const [
              DebtPreviewInstallment(
                sequence: 1,
                dueDate: '2026-12-30',
                amount: '1200.0000',
              ),
            ],
            onSubmit: (draft) async {
              sent.add(draft);
              return null;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kişi (isteğe bağlı)'), findsNothing);
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(sent, isEmpty);
      expect(find.text('Kişiyi seçin.'), findsOneWidget);
    });

    testWidgets('borç verdimde soru ve hesap etiketi', (tester) async {
      await pumpForm(tester, DebtEntryKind.lend);
      expect(find.text('Ne için? (isteğe bağlı)'), findsOneWidget);
      expect(find.text('Paranın çıktığı hesap'), findsWidgets);
    });
  });

  group('Kişi seçici', () {
    Future<List<T?>> open<T>(WidgetTester tester, Widget sheet) async {
      final results = <T?>[];
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await showModalBottomSheet<T>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => sheet,
                ),
              ),
              child: const Text('aç'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('aç'));
      await tester.pumpAndSettle();
      return results;
    }

    const garanti = DebtBookPerson(
      counterpartyId: 'cp-garanti',
      name: 'Garanti BBVA',
      owedToYou: '0.0000',
      owedByYou: '30000.0000',
    );
    const ayse = DebtBookPerson(
      counterpartyId: 'cp-ayse',
      name: 'Ayşe Terzi',
      owedToYou: '3650.0000',
      owedByYou: '0.0000',
    );

    // Pano 52 B1: üstte bankalarınız, altında bilinen bankalar; kişiler
    // yalnız aranınca. Katalogdaki banka İşletme kapsamlı yeni kişi olur.
    testWidgets('kredide bankalar önce, katalogdan seçilen kişi olur', (
      tester,
    ) async {
      final results = await open<DebtPersonChoice>(
        tester,
        const DebtPersonPickerSheet(
          people: [garanti, ayse],
          scopeVisible: true,
          defaultScope: TransactionScope.business,
          banks: true,
          creditPersonIds: {'cp-garanti'},
        ),
      );
      expect(find.text('Bankalarınız'), findsOneWidget);
      expect(find.text('Garanti BBVA'), findsOneWidget);
      expect(find.text('Açık kredi var'), findsOneWidget);
      expect(find.text('Diğer bankalar'), findsOneWidget);
      expect(find.text('Ayşe Terzi'), findsNothing);

      await tester.enterText(find.byType(TextField), 'ay');
      await tester.pumpAndSettle();
      expect(find.text('Kişiler'), findsOneWidget);
      expect(find.text('Ayşe Terzi'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'akb');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Akbank'));
      await tester.pumpAndSettle();
      final picked = results.single!;
      expect(picked.isNew, isTrue);
      expect(picked.name, 'Akbank');
      expect(picked.scope, TransactionScope.business);
    });

    // `Kimden?` (30 Kasım 2026): arama alanı; borcu olanlar tutarlarıyla
    // büyükten küçüğe, aranınca öbür kişiler de (fazla tahsilat kırpılmaz).
    testWidgets('kimden: borcu olanlar önce, aranınca öbür kişiler', (
      tester,
    ) async {
      const okan = DebtBookPerson(
        counterpartyId: 'cp-okan',
        name: 'Okan Kaya',
        owedToYou: '5000.0000',
        owedByYou: '0.0000',
      );
      const ayten = DebtBookPerson(
        counterpartyId: 'cp-ayten',
        name: 'Ayten Usta',
        owedToYou: '0.0000',
        owedByYou: '0.0000',
      );
      final results = await open<DebtBookPerson>(
        tester,
        const DebtPersonPickSheet(
          people: [ayse, okan, ayten],
          side: DebtSide.receivable,
          title: 'Kimden?',
        ),
      );
      expect(find.text('Size borcu olanlar'), findsOneWidget);
      final okanTop = tester.getTopLeft(find.text('Okan Kaya')).dy;
      final ayseTop = tester.getTopLeft(find.text('Ayşe Terzi')).dy;
      expect(okanTop, lessThan(ayseTop));
      expect(find.text('Ayten Usta'), findsNothing);

      await tester.enterText(find.byType(TextField), 'ay');
      await tester.pumpAndSettle();
      expect(find.text('Diğer kişiler'), findsOneWidget);
      await tester.tap(find.text('Ayten Usta'));
      await tester.pumpAndSettle();
      expect(results.single?.counterpartyId, 'cp-ayten');
    });

    // Y1 (pano 50): ad düzeltilebilir, kapsam iki seçenek kartı.
    testWidgets('yeni kişi: ad ve kapsam', (tester) async {
      final results = await open<DebtPersonChoice>(
        tester,
        const DebtPersonPickerSheet(
          people: [ayse],
          scopeVisible: true,
          defaultScope: TransactionScope.business,
        ),
      );
      await tester.enterText(find.byType(TextField), 'emre');
      await tester.pumpAndSettle();
      await tester.tap(find.text('“emre” kişisini ekle'));
      await tester.pumpAndSettle();
      expect(find.text('Yeni kişi'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Ad'),
        'Emre Yıldız',
      );
      await tester.tap(find.text('Şahsi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kişiyi ekle'));
      await tester.pumpAndSettle();
      final picked = results.single!;
      expect(picked.name, 'Emre Yıldız');
      expect(picked.scope, TransactionScope.personal);
    });
  });

  group('DebtRecordController', () {
    test('ödeme yere göre kurulur, iptal sayfayı kapatır', () async {
      final repository = _Repository();
      final record = DebtRecordController(
        repository,
        debtId: 'd-1',
        now: () => DateTime(2026, 11, 23),
      );
      await record.loadSources();
      await record.load();
      expect(record.record?.title, 'Konut kredisi');
      await record.pay(
        const DebtSettlement(
          side: DebtSide.payable,
          amount: '15000.0000',
          date: '2026-11-23',
          sourceId: 'card:c1',
          clientRequestId: 'req',
        ),
      );
      // Hesap adları eklenen kopya kaydın adını korur (`Kaydı düzenle`
      // alanı boş açılıyordu, 27 Kasım 2026).
      expect(record.record?.description, 'Konut kredisi');
      // Kredi işareti de kopyada kalır (sayfa `Borç aldım` yazıyordu, 30
      // Kasım 2026).
      expect(record.record?.isCredit, isTrue);
      final pay = repository.created.first;
      expect(pay.$1, 'pay:d-1');
      expect(pay.$2, containsPair('creditCardId', 'c1'));
      expect(pay.$2, containsPair('asOfDate', '2026-11-23'));
      expect(await record.cancel(), isNull);
      expect(record.cancelled, isTrue);
      record.dispose();
    });
  });

  group('DebtClosedPage', () {
    // `Kapananlar` seçili tarafın kayıtlarını gösterir; kayıt sayfası buradan
    // da açılır.
    testWidgets('yalnız seçili tarafı listeler ve kaydı açar', (tester) async {
      final opened = <String>[];
      await tester.pumpWidget(
        _host(
          DebtClosedPage(
            repository: _Repository(),
            side: DebtSide.payable,
            recordPage: (id, title) {
              opened.add(id);
              return const Scaffold(body: Text('kayıt sayfası'));
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Su faturası'), findsOneWidget);
      expect(find.text('Mobilya'), findsNothing);
      expect(find.text('Kapanan borçlar'), findsOneWidget);
      expect(find.text('20 Kasım'), findsOneWidget);

      await tester.tap(find.text('Su faturası'));
      await tester.pumpAndSettle();
      expect(opened, ['closed-payable']);
    });
  });

  group('DebtBookView', () {
    testWidgets('rayda taraf değişir; bölümler vadeye göre', (tester) async {
      await tester.pumpWidget(_host(DebtBookView(book: _book)));
      expect(find.text('Ayşe Terzi'), findsOneWidget);
      expect(find.text('Kaya Yapı'), findsOneWidget);
      expect(find.text('Gecikmesi olanlar'), findsOneWidget);
      expect(find.text('Vadesi gelmemiş'), findsOneWidget);
      expect(find.text('Toptancı Demir'), findsNothing);

      await tester.tap(find.text('Borcunuz'));
      await tester.pump();
      expect(find.text('Toptancı Demir'), findsOneWidget);
      expect(find.text('Ayşe Terzi'), findsNothing);
      expect(find.text('Vadesiz'), findsOneWidget);
    });

    testWidgets('süzgeçte Göster yalnız o bölümü bırakır', (tester) async {
      await tester.pumpWidget(_host(DebtBookView(book: _book)));
      await tester.tap(find.text('Filtrele'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vadesi gelmemiş').last);
      await tester.pump();
      await tester.tap(find.text('Sonuçları göster'));
      await tester.pumpAndSettle();
      expect(find.text('Ayşe Terzi'), findsNothing);
      expect(find.text('Kaya Yapı'), findsOneWidget);
    });

    testWidgets('arama kişileri ve kayıtları bulur', (tester) async {
      await tester.pumpWidget(_host(DebtBookView(book: _book)));
      await tester.enterText(find.byType(TextField), 'kira');
      await tester.pump();
      expect(find.text('Eski Kiracı'), findsOneWidget);
      expect(find.text('Ayşe Terzi'), findsNothing);
    });

    testWidgets('hiç kayıt yoksa ilk kullanım; + başlıkta çizilmez', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const DebtBookView(
            book: DebtBook(
              receivableTotal: '0.0000',
              payableTotal: '0.0000',
              items: [],
              people: [],
            ),
          ),
        ),
      );
      expect(find.text('Henüz borç ya da alacak yok'), findsOneWidget);
      expect(find.byTooltip('Borç veya alacak ekle'), findsNothing);
    });
  });

  group('DebtPeopleView', () {
    testWidgets('bakiyesi olanlar harf harf; aktif olmayanlar altta', (
      tester,
    ) async {
      await tester.pumpWidget(_host(DebtPeopleView(people: _book.people)));
      expect(find.text('Ayşe Terzi'), findsOneWidget);
      expect(find.text('Eski Kiracı'), findsNothing);
      expect(find.text('Aktif olmayan kişiler'), findsOneWidget);
      // İki yönlü kişide net ve yönü (sunucudan).
      expect(find.text('Borçlusunuz'), findsOneWidget);
      expect(find.text('Size borçlu'), findsOneWidget);
    });
  });

  // Faz 5 kapısı: 320–800 dp ve 1.0–2.0 yazı ölçeğinde taşma yok.
  for (final width in [320.0, 360.0, 412.0, 600.0, 800.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('taşma yok: $width dp, ${scale}x', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (final page in [
          DebtBookView(book: _book, scopeVisible: true),
          DebtPeopleView(people: _book.people, scopeVisible: true),
          const CounterpartyPageView(
            page: _person,
            movements: [],
            scopeVisible: true,
          ),
          DebtRecordView(record: _record, scopeVisible: true),
        ]) {
          await tester.pumpWidget(_host(page, scale: scale));
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: page.runtimeType.toString(),
          );
        }
      });
    }
  }
}

void _recordEditTests() {
  group('Kaydı düzenle', () {
    const invoice = DebtRecordData(
      id: 'd1',
      title: 'Su faturası',
      description: 'Su faturası',
      side: DebtSide.payable,
      remaining: '0.0000',
      planKind: 'single',
      installments: [],
      closings: [],
    );

    Future<(List<String?>, List<int>)> pump(
      WidgetTester tester,
      DebtRecordData record,
    ) async {
      final names = <String?>[];
      final plans = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: DebtRecordEditPage(
            record: record,
            today: DateTime(2026, 11, 27),
            preview: (count, first) async => throw const FormatException('yok'),
            onSave:
                ({
                  required planKind,
                  required firstDueDate,
                  required installmentCount,
                }) async {
                  plans.add(installmentCount);
                  return null;
                },
            onRename: (description) async {
              names.add(description);
              return null;
            },
            onCancelRecord: () async {},
          ),
        ),
      );
      return (names, plans);
    }

    testWidgets('yalnız değişen adı yazar, planı yeniden kurmaz', (
      tester,
    ) async {
      final (names, plans) = await pump(tester, invoice);
      await tester.enterText(find.byType(TextField), '  Su faturası Kasım ');
      await tester.tap(find.text('Değişiklikleri kaydet'));
      await tester.pumpAndSettle();

      expect(names, ['Su faturası Kasım']);
      expect(plans, isEmpty);
    });

    testWidgets('kişisiz kaydın adı boş kalamaz', (tester) async {
      final (names, _) = await pump(tester, invoice);
      await tester.enterText(find.byType(TextField), ' ');
      await tester.tap(find.text('Değişiklikleri kaydet'));
      await tester.pump();

      expect(names, isEmpty);
      expect(find.text('Kaydın adını yazın.'), findsOneWidget);
    });

    testWidgets('kişili kayıtta boş ad kişinin adına döner', (tester) async {
      final (names, _) = await pump(
        tester,
        const DebtRecordData(
          id: 'd2',
          title: 'Mobilya takımı',
          description: 'Mobilya takımı',
          side: DebtSide.receivable,
          remaining: '0.0000',
          planKind: 'installments',
          counterpartyId: 'p1',
          counterpartyName: 'Okan Kaya',
          installments: [],
          closings: [],
        ),
      );
      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.text('Değişiklikleri kaydet'));
      await tester.pumpAndSettle();

      expect(names, [null]);
    });
  });
}

Widget _host(Widget child, {double scale = 1.0}) => MaterialApp(
  theme: AppTheme.light(),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: Scaffold(body: child),
    ),
  ),
);

class _Repository implements DebtBookRepositoryContract {
  @override
  Future<void> createWriteOff(
    String counterpartyId,
    Map<String, Object?> body,
  ) async {}

  @override
  Future<Map<String, String>> loadRunningBalances(
    String counterpartyId,
  ) async => const {};

  @override
  Future<CounterpartyChargeStatus> loadChargeStatus(
    String chargeId, {
    required String asOfDate,
  }) async => const CounterpartyChargeStatus(
    amount: '0.0000',
    settled: '0.0000',
    open: '0.0000',
  );

  final calls = <({String asOf, TransactionScope? scope})>[];
  final movementCalls = <({PersonMovementFilter filter, int page})>[];
  final settled = <Map<String, Object?>>[];
  final discounts = <(String, Map<String, Object?>)>[];
  bool fail = false;
  String? refuse;

  @override
  Future<CounterpartyPageData> loadPerson(
    String counterpartyId, {
    required String asOfDate,
  }) async => _person;

  @override
  Future<ActivityPage> loadMovements(
    String counterpartyId, {
    required PersonMovementFilter filter,
    required DateTime today,
    int pageNumber = 1,
    int pageSize = 20,
  }) async {
    movementCalls.add((filter: filter, page: pageNumber));
    return ActivityPage.fromJson({
      'items': [
        for (var i = 0; i < (pageNumber == 1 ? 2 : 1); i++)
          {
            'activityId': 'a-$pageNumber-$i',
            'activityKind': i == 0
                ? 'counterparty-loan'
                : 'counterparty-charge',
            'effect': 'neutral',
            'sourceGroup': 'counterparty',
            'origin': 'manual',
            'status': 'realized',
            'activityDate': '2026-11-20',
            'amount': '100.0000',
            'currency': 'TRY',
            'title': 'Hasan',
            'canCancel': true,
            'supportsAttachments': false,
            'direction': 'receivable',
          },
      ],
      'pagination': {
        'pageNumber': pageNumber,
        'pageSize': pageSize,
        'totalCount': 3,
        'totalPages': 2,
        'hasPreviousPage': pageNumber > 1,
        'hasNextPage': pageNumber == 1,
      },
    });
  }

  @override
  Future<DebtSettleSources> loadSettleSources() async =>
      const DebtSettleSources(accounts: [], cards: [], posDefinitions: []);

  @override
  Future<void> settle(String counterpartyId, Map<String, Object?> body) async {
    if (refuse != null) throw ApiException.local(refuse!);
    settled.add(body);
  }

  @override
  Future<void> discountCharge(
    String chargeId,
    Map<String, Object?> body,
  ) async => discounts.add((chargeId, body));

  // Faz 7: yeni kayıt ve kayıt sayfası.
  final created = <(String, Object?)>[];

  @override
  Future<void> updateCounterparty(
    String counterpartyId, {
    required String name,
    required bool isActive,
    String? note,
    TransactionScope? scope,
  }) async {
    if (refuse != null) {
      throw ApiException(
        statusCode: 409,
        code: 'counterparties.in_use',
        message: refuse!,
      );
    }
    created.add((
      'update:$counterpartyId',
      {
        'name': name,
        'isActive': isActive,
        'note': note,
        'scope': scope?.apiValue,
      },
    ));
  }

  @override
  Future<void> deleteCounterparty(String counterpartyId) async {
    if (refuse != null) {
      throw ApiException(
        statusCode: 409,
        code: 'counterparties.in_use',
        message: refuse!,
      );
    }
    created.add(('delete:$counterpartyId', null));
  }

  @override
  Future<List<DebtClosedItem>> loadClosed() async => [
    for (final side in DebtSide.values)
      DebtClosedItem(
        id: 'closed-${side.apiValue}',
        side: side,
        title: side == DebtSide.payable ? 'Su faturası' : 'Mobilya',
        planKind: 'single',
        amount: '300.0000',
        closedOn: '2026-11-20',
      ),
  ];

  @override
  Future<String> createCounterparty(
    String name, {
    TransactionScope? scope,
    String? note,
  }) async {
    created.add((
      'counterparty',
      {'name': name, 'scope': scope?.apiValue, 'note': note},
    ));
    return 'cp-new';
  }

  @override
  Future<void> createCharge(String id, Map<String, Object?> body) async =>
      created.add(('charge:$id', body));

  @override
  Future<void> createLoan(String id, Map<String, Object?> body) async =>
      created.add(('loan:$id', body));

  @override
  Future<void> recordPayment(String id, Map<String, Object?> body) async =>
      created.add(('payment:$id', body));

  @override
  Future<void> setOpeningBalance(
    String id, {
    required String receivable,
    required String payable,
  }) async => created.add((
    'opening:$id',
    {'receivable': receivable, 'payable': payable},
  ));

  @override
  Future<String> createDebt(Map<String, Object?> body) async {
    created.add(('debt', body));
    return 'debt-new';
  }

  @override
  Future<DebtSchedulePreview> previewSchedule(
    Map<String, Object?> body,
  ) async => throw UnimplementedError();

  @override
  Future<DebtEntryOptions> loadEntryOptions() async =>
      throw UnimplementedError();

  @override
  Future<DebtRecordData> loadRecord(
    String debtId, {
    required String asOfDate,
  }) async => _record;

  @override
  Future<void> payRecord(String debtId, Map<String, Object?> body) async =>
      created.add(('pay:$debtId', body));

  @override
  Future<void> reverseRecordPayment(
    String debtId,
    String paymentId, {
    required String asOfDate,
  }) async => created.add(('reverse:$debtId', paymentId));

  @override
  Future<void> discountRecord(String debtId, Map<String, Object?> body) async =>
      created.add(('discount:$debtId', body));

  @override
  Future<void> changeRecordPlan(
    String debtId,
    Map<String, Object?> body,
  ) async => created.add(('plan:$debtId', body));

  @override
  Future<void> renameRecord(String debtId, Map<String, Object?> body) async =>
      created.add(('name:$debtId', body));

  @override
  Future<void> cancelRecord(String debtId, {required String asOfDate}) async =>
      created.add(('cancel:$debtId', null));

  @override
  Future<DebtBook> load({
    required String asOfDate,
    TransactionScope? scope,
  }) async {
    calls.add((asOf: asOfDate, scope: scope));
    if (fail) throw ApiException.network();
    return _book;
  }
}

const _json = <String, dynamic>{
  'receivableTotal': '7000.0000',
  'payableTotal': '500.0000',
  'receivableOverdue': '2000.0000',
  'payableOverdue': '500.0000',
  'closedReceivableCount': 2,
  'closedPayableCount': 0,
  'items': [
    {
      'kind': 'ledger',
      'id': 'cp-1',
      'direction': 'receivable',
      'section': 'overdue',
      'title': 'Ayşe Terzi',
      'remaining': '3500.0000',
      'overdue': '2000.0000',
      'nextDueDate': '2026-11-30',
      'nextDueAmount': '1500.0000',
      'hasClosings': false,
      'isCarriedOver': false,
      'startDate': null,
      'scope': 'business',
      'advanceAmount': '0.0000',
    },
    {
      'kind': 'debt',
      'id': 'd-1',
      'direction': 'receivable',
      'section': 'upcoming',
      'title': 'Gelinlik',
      'counterpartyId': 'cp-1',
      'counterpartyName': 'Ayşe Terzi',
      'planKind': 'installments',
      'remaining': '3000.0000',
      'overdue': '0.0000',
      'nextDueDate': '2026-12-15',
      'nextDueAmount': '500.0000',
      'hasClosings': true,
      'isCarriedOver': false,
      'startDate': '2026-09-01',
      'scope': 'business',
      'installmentCount': 9,
      'openInstallmentCount': 6,
    },
    {
      'kind': 'ledger',
      'id': 'cp-2',
      'direction': 'payable',
      'section': 'someday',
      'title': 'Toptancı',
      'remaining': '500.0000',
      'overdue': '500.0000',
      'nextDueAmount': '0.0000',
      'hasClosings': false,
      'isCarriedOver': false,
    },
  ],
  'people': [
    {
      'counterpartyId': 'cp-9',
      'name': 'Eski Kiracı',
      'owedToYou': '0.0000',
      'owedByYou': '0.0000',
      'ledgerOwedToYou': '0.0000',
      'ledgerOwedByYou': '0.0000',
      'openDebtCount': 0,
      'isActive': false,
      'scope': 'personal',
    },
  ],
};

const _book = DebtBook(
  receivableTotal: '9500.0000',
  payableTotal: '1245000.0000',
  receivableOverdue: '2000.0000',
  items: [
    DebtBookItem(
      isLedger: true,
      id: 'cp-ayse',
      side: DebtSide.receivable,
      section: DebtBookSection.overdue,
      title: 'Ayşe Terzi',
      remaining: '3500.0000',
      overdue: '2000.0000',
      nextDueDate: '2026-11-30',
      nextDueAmount: '1500.0000',
      scope: TransactionScope.business,
    ),
    DebtBookItem(
      isLedger: true,
      id: 'cp-kaya',
      side: DebtSide.receivable,
      section: DebtBookSection.dated,
      title: 'Kaya Yapı',
      remaining: '6000.0000',
      overdue: '0.0000',
      nextDueDate: '2026-12-18',
      nextDueAmount: '6000.0000',
      scope: TransactionScope.business,
    ),
    DebtBookItem(
      isLedger: true,
      id: 'cp-demir',
      side: DebtSide.payable,
      section: DebtBookSection.undated,
      title: 'Toptancı Demir',
      remaining: '1245000.0000',
      overdue: '0.0000',
      scope: TransactionScope.personal,
    ),
  ],
  people: [
    DebtBookPerson(
      counterpartyId: 'cp-ayse',
      name: 'Ayşe Terzi',
      owedToYou: '3500.0000',
      owedByYou: '0.0000',
      scope: TransactionScope.business,
    ),
    DebtBookPerson(
      counterpartyId: 'cp-eski',
      name: 'Eski Kiracı',
      owedToYou: '0.0000',
      owedByYou: '0.0000',
      isActive: false,
    ),
    DebtBookPerson(
      counterpartyId: 'cp-hasan',
      name: 'Hasan Bakkal Gıda Toptan ve Perakende Ticaret',
      owedToYou: '1250.0000',
      owedByYou: '1245000.0000',
      scope: TransactionScope.business,
      netAmount: '1243750.0000',
      netSide: DebtSide.payable,
      openSales: 1,
      openPurchases: 1,
    ),
  ],
  closedReceivableCount: 1,
);

const _person = CounterpartyPageData(
  id: 'cp-hasan',
  name: 'Hasan Bakkal Gıda Toptan ve Perakende Ticaret',
  scope: TransactionScope.business,
  owedToYou: '1250.0000',
  owedByYou: '1245000.0000',
  overdueReceivable: '1250.0000',
  nextPayableDueDate: '2026-12-05',
  nextPayableDueAmount: '400.0000',
  collect: DebtShortcuts(full: '1250.0000', overdue: '1250.0000'),
  pay: DebtShortcuts(full: '1245000.0000', overdue: '0.0000'),
);

final _record = DebtRecordData(
  id: 'd-1',
  title: 'Konut kredisi',
  description: 'Konut kredisi',
  side: DebtSide.payable,
  remaining: '1245000.0000',
  planKind: 'installments',
  counterpartyName: 'Ziraat Bankası Anonim Şirketi',
  scope: TransactionScope.personal,
  isInterestBearing: true,
  isCredit: true,
  remainingPrincipal: '1012400.0000',
  installments: [
    for (var i = 1; i <= 5; i++)
      DebtRecordInstallment(
        sequence: i,
        amount: '15000.0000',
        dueDate: '2026-${(i + 7).toString().padLeft(2, '0')}-02',
        status: i < 3 ? 'paid' : (i == 3 ? 'overdue' : 'upcoming'),
        openAmount: i < 3 ? '0.0000' : '15000.0000',
        paidAmount: i < 3 ? '15000.0000' : '0.0000',
      ),
  ],
  closings: const [],
);
