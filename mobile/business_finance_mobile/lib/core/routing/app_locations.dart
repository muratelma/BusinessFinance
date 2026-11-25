/// Rota tanımıyla oraya gönderen çağrının paylaştığı yol sabitleri.
///
/// Kendi dosyasında duruyorlar çünkü `app_router.dart` özellik ekranlarını
/// içeri alıyor; sabitler orada kalsaydı bir özelliğin oraya sabit için
/// başvurması iki dosyayı birbirine bağlardı. Burası hiçbir şey import etmez.
///
/// Sabit olmalarının sebebi yaşanmış bir hata: rota taşındığında çağrı eski
/// dizgide kaldı ve uygulama cihazda "no routes for location" ile patladı.
/// Aşağıdaki yolların hepsi fiş ekranıyla **kardeş** olmak zorunda; üst
/// seviyeye alınan sayfa, shell zinciri yeniden kurulduğu için Navigator'a
/// aynı sayfa anahtarını ikinci kez kaydettiriyor ve çöküyor.
library;

/// Banka belgesi karar sayfası: "bu tutar ne?".
const bankDocumentDecisionLocation = '/transactions/new/bank-document';

/// Dekont okuma sayfası.
///
/// Fiş sayfasının kardeşi ve ondan ayrı: ikisi tek ekranda toplandığında
/// kullanıcıya `İşlem ekle` menüsünde verdiği cevap ekranda tekrar soruluyordu.
const bankSlipScanLocation = '/transactions/new/bank-slip';

/// İade karar sayfası.
const refundDecisionLocation = '/transactions/new/refund';

/// Fatura "ödendi mi?" sayfası.
const invoiceDecisionLocation = '/transactions/new/invoice';

/// `Borç ve alacak` listesi. Kişi sayfası `$debtBookLocation/people/{id}`,
/// taksitli ya da kişisiz kaydın sayfası `$debtBookLocation/records/{id}`
/// adresindedir; `extra` sayfa okunana kadar başlıkta yazan addır.
const debtBookLocation = '/more/debt-book';

/// Yeni borç ya da alacak formu (`İşlem ekle`, fiş "henüz ödemedim", dekont
/// "borç verdim"). `extra` bir `DebtEntryRequest`tir. Fiş sayfalarıyla
/// kardeştir: onlardan açılınca shell zinciri yeniden kurulmaz.
const debtEntryLocation = '/transactions/new/debt';

/// `Kasa` ekranı: gün sonu sayımı ve POS tahsilatları.
///
/// `?tab=pos` ile açıldığında POS sekmesi seçili gelir. Sabit burada, çünkü
/// ekrana `İşlem ekle` menüsünden de gidiliyor ve rota dizgesinin iki yerde
/// elle yazılması taşındığında biri geride kalır.
const cashLocation = '/more/cash';

/// `Aylık bütçeler`. Kişisel profilde üçüncü ana sekme, işletme profilinde
/// `Diğer` altında; bu doğrudan rota iki yerleşimde de çalışır (ADR 0015).
const budgetsLocation = '/more/budgets';

/// `Hesabım`: e-posta, işletme cevabı, açık oturumlar, parola ve hesabı
/// kapatma. Özet ekranının sağ üstünden ve `Diğer` menüsünden aynı yere
/// gidilir; iki kapı, gezinme kararı verilene kadar (Aşama 06.2) birlikte
/// duruyor.
const accountLocation = '/more/account';

/// Vergi takibi: bekleyenler, tanımlı vergiler ve ödenenler (ADR 0018).
const taxesLocation = '/more/taxes';

/// `Hatırlatmalar`: cihazın kendi zamanlayıcısına kurulan uyarıların ayarı.
const remindersLocation = '/more/reminders';

/// `Hesaplar`. Özet'in hesap bakiyeleri bölümü ve `Diğer`
/// menüsü aynı yere gider.
const accountsLocation = '/more/accounts';
const transferLocation = '/more/transfer';
const categorySummaryLocation = '/more/category-summary';

String categoryPageLocation(
  String? id,
  DateTime month, {
  bool income = false,
  Object? scope,
  String? source,
}) => Uri(
  path: '$categorySummaryLocation/${id ?? 'uncategorized'}',
  queryParameters: {
    'year': '${month.year}',
    'month': '${month.month}',
    'direction': income ? 'income' : 'expense',
    if (scope != null) 'scope': scope.toString().split('.').last,
    'source': ?source,
  },
).toString();

/// `Planlananlar`: gecikmiş ve yaklaşan ödemeler. Özet'in gecikme şeridi ve
/// yaklaşanlar bölümü buraya açılır.
const plannedLocation = '/transactions/planned';

/// Tekrarlayan planların kendi sayfası (22 Kasım 2026).
const recurringLocation = '/more/recurring';

/// Raporlar (nakit akışı eğilimi, aylık döküm). Eski "Planlama ve
/// raporlar"dan kalan tek bölüm (kullanıcı kararı, 25 Kasım 2026).
const reportsLocation = '/more/reports';
