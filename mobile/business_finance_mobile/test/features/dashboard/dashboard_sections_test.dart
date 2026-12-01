import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:business_finance_mobile/core/theme/app_finance_icons.dart';
import 'package:business_finance_mobile/core/theme/app_finance_colors.dart';
import 'package:business_finance_mobile/core/theme/app_theme.dart';
import 'package:business_finance_mobile/core/widgets/app_donut_chart.dart';
import 'package:business_finance_mobile/features/activities/data/activity_models.dart';
import 'package:business_finance_mobile/features/activities/data/activity_repository.dart';
import 'package:business_finance_mobile/features/activities/data/planned_activity_models.dart';
import 'package:business_finance_mobile/features/dashboard/data/dashboard_models.dart';
import 'package:business_finance_mobile/features/dashboard/data/dashboard_repository.dart';
import 'package:business_finance_mobile/features/dashboard/presentation/dashboard_page.dart';
import 'package:business_finance_mobile/features/dashboard/presentation/dashboard_sections.dart';
import 'package:business_finance_mobile/features/dashboard/presentation/dashboard_view_model.dart';
import 'package:business_finance_mobile/features/planning/data/planning_models.dart';
import 'package:provider/provider.dart';

import '../../helpers/accessibility.dart';
import 'package:business_finance_mobile/core/models/transaction_scope.dart';

void main() {
  for (final count in [1, 3, 4, 6]) {
    testWidgets('koyu temada $count bütçe ve yuvarlanmış yüzde 100', (
      tester,
    ) async {
      final items = List.generate(
        count,
        (i) => BudgetVarianceItem(
          categoryName: 'Kategori $i',
          canonicalName: 'test',
          limit: '100.0000',
          spent: i == 0 ? '100.0100' : '99.9900',
          remaining: i == 0 ? '-0.0100' : '0.0100',
          isExceeded: i == 0,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: SizedBox(
              width: 330,
              child: DashboardBudgetRings(
                items: items,
                currency: 'TRY',
                onOpen: () {},
              ),
            ),
          ),
        ),
      );
      final visible = count == 3
          ? 2
          : count > 4
          ? 4
          : count;
      expect(find.text('%100'), findsNWidgets(visible));
      expect(find.text('Aşım'), findsOneWidget);
      expect(find.text('Kalan'), findsNWidgets(visible - 1));
      expect(tester.takeException(), isNull);
    });
  }
  group('hesap ve kategori ikonları', () {
    test('nakit ile banka hesabı farklı ikon alır', () {
      final cash = AppFinanceIcons.forAccountType('cash');
      final bank = AppFinanceIcons.forAccountType('bank');

      expect(cash, isNot(bank));
    });

    test('bilinmeyen hesap türü satırı ikonsuz bırakmaz', () {
      // Sunucu ileride yeni bir tür eklerse ekran çökmemeli.
      expect(AppFinanceIcons.forAccountType('crypto'), isNotNull);
      expect(AppFinanceIcons.forAccountType(null), isNotNull);
    });

    test('varsayılan kategoriler birbirinden ayırt edilir', () {
      final icons = {
        for (final name in [
          'salary',
          'groceries',
          'housing',
          'transport',
          'bills',
          'health',
          'entertainment',
        ])
          name: AppFinanceIcons.forCategory(name),
      };

      // Sekiz kategori tek bir pasta dilimi ikonunu paylaşırsa göz satır
      // ayırt edemez; ikon ancak ayırt ediyorsa bilgi taşır.
      expect(icons.values.toSet(), hasLength(icons.length));
    });

    test('eşleme kanonik ad üzerinden yapılır, çeviri üzerinden değil', () {
      // Etiket çevirisi değişince ikonun düşmemesi gerekir.
      expect(
        AppFinanceIcons.forCategory('groceries', displayName: 'Kahvaltılık'),
        AppFinanceIcons.forCategory('groceries'),
      );
    });

    test('kullanıcının kendi kategorisi anahtar kelimeden ikon alır', () {
      final bill = AppFinanceIcons.forCategory('Elektrik faturası');
      final fallback = AppFinanceIcons.forCategory('Zzz bilinmeyen');

      expect(bill, isNot(fallback));
      expect(fallback, isNotNull);
    });
  });

  group('özet bölümleri', () {
    testWidgets('gelişmiş rapor gelince varlık ve bütçe bölümleri açılır', (
      tester,
    ) async {
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('Varlık durumu'), findsOneWidget);
      expect(find.text('Net varlık'), findsOneWidget);
      expect(find.text('Bütçeler'), findsOneWidget);
      // `Bu ay nasıl bölündü` ve `Son 6 ay` geçici olarak kapalı: iki grafik
      // de biçim kararını bekliyor. Kapalı olmaları da bir karardır ve
      // sessizce geri açılmamalı.
      expect(find.text('Bu ay nasıl bölündü'), findsNothing);
      expect(find.text('Son 6 ay'), findsNothing);
    });

    testWidgets('bütçe kartı aşımdan önce de uyarır', (tester) async {
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      // Halkalar en doludan boşa sıralı; eşiğe dayanmış bütçe yüzdesiyle
      // görünür, "limit içinde" diye kaybolmaz.
      expect(find.text('%120'), findsOneWidget);
      expect(find.text('%90'), findsOneWidget);
      expect(find.text('₺20,00'), findsOneWidget);
      // Başlık üç bütçeyi sayar, kartta en dolu ikisi görünür.
      expect(find.text('3 bütçe'), findsOneWidget);
      expect(find.text('%30'), findsNothing);
    });

    testWidgets('yaklaşanlar bölümü en yakın üç kalemi vadesiyle yazar', (
      tester,
    ) async {
      // Aynı istek gecikmişler için zaten yapılıyordu; vadesi gelmemiş
      // kayıtlar süzülüp atılıyordu. Ekranın "önümde ne var" sorusunu
      // yanıtlayan yarısı indirilip çöpe atılan bu listeydi.
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        activityRepository: _PlannedSource([
          _planned(id: 'a', timing: 'upcoming', dueDate: '2026-08-14'),
          _planned(id: 'b', timing: 'today', dueDate: '2026-08-09'),
          _planned(id: 'c', timing: 'upcoming', dueDate: '2026-08-12'),
          _planned(id: 'd', timing: 'upcoming', dueDate: '2026-08-15'),
        ]),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('Yaklaşanlar'), findsOneWidget);
      expect(find.text('9–15 Ağu'), findsOneWidget);
      // Zaman çizelgesi tarih sırasıyla en fazla dört vade gösterir.
      expect(viewModel.upcoming.map((item) => item.plannedActivityId), [
        'b',
        'c',
        'a',
        'd',
      ]);
      // Alt satırda gün yalnız bugün ve yarın için yazılır; diğer
      // günlerin tarihi soldaki sütundadır.
      expect(find.textContaining('Bugün · '), findsOneWidget);
      expect(find.textContaining('gün sonra'), findsNothing);
      // Alt toplam sunucudan gelir; bu sahte kaynak göndermiyor ve istemci
      // satırları toplamaz.
      expect(find.text('7 günde çıkacak'), findsNothing);
    });

    testWidgets(
      'dört satırlık önizleme tüm haftanın tutarını ve ödeme adedini taşır',
      (tester) async {
        final vm = DashboardViewModel(
          _Source(_report(), advanced: _advanced()),
          activityRepository: _PlannedSource(
            [
              for (var i = 0; i < 6; i++)
                _planned(
                  id: 'kalem-$i',
                  timing: 'upcoming',
                  dueDate: '2026-08-${10 + i}',
                ),
            ],
            paymentCount: 5,
            unknownCount: 1,
            total: '7500.0000',
          ),
          now: () => DateTime(2026, 8, 9),
        );
        await vm.load();
        await _pump(tester, vm, height: 3000);
        expect(vm.upcoming, hasLength(4));
        expect(find.text('Sıradaki 4 vade'), findsOneWidget);
        expect(
          find.textContaining('7 günde ödenecek · 5 ödeme'),
          findsOneWidget,
        );
        expect(
          find.textContaining('1 ödemenin tutarı belli değil'),
          findsOneWidget,
        );
        expect(find.text('₺7.500,00'), findsOneWidget);
      },
    );

    testWidgets('bütün ödemeler satırlarda görünüyorsa ödeme adedi yazılmaz', (
      tester,
    ) async {
      final vm = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        activityRepository: _PlannedSource(
          [
            _planned(id: 'a', timing: 'upcoming', dueDate: '2026-08-11'),
            _planned(id: 'b', timing: 'upcoming', dueDate: '2026-08-11'),
          ],
          paymentCount: 2,
          total: '1200.0000',
        ),
        now: () => DateTime(2026, 8, 9),
      );
      await vm.load();
      await _pump(tester, vm, height: 3000);
      expect(find.text('7 günde ödenecek'), findsOneWidget);
      expect(find.textContaining('2 ödeme'), findsNothing);
      // Gün, günün ilk kaydında bir kez yazılır (24 Kasım 2026, F).
      expect(find.text('11'), findsOneWidget);
    });

    testWidgets(
      'kategori kartı en büyük pay yerine önceki aya göre farkı yazar',
      (tester) async {
        final vm = DashboardViewModel(
          _Source(
            _report(
              expenseComparison: {
                'previousExpense': '250.0000',
                'change': '150.0000',
                'throughToday': true,
              },
            ),
            advanced: _advanced(),
          ),
          now: () => DateTime(2026, 8, 9),
        );
        await vm.load();
        await _pump(tester, vm, height: 3000);
        expect(find.text('Geçen ayın aynı gününe göre'), findsOneWidget);
        expect(find.text('₺150,00 fazla'), findsOneWidget);
        expect(find.text('En büyük pay'), findsNothing);
      },
    );

    testWidgets('yaklaşan yokken bölüm gizlenmez, iyi haberi yazar', (
      tester,
    ) async {
      // Gecikmiş bandı bir istisnadır, yokken çizilmemesi doğru. Yaklaşanlar
      // ise sabit bir bölüm: gizlenirse sayfa düzeni her hafta değişir ve
      // kullanıcı böyle bir bölümün varlığını hiç öğrenemez. "Ödeme yok"
      // kendi başına iyi haberdir; boşluk aynı şeyi söylemez.
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        activityRepository: _PlannedSource([
          _planned(id: 'a', timing: 'overdue', dueDate: '2026-07-15'),
        ]),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('Yaklaşanlar'), findsOneWidget);
      expect(find.text('Bu hafta ödeme yok.'), findsOneWidget);
    });

    testWidgets('gecikmiş ödeme üst şeritte bir kez görünür', (tester) async {
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        activityRepository: _PlannedSource([
          _planned(id: 'a', timing: 'overdue', dueDate: '2026-07-15'),
          _planned(id: 'b', timing: 'upcoming', dueDate: '2026-08-12'),
        ], overdueTotal: '41280.0000'),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      // Toplam sunucudan gelir; geciken toplamı "7 günde çıkacak"a girmez.
      expect(find.text('₺41.280,00'), findsNothing);
      expect(find.text('1 gecikmiş ödeme'), findsOneWidget);
    });

    testWidgets('tutarı belli olmayan kalem cümleyle yazılır', (tester) async {
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        activityRepository: _PlannedSource([
          PlannedActivity.fromJson({
            'plannedActivityId': 'kdv',
            'plannedKind': 'recurring-occurrence',
            'effect': 'expense',
            'timing': 'upcoming',
            'readiness': 'ready',
            'attentionCode': null,
            'actionKind': 'realize',
            'dueDate': '2026-08-12',
            'amount': null,
            'currency': 'TRY',
            'title': 'KDV',
            'isProjected': true,
            'isPaymentObligation': true,
            'taxKind': 'vat-return',
          }),
        ]),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('Tutar ödemede girilecek'), findsOneWidget);
    });

    testWidgets('yaklaşan tutarı gider kırmızısında yazılır', (tester) async {
      // Bölümün bütün söylediği şey bunların ödenecek olması; rengi kısmak
      // uyarıyı kısar. Bir ara nötr bırakılmıştı, geri alındı.
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        activityRepository: _PlannedSource([
          _planned(
            id: 'a',
            timing: 'upcoming',
            dueDate: '2026-08-12',
            amount: '777.0000',
          ),
        ]),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      final expense = AppTheme.light().extension<AppFinanceColors>()!.expense;
      final amount = tester.widget<Text>(find.text('₺777,00'));
      expect(amount.style?.color, expense);
    });

    testWidgets('varlık kartı net varlığın dört terimini de gösterir', (
      tester,
    ) async {
      // Sunucu net varlığı `likit − kart borcu + alacak − borç` ile
      // hesaplıyor. Kart uzun süre ilk ikisini gösteriyordu; açık borcu ya da
      // alacağı olan kullanıcıda alttaki döküm üstteki toplamı açıklamıyordu.
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('₺2.370,00'), findsOneWidget); // net varlık
      expect(find.text('₺2.400,00'), findsOneWidget); // likit varlık
      expect(find.text('₺250,00'), findsOneWidget); // kart borcu
      expect(find.text('Alacaklar'), findsOneWidget);
      expect(find.text('₺340,00'), findsOneWidget);
      expect(find.text('Borç'), findsOneWidget);
      expect(find.text('₺120,00'), findsOneWidget);
    });

    testWidgets('alacak ve borç sıfırken satırları çizilmez', (tester) async {
      // Borcu olmayan kullanıcı için kart eskisi gibi kalmalı; sıfır yazan
      // iki satır boş yer kaplar ve olmayan bir yükümlülüğü varmış gibi
      // gösterir.
      final viewModel = DashboardViewModel(
        _Source(
          _report(),
          advanced: _advanced(receivableDebt: '0.0000', payableDebt: '0.0000'),
        ),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('Kasa ve banka'), findsOneWidget);
      expect(find.text('Alacaklar'), findsNothing);
      expect(find.text('Borç'), findsNothing);
    });

    testWidgets('yoldaki para likit varlıktan ayrı bir satırda duruyor', (
      tester,
    ) async {
      // POS'tan geçen para kullanıcının parasıdır ama bugün harcanamaz
      // (ADR 0015). Likit varlığa katılsaydı kullanıcı bankaya ulaşmamış
      // parayı harcanabilir sanırdı; hiç gösterilmeseydi net varlık likit
      // varlıktan büyük çıkar ve aradaki fark açıklamasız kalırdı.
      final viewModel = DashboardViewModel(
        _Source(
          _report(),
          advanced: _advanced(
            receivableDebt: '0.0000',
            payableDebt: '0.0000',
            moneyInTransit: '490.0000',
            netWorth: '2640.0000',
          ),
        ),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('POS yatışları'), findsOneWidget);
      // İki kaynağı da (POS satışı, kartla tahsil) kapsayan söz.
      expect(find.text('Geciken yatış var'), findsNothing);
      // Kartın kelimesi ADR 0015'in kelimesidir: `bloke` bankacılık jargonu.
      expect(find.textContaining('Bloke'), findsNothing);
    });

    testWidgets('yoldaki paranın günü gelmemişse yalnız gün yazar', (
      tester,
    ) async {
      final viewModel = DashboardViewModel(
        _Source(
          _report(),
          advanced: _advanced(
            moneyInTransit: '490.0000',
            nextTransitDate: '2026-08-12',
          ),
        ),
        now: () => DateTime(2026, 8, 12, 18),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      // Beklenen gün bugünse gecikmiş değildir.
      expect(find.text('Geciken yatış var'), findsNothing);
      expect(find.textContaining('Gecikti'), findsNothing);
    });

    testWidgets('günü geçmiş yoldaki para günüyle birlikte "Gecikti" der', (
      tester,
    ) async {
      // Gün her zaman yazılır; geçtiğini söz ve ikon söyler, yalnız renk
      // değil (kullanıcı kararı, 5 Ekim 2026).
      final viewModel = DashboardViewModel(
        _Source(
          _report(),
          advanced: _advanced(
            moneyInTransit: '490.0000',
            nextTransitDate: '2026-08-07',
          ),
        ),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('Geciken yatış var'), findsOneWidget);
    });

    testWidgets('yolda para yokken satır hiç çizilmiyor', (tester) async {
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('Kasa ve banka'), findsOneWidget);
      expect(find.text('POS yatışları'), findsNothing);
    });

    test('net varlık yoldaki parayı içerir, likit varlık içermez', () {
      // İki sayı aynı soruya cevap vermiyor: likit varlık "bugün ne
      // harcayabilirim", net varlık "neyim var". Farkları tam olarak yoldaki
      // tutar kadar olmalı — bu kapı sözleşmenin o vaadini tutuyor.
      final report = _advanced(
        receivableDebt: '0.0000',
        payableDebt: '0.0000',
        moneyInTransit: '490.0000',
        netWorth: '2640.0000',
      );
      double value(String amount) => double.parse(amount);

      expect(
        value(report.netWorth) - value(report.liquidAssets),
        value(report.moneyInTransit) - value(report.creditCardDebt),
      );
      expect(
        value(report.liquidAssets) +
            value(report.moneyInTransit) -
            value(report.creditCardDebt) +
            value(report.receivableDebt) -
            value(report.payableDebt),
        value(report.netWorth),
      );
    });

    test('net varlık, kartta gösterilen dört kalemin toplamıdır', () {
      // Toplam sunucuda hesaplanıyor, istemcide değil. Ama ikisi birbirini
      // tutmak **zorunda**: kart dört kalemi gösterip beşinci bir şey
      // saklıyorsa kullanıcı toplamı doğrulayamaz ve "faiz burada mı" gibi
      // sorular doğar. Bu kapı sözleşmenin o vaadini tutuyor.
      final report = _advanced();
      double value(String amount) => double.parse(amount);

      expect(
        value(report.liquidAssets) -
            value(report.creditCardDebt) +
            value(report.receivableDebt) -
            value(report.payableDebt),
        value(report.netWorth),
      );
    });

    testWidgets('varlık kartında renk yönü söyler', (tester) async {
      // Kart borcu kırmızı: birikmiş `CreditCardCharge`'lardır ve her biri
      // gider olarak yazılmıştır, yani kırmızı burada gerçekten gideri
      // gösterir. Borç ve alacak ise **simetrik** ve ikisi de mavi: taksit
      // ödemesi gider yazmaz, tahsilat gelir yazmaz — ikisi de saf bakiye
      // hareketidir.
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      final colors = AppTheme.light().extension<AppFinanceColors>()!;
      expect(
        tester.widget<Text>(find.text('₺250,00')).style?.color, // kart borcu
        AppTheme.light().colorScheme.onSurface,
      );
      // Tasarım kararı (Claude Design teslimi, 27 Eylül 2026): borçlar
      // tarafının bütün kalemleri gider kırmızısıyla çizilir; alacak varlık
      // tarafında nötr mavi kalır.
      expect(
        tester.widget<Text>(find.text('₺120,00')).style?.color, // borç
        AppTheme.light().colorScheme.onSurface,
      );
      expect(
        tester.widget<Text>(find.text('₺340,00')).style?.color, // alacak
        isNot(colors.income),
      );
      // Sayının faizi içerip içermediği ekrandan okunabilmeli.
      expect(find.text('Faiz hariç'), findsNWidgets(2));
    });

    testWidgets('fazla ödenmiş kart varlık kartında alacak olarak durur', (
      tester,
    ) async {
      // Aşama 06 Grup 5: kart borcu negatif olabilir. "Kart borcu −₺500,00,
      // net varlığı düşürür" satırı iki kez yanlış olurdu; satır hem adını
      // hem yönünü değiştiriyor.
      final viewModel = DashboardViewModel(
        _Source(
          _report(),
          advanced: _advanced(
            // Ekranın başka yerindeki tutarlarla çakışmayan bir değer:
            // `500.0000` başka bir kutuda da görünüyor ve `find.text` iki
            // eşleşme buluyordu. Net varlık: 2400 + 560 + 340 - 120.
            creditCardDebt: '-560.0000',
            netWorth: '3180.0000',
          ),
        ),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.text('Kartta fazla ödeme'), findsOneWidget);
      expect(find.text('Kart borcu'), findsNothing);
      // Rol yalnız ekran okuyucuya söyleniyor; renk bir konuşma kanalı değil.
      expect(
        find.bySemanticsLabel(
          RegExp('Kartta fazla ödeme: .*, net varlığa eklenir'),
        ),
        findsOneWidget,
      );

      // Yeni kartta tutar metin rengindedir, yönü simge gösterir.
      expect(
        tester.widget<Text>(find.text('₺560,00')).style?.color,
        AppTheme.light().colorScheme.onSurface,
      );
    });

    testWidgets('alacak gelir yeşiline boyanmaz', (tester) async {
      // Alacak gelir değil, bir varlık kalemidir. Yeşile boyanırsa hem
      // "yeşil yalnız gelirdir" kuralı kırılır hem de tahsil edilmemiş bir
      // para kazanılmış gibi okunur. Likit varlık gibi nötr kalmalı.
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      final income = AppTheme.light().extension<AppFinanceColors>()!.income;
      final receivable = tester.widget<Text>(find.text('₺340,00'));
      expect(receivable.style?.color, isNot(income));
    });

    testWidgets('kategori efsanesinde tutar tek satırda kalır', (tester) async {
      // Gerçek hata buydu: tutar `Flexible` içindeydi, yani genişliği satırın
      // boş alanının yarısıyla sınırlıydı, ve `titleSmall`'ın kalın (w600)
      // rakamları o kutuya sığmayınca **alt satıra sarıyordu**. Halkanın
      // yanındaki efsane sütunu zaten dar; orada birkaç piksel fark satırı
      // ikiye bölmeye yetiyor.
      //
      // Kapı tutarın yüksekliğini aynı satırdaki kategori adıyla
      // karşılaştırıyor: ikisi de tek satırsa yükseklikleri aynı kademede
      // kalır, tutar sarsa iki katına çıkar. Kutunun sağ kenarına bakmak bu
      // hatayı **yakalamıyor** — sarma sırasında kutu aynı yerde durur.
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      // `Faturalar` yalnız efsanede var; `Market Alışverişi` bütçe
      // bölümünde de geçtiği için ölçüm oraya kaymasın.
      final amountHeight = tester.getSize(find.text('₺100,00')).height;
      final nameHeight = tester.getSize(find.text('Faturalar')).height;

      expect(
        amountHeight,
        lessThan(nameHeight * 1.5),
        reason:
            'Tutar $amountHeight px, kategori adı $nameHeight px: '
            'tutar alt satıra sarmış.',
      );
    });

    testWidgets('bütçe durumu aşım tutarını ve aşmayanların sayısını yazar', (
      tester,
    ) async {
      // Önceden yalnız aşan kategorinin adı yazılıyordu: 5 TL ile 500 TL
      // aşım aynı görünüyor, aşmayan bütçeler ise ekrandan tamamen
      // kayboluyordu. İkisi de bu kapının konusu.
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      // Aşım tutarı sunucunun negatif `remaining`'idir; işaretsiz ve
      // "Aşım" etiketiyle yazılır.
      expect(find.text('Aşım'), findsOneWidget);
      expect(find.text('₺50,00'), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('limit aşıldı')), findsOneWidget);
    });

    testWidgets('ekran önce bu ayı, sonra şu anki durumu gösterir', (
      tester,
    ) async {
      // Sıra bir tercih değil, ekranın iddiası: akış bölümleri (kategori,
      // bütçe) durum bölümlerinden (varlık, hesap) önce gelir. Önceden
      // varlık durumu ikisinin arasındaydı ve okuma akıştan duruma, oradan
      // tekrar akışa atlıyordu.
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      double topOf(String title) => tester.getTopLeft(find.text(title)).dy;

      expect(topOf('Kategori giderleri'), lessThan(topOf('Bütçeler')));
      expect(topOf('Bütçeler'), lessThan(topOf('Varlık durumu')));
      expect(topOf('Varlık durumu'), lessThan(topOf('Hesap bakiyeleri')));
    });

    testWidgets('gelişmiş rapor düşerse ay özeti yine gösterilir', (
      tester,
    ) async {
      // İkincil okumanın hatası kullanıcıyı bütün ekrandan etmemeli.
      final viewModel = DashboardViewModel(
        _Source(_report()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel);

      expect(find.text('Bu ayın neti'), findsOneWidget);
      expect(find.text('Varlık durumu'), findsNothing);
      expect(viewModel.error, isNull);
    });

    testWidgets('kategori dağılımı halka ve ikonlu efsaneyle çizilir', (
      tester,
    ) async {
      // Önce her kategori bir pay çubuğuydu. Çubuk oranı doğru okutur ama
      // "bu ayın parası nasıl bölündü" sorusunu tek bakışta yanıtlamaz.
      final viewModel = DashboardViewModel(
        _Source(_report()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();
      await _pump(tester, viewModel);

      expect(find.byType(AppDonutChart), findsOneWidget);
      // Efsane satırları: ad ve tutar okunur, renk tek başına anlam taşımaz.
      expect(find.text('Market Alışverişi'), findsOneWidget);
      expect(find.text('Faturalar'), findsOneWidget);
      expect(find.text('Diğer'), findsOneWidget);
      expect(find.text('₺300,00'), findsOneWidget);
      expect(find.text('₺50,00'), findsOneWidget);
    });

    testWidgets('"Diğer" satırı kategori ikonu taşımaz', (tester) async {
      // O satır bir kategori değil; kategori ikonu vermek onu adı olan bir
      // kategori gibi gösterirdi.
      final viewModel = DashboardViewModel(
        _Source(_report()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();
      await _pump(tester, viewModel);

      expect(find.byIcon(Icons.more_horiz), findsOneWidget);
    });

    testWidgets('hesap bakiyeleri türe göre gruplanır, pasif hesap çizilmez', (
      tester,
    ) async {
      final viewModel = DashboardViewModel(
        _Source(
          _report(
            accounts: [
              _account('Vadesiz', 'bank', '1200.0000'),
              _account('Cüzdan', 'cash', '50.0000'),
              _account('Dükkan kasası', 'cash', '900.0000'),
              _account('Eski banka', 'bank', '20000.0000', active: false),
            ],
          ),
        ),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      // Grup satırı türü yazar; eski alt yazı (`Banka hesabı`) kalktı.
      expect(find.text('Nakit'), findsOneWidget);
      expect(find.text('Banka'), findsOneWidget);
      expect(find.text('Banka hesabı'), findsNothing);
      expect(find.text('Eski banka'), findsNothing);
      // Grup içinde bakiye büyükten küçüğe.
      expect(
        tester.getTopLeft(find.text('Dükkan kasası')).dy,
        lessThan(tester.getTopLeft(find.text('Cüzdan')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Cüzdan')).dy,
        lessThan(tester.getTopLeft(find.text('Banka')).dy),
      );
    });

    testWidgets('hero kart önceki dönemle karşılaştırır', (tester) async {
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, height: 3000);

      expect(find.textContaining('Geçen aya göre'), findsOneWidget);
    });

    testWidgets('zenginleştirilmiş özet erişilebilirlik kapısını geçer', (
      tester,
    ) async {
      final viewModel = DashboardViewModel(
        _Source(_report(), advanced: _advanced()),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await pumpAtLargestTextScale(
        tester,
        MaterialApp(
          theme: AppTheme.light(),
          home: ChangeNotifierProvider.value(
            value: viewModel,
            child: const DashboardPage(),
          ),
        ),
        surfaceSize: const Size(400, 6000),
      );

      expectNoOverflow(tester);
      await expectMeetsAccessibility(tester);
    });
  });

  group('gecikmiş ödeme uyarısı', () {
    test('yalnız vadesi geçmiş yükümlülükler sayılır', () {
      // Tekrarlanan gelir ve tahsil edilecek alacak da planlanan hareketlerdir
      // ama borç değildir; uyarı bandına girmemeleri gerekir. Ayrımı sunucu
      // `isPaymentObligation` ile bildiriyor.
      final viewModel = DashboardViewModel(
        _Source(_report()),
        activityRepository: _PlannedSource([
          _planned(
            id: 'gecikmis-fatura',
            timing: 'overdue',
            kind: 'payable-obligation',
            action: 'pay-obligation',
          ),
          _planned(id: 'bugun', timing: 'today'),
          _planned(id: 'yaklasan', timing: 'upcoming'),
          _planned(
            id: 'gecikmis-alacak',
            timing: 'overdue',
            isPaymentObligation: false,
          ),
        ]),
        now: () => DateTime(2026, 8, 9),
      );

      return viewModel.load().then((_) {
        expect(viewModel.overdue.map((item) => item.plannedActivityId), [
          'gecikmis-fatura',
        ]);
      });
    });

    test('planlanan okuma düşerse ay özeti ayakta kalır', () async {
      // Uyarı ikincil bir okuma; hatası kullanıcıyı bütün ekrandan etmemeli.
      final viewModel = DashboardViewModel(
        _Source(_report()),
        activityRepository: _PlannedSource.failing(),
        now: () => DateTime(2026, 8, 9),
      );

      await viewModel.load();

      expect(viewModel.overdue, isEmpty);
      expect(viewModel.report, isNotNull);
      expect(viewModel.error, isNull);
    });

    testWidgets('bant sayıyı ve en eski vadeyi gösterir', (tester) async {
      final viewModel = DashboardViewModel(
        _Source(_report()),
        activityRepository: _PlannedSource([
          _planned(id: 'a', timing: 'overdue', dueDate: '2026-07-15'),
          _planned(id: 'b', timing: 'overdue', dueDate: '2026-08-01'),
        ]),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel);

      // Eski vadelerin tek girişi üst şerittir.
      expect(find.text('2 gecikmiş ödeme'), findsOneWidget);
      // Tutar toplamı yok: istemci parayı ikinci kez hesaplamaz.
      // Vade ve gerekçe **ayrı** satırlar; tek cümle olsalardı sarma noktası
      // kabın genişliğine düşer ve son kelime yalnız başına alt satıra
      // kalırdı (telefonda `geçmez` böyle yetim kalıyordu). Tam eşleşme
      // aranıyor: biri ikisini tekrar tek `Text`te birleştirirse düşer.
      expect(find.text('En eskisi 15 Temmuz'), findsOneWidget);
      // Ayrı bir buton yok: şeridin kendisi tek dokunma hedefi.
      expect(find.byType(FilledButton), findsNothing);
      final band = find
          .ancestor(
            of: find.text('2 gecikmiş ödeme').first,
            matching: find.byType(InkWell),
          )
          .first;
      expect(
        find.descendant(of: band, matching: find.byIcon(Icons.chevron_right)),
        findsOneWidget,
      );
      expect(tester.widget<InkWell>(band).onTap, isNotNull);
      // Rol ve sonuç ekran okuyucuya söylenir: şeridin var olma sebebi,
      // onaylanmayan hareketin hiçbir yerde görünmemesi.
      expect(
        find.bySemanticsLabel(
          RegExp('2 gecikmiş ödeme var.*Onaylanana kadar kayda geçmez'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('dar ekranda bant yalnız tarihi yazar ve tek satır kalır', (
      tester,
    ) async {
      // Test fontunda her harf yazı boyu kadar geniştir: 500 dp'de sayı ile
      // tarih yan yana sığar, "En eskisi" ile birlikte sığmaz.
      final viewModel = DashboardViewModel(
        _Source(_report()),
        activityRepository: _PlannedSource([
          _planned(id: 'a', timing: 'overdue', dueDate: '2026-07-15'),
          _planned(id: 'b', timing: 'overdue', dueDate: '2026-08-01'),
        ]),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel, width: 500);

      final date = find.text('15 Temmuz');
      expect(date, findsOneWidget);
      final count = find.text('2 gecikmiş ödeme').first;
      // İki parça da tek satır: sayı tarihle aynı yükseklikte.
      expect(tester.getSize(count).height, lessThan(30));
      expect(tester.getSize(date).height, lessThan(30));
    });

    testWidgets('gecikme yokken bant hiç çizilmez', (tester) async {
      final viewModel = DashboardViewModel(
        _Source(_report()),
        activityRepository: _PlannedSource([
          _planned(id: 'a', timing: 'upcoming'),
        ]),
        now: () => DateTime(2026, 8, 9),
      );
      await viewModel.load();

      await _pump(tester, viewModel);

      expect(find.textContaining('gecikmiş ödeme'), findsNothing);
    });
  });
}

Future<void> _pump(
  WidgetTester tester,
  DashboardViewModel viewModel, {
  double height = 2000,
  double width = 400,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: ChangeNotifierProvider.value(
        value: viewModel,
        child: const DashboardPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

DashboardReport _report({
  List<Map<String, Object?>>? accounts,
  Map<String, Object?>? expenseComparison,
}) => DashboardReport.fromJson({
  'expenseComparison': ?expenseComparison,
  'year': 2026,
  'month': 8,
  'totalIncome': '2000.0000',
  'totalExpense': '400.0000',
  'net': '1600.0000',
  'currency': 'TRY',
  'categoryExpenseSlices': [
    {
      'categoryId': '11111111-1111-1111-1111-111111111111',
      'categoryName': 'groceries',
      'amount': '300.0000',
    },
    {
      'categoryId': '11111111-1111-1111-1111-111111111112',
      'categoryName': 'bills',
      'amount': '100.0000',
    },
    // "Diğer" satırının kategori kimliği yoktur: bir kategori değil, birden
    // çoğunun toplamıdır.
    {'categoryId': null, 'categoryName': 'Diğer', 'amount': '50.0000'},
  ],
  'categoryExpenses': [
    {
      'categoryId': '11111111-1111-1111-1111-111111111111',
      'categoryName': 'groceries',
      'amount': '300.0000',
    },
    {
      'categoryId': '11111111-1111-1111-1111-111111111112',
      'categoryName': 'bills',
      'amount': '100.0000',
    },
  ],
  'accountBalances':
      accounts ??
      [
        {
          'accountId': '22222222-2222-2222-2222-222222222222',
          'accountName': 'Cüzdan',
          'balance': '500.0000',
          'type': 'cash',
        },
        {
          'accountId': '22222222-2222-2222-2222-222222222223',
          'accountName': 'Vadesiz',
          'balance': '1500.0000',
          'type': 'bank',
        },
      ],
});

var _accountSeed = 0;
Map<String, Object?> _account(
  String name,
  String type,
  String balance, {
  bool active = true,
}) => {
  'accountId':
      '33333333-3333-3333-3333-${(++_accountSeed).toString().padLeft(12, '0')}',
  'accountName': name,
  'balance': balance,
  'type': type,
  'isActive': active,
};

AdvancedReport _advanced({
  String receivableDebt = '340.0000',
  String payableDebt = '120.0000',
  String netWorth = '2370.0000',
  String moneyInTransit = '0.0000',
  String creditCardDebt = '250.0000',
  String? nextTransitDate,
}) => AdvancedReport.fromJson({
  'asOfDate': '2026-08-31',
  'currency': 'TRY',
  // Net varlık dört terimden geliyor: 2400 - 250 + 340 - 120 = 2370.
  // Tutarlar ekranın başka yerindekilerle çakışmayacak biçimde seçildi;
  // Ekranın başka yerlerindeki tutarlarla çakışmayan değerler seçildi:
  // `100.0000` ve `300.0000` kategori efsanesinde, `2000.0000` gelir
  // kutusunda zaten görünüyor ve `find.text` iki eşleşme buluyordu.
  // Fixture bilerek dördünü de doldurur; üçüyle yazılsaydı kartın dökümünün
  // toplamı açıklayıp açıklamadığı sınanamazdı.
  'netWorth': {
    'liquidAssets': '2400.0000',
    'creditCardDebt': creditCardDebt,
    'receivableDebt': receivableDebt,
    'payableDebt': payableDebt,
    'netWorth': netWorth,
    'moneyInTransit': moneyInTransit,
    'nextTransitDate': nextTransitDate,
  },
  'periodComparison': {
    // Fark sunucudan gelir; istemci dönemleri çıkarmaz.
    'netChange': '400.0000',
    'current': {
      'year': 2026,
      'month': 8,
      'income': '2000.0000',
      'expense': '400.0000',
      'net': '1600.0000',
    },
    'previous': {
      'year': 2026,
      'month': 7,
      'income': '1800.0000',
      'expense': '600.0000',
      'net': '1200.0000',
    },
  },
  'cashFlowTrend': [
    for (var month = 3; month <= 8; month++)
      {
        'year': 2026,
        'month': month,
        'income': '${1000 + month * 100}.0000',
        'expense': '${200 + month * 20}.0000',
        'net': '${800 + month * 80}.0000',
      },
  ],
  'budgetVariances': [
    // Aşan bütçede `remaining` negatiftir ve aşım tutarı odur; sunucu
    // `limit - spent` hesabını kendisi yapar.
    {
      'categoryName': 'groceries',
      'limit': '250.0000',
      'spent': '300.0000',
      'remaining': '-50.0000',
      'isExceeded': true,
    },
    // Aşmayan bütçe: bölümün bütün bütçeleri hesaba kattığını sınamak için.
    {
      'categoryName': 'transport',
      'limit': '400.0000',
      'spent': '120.0000',
      'remaining': '280.0000',
      'isExceeded': false,
    },
    // Eşiğe dayanmış bütçe: aşmadı ama "limit içinde" de sayılmaz.
    {
      'categoryName': 'utilities',
      'limit': '200.0000',
      'spent': '180.0000',
      'remaining': '20.0000',
      'isExceeded': false,
    },
  ],
  'futureLoad': {
    'recurringAmount': '0.0000',
    'creditCardStatementAmount': '0.0000',
    'installmentAmount': '0.0000',
    'debtInstallmentAmount': '0.0000',
    'totalAmount': '0.0000',
  },
  'accountDistribution': const <Map<String, dynamic>>[],
  'cardDistribution': const <Map<String, dynamic>>[],
});

class _Source implements DashboardDataSource {
  _Source(this.report, {this.advanced});

  final DashboardReport report;
  final AdvancedReport? advanced;

  @override
  Future<DashboardReport> getMonthly(
    int year,
    int month, {
    TransactionScope? scope,
  }) async => report;

  @override
  Future<AdvancedReport> getAdvanced(
    int year,
    int month, {
    TransactionScope? scope,
  }) async {
    final value = advanced;
    if (value == null) {
      throw Exception('gelişmiş rapor kullanılamıyor');
    }
    return value;
  }
}

/// Planlanan projeksiyonun sahtesi.
class _PlannedSource implements ActivityRepositoryContract {
  @override
  Future<PlannedActivityPage> listPlannedRange({
    required DateTime from,
    required DateTime to,
    DateTime? today,
    TransactionScope? scope,
    PlannedTypeFilter type = PlannedTypeFilter.all,
    String? sourceId,
  }) => throw UnimplementedError();

  @override
  Future<List<ActivityBalance>> balancesAfter(
    FinancialActivity activity,
  ) async => balances;

  /// İşlem ayrıntısındaki "kalan bakiye" için dönecek cevap.
  List<ActivityBalance> balances = const [];

  _PlannedSource(
    this.items, {
    this.overdueTotal,
    this.paymentCount,
    this.unknownCount,
    this.total,
  });
  _PlannedSource.failing() : this(null);

  final List<PlannedActivity>? items;
  final String? overdueTotal;
  final int? paymentCount;
  final int? unknownCount;
  final String? total;

  @override
  Future<PlannedActivityPage> listPlanned({
    required PlannedHorizon horizon,
    DateTime? today,
    TransactionScope? scope,
    bool includeTrialEnds = false,
  }) async {
    final loaded = items;
    if (loaded == null) throw Exception('planlanan okunamadı');
    return PlannedActivityPage(
      asOfDate: '2026-08-09',
      daysAhead: horizon.days,
      totalCount: loaded.length,
      items: loaded,
      overdueOutgoingTotal: overdueTotal,
      upcomingPaymentCount: paymentCount,
      unknownAmountCount: unknownCount,
      upcomingOutgoingTotal: total,
    );
  }

  @override
  Future<ActivityPage> list({
    int pageNumber = 1,
    int pageSize = 20,
    ActivityFilter filter = const ActivityFilter(),
    DateTime? today,
    TransactionScope? scope,
  }) => throw UnimplementedError();

  @override
  Future<void> cancel(FinancialActivity activity, {bool withPaidNow = false}) =>
      throw UnimplementedError();

  @override
  Future<void> realizePlanned(
    PlannedActivity activity, {
    String? paidOn,
    String? amount,
    String? accountId,
    String? creditCardId,
    bool allowEarlierPending = false,
  }) => throw UnimplementedError();
}

PlannedActivity _planned({
  required String id,
  required String timing,
  String dueDate = '2026-08-01',
  String amount = '500.0000',
  bool isPaymentObligation = true,
  String kind = 'card-installment',
  String action = 'realize',
}) => PlannedActivity.fromJson({
  'plannedActivityId': id,
  'plannedKind': kind,
  'effect': 'expense',
  'timing': timing,
  'readiness': 'ready',
  'attentionCode': null,
  'actionKind': action,
  'dueDate': dueDate,
  'amount': amount,
  'currency': 'TRY',
  'title': 'Buzdolabı 6 taksit',
  'description': null,
  'sourceId': null,
  'sourceName': 'Bankamatik Kart',
  'categoryId': null,
  'categoryName': null,
  'isProjected': false,
  'isPaymentObligation': isPaymentObligation,
});
