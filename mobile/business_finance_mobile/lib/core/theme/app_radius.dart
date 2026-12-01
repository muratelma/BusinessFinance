/// Köşe yarıçapları. Değerler `AppTheme` içinde gömülü sayılardan çıkarıldı;
/// yeni bir yüzey eklenirken buradaki adlardan biri seçilir, yeni sayı
/// uydurulmaz.
abstract final class AppRadius {
  /// Kart, panel ve liste kutusu.
  static const double card = 20;

  /// Form alanı ve buton yüzeyi.
  static const double field = 16;

  /// Bottom sheet ve dialog üst köşeleri.
  static const double sheet = 28;

  /// Kart içindeki küçük yüzey: menü satırı, seçili hücre.
  static const double inner = 12;

  /// Satır içi hata ve küçük etiket kutusu.
  static const double small = 8;

  /// Chip ve etiket: tam yuvarlak uç.
  static const double chip = 999;

  /// Hizmet logosunun köşesi, kenarının oranı olarak (uygulama simgesi
  /// biçimi; 40 dp'de ~10, 48 dp'de ~12).
  static const double logoRatio = 0.24;
}

/// Dokunulan öğelerin boyları. Düğme yüksekliği temadan gelir; bu adlar
/// temayı ezen ya da satır içinde küçülen düğmeler içindir.
abstract final class AppSizes {
  /// Düğme ve en küçük dokunma alanı.
  static const double button = 48;

  /// Form alanının boyu (tek satırlı metin, tarih, seçici). Alana benzeyen
  /// başka bir öğe (kredi türü kutusu, kişi alanı) bu boyda durur ki form
  /// satırları eşit kalsın (kullanıcı, 30 Kasım 2026).
  static const double fieldHeight = 56;

  /// Form alanının içindeki simge ya da baş harf (hesap alanı, kişi alanı).
  static const double fieldMark = 32;

  /// Menü ve seçici içindeki düğme (`Yeni ekle`).
  static const double menuButton = 40;

  /// Satırın içindeki küçük düğme (`Ödedim`).
  static const double rowButton = 36;

  /// Yüzen seçim menüsünün en çok boyu (tür, kapsam, taksit sayısı,
  /// filtre): yaklaşık yedi satır. Uzun liste menünün içinde kayar, yarım
  /// görünen son satır ve kaydırma çubuğu devamı olduğunu söyler. Kategori
  /// menüsü bu kurala bağlı değildir (kendi kuralı: içerik ya da ekran kadar);
  /// hesap menüsü yedi hesabı gösterecek boydadır (`AppAccountField`).
  static const double menuMaxHeight = 384;

  /// Özet'teki bütçe halkasının çapı ve çizgisi: yüzde içeride sıkışmadan
  /// okunur, halka kutunun tutarıyla dengededir.
  static const double ring = 60;
  static const double ringStroke = 6;

  /// Hizmet seçimindeki kutu: logo ve en küçük boy. İki satıra inen ad
  /// (`YouTube Premium`, 360 dp'de `Microsoft 365`) tam bu boya sığar; bütün
  /// kutular eşit kalır (kullanıcı kararı, 26 Kasım 2026).
  static const double catalogLogo = 32;
  static const double catalogTile = 60;

  /// Satırın simgesindeki taraf rozeti ve oku (borç-alacak: yeşil ↙ alacak
  /// tarafı, kırmızı ↗ borç tarafı; kişi sayfası, 27 Kasım 2026).
  static const double sideBadge = 18;
  static const double sideBadgeIcon = 10;

  /// Özet kartının gri bölümündeki küçük simge kapsülü (kişi ve kayıt
  /// sayfası; pano 25'te seçilen −2 dp ölçü).
  static const double infoCapsule = 24;

  /// Kısa işlem kutusu (kişi sayfasındaki `Tahsilat`, `Satış`…): simge, ad
  /// ve tek satır alt yazı.
  static const double quickTile = 52;

  /// Kasa kurulumundaki tutar kutusu (pano 41): satırlardan büyük, sayfada
  /// baskın değil; yazısı `AppTextSizes.amount`.
  static const double setupAmount = 64;

  /// Kasa kartındaki haftanın eğrisi ve gün ekseni (pano 21): eğrinin boyu,
  /// gün kutusunun genişliği ve altındaki işaretin satırı.
  static const double cashCurve = 64;
  static const double cashDay = 38;
  static const double cashDayMark = 14;
}
