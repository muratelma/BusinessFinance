/// Uygulamanın bildiği banka adları (`Kredi çektim` → `Banka` seçicisi;
/// `05-EKRAN-TASARIMI.md` §6.48, pano 52 B1). Abonelikteki hizmet listesi
/// gibi yalnız bir öneridir: seçilen banka sıradan bir kişi olarak eklenir;
/// listede olmayan banka adıyla yazılır.
const bankCatalog = [
  'Akbank',
  'Albaraka Türk',
  'DenizBank',
  'Enpara',
  'Garanti BBVA',
  'Halkbank',
  'HSBC',
  'ING',
  'İş Bankası',
  'Kuveyt Türk',
  'QNB',
  'Şekerbank',
  'TEB',
  'Türkiye Finans',
  'VakıfBank',
  'Yapı Kredi',
  'Ziraat Bankası',
];

/// Adın karşılaştırma anahtarı: yalnız harf ve rakam, küçük harf; dört i
/// tek harftir (sunucudaki `NameKeys` kuralının istemcideki karşılığı;
/// yalnız öneri için kullanılır, teklik denetimi sunucudadır).
String bankNameKey(String name) {
  final buffer = StringBuffer();
  for (final rune in name.runes) {
    var char = String.fromCharCode(rune);
    char = switch (char) {
      'İ' || 'I' || 'ı' => 'i',
      _ => char.toLowerCase(),
    };
    if (RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(char)) {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

/// Kişinin adı bilinen bir bankanınki mi: anahtarlar aynı ya da biri
/// öbürüyle başlıyor (`Garanti` ↔ `Garanti BBVA`, `Ziraat Bankası Şube` ↔
/// `Ziraat Bankası`). Kısa adlar (dört harften az) eşleşmez.
String? catalogBankOf(String name) {
  final key = bankNameKey(name);
  if (key.length < 4) return null;
  for (final bank in bankCatalog) {
    final bankKey = bankNameKey(bank);
    if (key == bankKey || bankKey.startsWith(key) || key.startsWith(bankKey)) {
      return bank;
    }
  }
  return null;
}
