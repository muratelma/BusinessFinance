import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../presentation/cancelled_visibility.dart';

/// `flutter_secure_storage`'da saklanır: secret değil, ama uygulamanın tek
/// cihaz deposu bu (`ScopePreferences`, `ReminderPreferences` ile aynı
/// gerekçe; tek değer için ikinci bir depolama paketi eklenmez).
class CancelledVisibilityPreferences implements CancelledVisibilityStore {
  CancelledVisibilityPreferences({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'lists_show_cancelled_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<bool?> read() async {
    final value = await _storage.read(key: _key);
    if (value == null) return null;
    return value == 'true';
  }

  @override
  Future<void> write(bool value) =>
      _storage.write(key: _key, value: value ? 'true' : 'false');

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
