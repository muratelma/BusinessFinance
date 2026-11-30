/// Uygulamanın bildiği bankalar (`Kredi çektim` → `Banka` seçicisi;
/// `05-EKRAN-TASARIMI.md` §6.48, pano 52 B1). Abonelikteki hizmet listesi
/// gibi yalnız bir öneridir: seçilen banka sıradan bir kişi olarak eklenir;
/// listede olmayan banka adıyla yazılır.
///
/// Logolar bankaların App Store'daki resmî uygulamalarının simgeleridir
/// (100×100, `assets/banks/`; 30 Kasım 2026). Abonelik logolarıyla aynı not
/// geçerli: lisansa yayından önce bakılacak.
class BankEntry {
  const BankEntry(this.name, this.key);

  final String name;

  /// Logo dosyasının adı (`assets/banks/<key>.png`).
  final String key;

  String get asset => 'assets/banks/$key.png';
}

const bankEntries = [
  BankEntry('Akbank', 'akbank'),
  BankEntry('Albaraka Türk', 'albaraka'),
  BankEntry('DenizBank', 'denizbank'),
  BankEntry('Enpara', 'enpara'),
  BankEntry('Garanti BBVA', 'garanti'),
  BankEntry('Halkbank', 'halkbank'),
  BankEntry('HSBC', 'hsbc'),
  BankEntry('ING', 'ing'),
  BankEntry('İş Bankası', 'isbank'),
  BankEntry('Kuveyt Türk', 'kuveyt'),
  BankEntry('QNB', 'qnb'),
  BankEntry('Şekerbank', 'sekerbank'),
  BankEntry('TEB', 'teb'),
  BankEntry('Türkiye Finans', 'turkiyefinans'),
  BankEntry('VakıfBank', 'vakifbank'),
  BankEntry('Yapı Kredi', 'yapikredi'),
  BankEntry('Ziraat Bankası', 'ziraat'),
];

/// Bankaların adları (seçicinin `Diğer bankalar` listesi).
final bankCatalog = [for (final bank in bankEntries) bank.name];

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

/// Kişinin adı bilinen bir bankanınki mi: anahtarlar aynı (`TEB`), ad en az
/// beş harflik bir banka adıyla başlıyor (`Ziraat Bankası Kadıköy`) ya da
/// bankanın adı en az altı harflik bu adla başlıyor (`Garanti`, `Ziraat`).
/// Kısa kişi adları (`Deniz`, `Halk`) ve kısa banka adlarıyla başlayan
/// kişi adları (`Ingrid`, `Tebessüm`) bankaya bağlanmaz.
BankEntry? bankEntryOf(String name) {
  final key = bankNameKey(name);
  if (key.isEmpty) return null;
  for (final bank in bankEntries) {
    final bankKey = bankNameKey(bank.name);
    if (key == bankKey ||
        key.startsWith(bankKey) && bankKey.length >= 5 ||
        key.length >= 6 && bankKey.startsWith(key)) {
      return bank;
    }
  }
  return null;
}

/// [bankEntryOf]'un adı.
String? catalogBankOf(String name) => bankEntryOf(name)?.name;
