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
}
