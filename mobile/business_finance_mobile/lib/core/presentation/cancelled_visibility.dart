import 'package:flutter/foundation.dart';

/// `İptal edilenleri göster` seçiminin cihazdaki hâli.
abstract interface class CancelledVisibilityStore {
  /// Hiç seçilmemişse `null`.
  Future<bool?> read();

  Future<void> write(bool value);

  /// Oturum kapanınca: aynı cihazdan giren ikinci kullanıcı birincisinin
  /// seçimini devralmaz.
  Future<void> clear();
}

/// Uygulama genelinde tek `İptal edilenleri göster` seçimi (kullanıcı,
/// 30 Kasım 2026).
///
/// İptal edilmiş satır gösterebilen her liste (İşlemler, kişinin
/// hareketleri) bunu okur ve filtre panelinde aynı anahtarı çizer: birinde
/// değiştirmek öbürünü de değiştirir. Seçim telefonda hatırlanır; varsayılanı
/// kapalıdır, iptal edilen kayıt çoğu zaman yanlış girilmiş kayıttır ve
/// listeyi kalabalıklaştırır. Bir filtre değildir: `Sıfırla` onu değiştirmez.
/// Kart, hesap ve kategori sayfaları iptal edileni hiç göstermez; anahtar
/// orada çizilmez.
class CancelledVisibility extends ChangeNotifier {
  CancelledVisibility({this.store});

  /// Cihaz deposu; boşsa seçim hatırlanmaz (testler).
  final CancelledVisibilityStore? store;

  bool _show = false;
  Future<void>? _loading;

  bool get show => _show;

  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    final saved = await store?.read();
    if (saved != null && saved != _show) {
      _show = saved;
      notifyListeners();
    }
  }

  Future<void> set(bool value) async {
    if (value == _show) return;
    _show = value;
    notifyListeners();
    await store?.write(value);
  }

  Future<void> forget() async {
    _loading = null;
    if (_show) {
      _show = false;
      notifyListeners();
    }
    await store?.clear();
  }
}
