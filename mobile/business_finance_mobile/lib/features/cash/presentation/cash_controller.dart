import 'package:flutter/foundation.dart';

import '../../../core/models/data_choice.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../data/cash_register_models.dart';
import '../data/cash_repository.dart';

/// Kasa sayfasının durumu (`05-PLAN.md` §1; D1-c: yalnız kasa).
///
/// Sayfa tek okumayla kurulur (`cash-register/overview`): kasada olması
/// gereken, bugünün girdi/çıktısı, son yedi gün, bugünün adımları ve bankadan
/// gelecek para. Kasa kurulmamışsa ([needsSetup]) ekran kurulumu gösterir.
///
/// Fark ve tutarlar **hiçbir yerde istemcide hesaplanmaz**: sunucu beklenen
/// bakiyeyi ve farkı birlikte gönderir, ekran onu gösterir.
class CashCountController extends ChangeNotifier {
  CashCountController(
    this._repository, {
    this.changes,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _seenCashRevision = changes?.cashRevision ?? 0 {
    changes?.addListener(_handleFinancialDataChanged);
  }

  final CashRepositoryContract _repository;
  final FinancialDataChanges? changes;
  final DateTime Function() _clock;

  /// Günler sayfası aynı depoyu okur.
  CashRepositoryContract get repository => _repository;

  /// Başka bir ekranın yaptığı değişiklik (nakit gider, transfer, cari
  /// tahsilat…) Kasa'yı eskittiğinde yeniden yüklemek için. Kendi yazdığı
  /// değişiklikte kendini ikinci kez yüklemez.
  int _seenCashRevision;

  /// Cihazın bugünü (`yyyy-MM-dd`); sayım bu güne yazılır.
  String get todayIso => _isoDate(_clock());

  CashRegisterOverview? overview;

  bool isLoading = false;
  bool isSubmitting = false;
  bool unauthorized = false;
  bool isStale = false;
  String? errorMessage;

  /// Kasa kurulmamış: sayfa kurulumu gösterir.
  bool get needsSetup => overview?.needsSetup ?? false;

  CashRegisterAccount? get register => overview?.register;

  /// Kasada olması gereken, bugünün girdi/çıktısı ve bugünkü sayım.
  CashCountToday? get today => overview?.count;

  String? get selectedAccountId => register?.id;

  CashAccount? get selectedAccount {
    final current = register;
    if (current == null) return null;
    return CashAccount(
      id: current.id,
      name: current.name,
      defaultScope: current.defaultScope,
    );
  }

  /// Bugünün sayımı; henüz sayılmadıysa boş.
  CashCountItem? get todayCount => today?.count;

  /// Kaydedilecek bir fark var mı: sayım yapılmış, tutmamış ve düzeltmesi
  /// henüz yazılmamış.
  bool get hasOpenDifference {
    final count = todayCount;
    if (count == null || count.isAdjusted) return false;
    return moneySign(count.difference) != 0;
  }

  /// Farkın hangi kategori türünü istediği: fazla nakit gelir, eksik nakit
  /// giderdir.
  String get differenceCategoryType =>
      moneySign(todayCount?.difference) > 0 ? 'income' : 'expense';

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      overview = await _repository.loadOverview(date: todayIso);
      unauthorized = false;
      isStale = false;
    } on ApiException catch (error) {
      unauthorized = error.isUnauthorized;
      errorMessage = error.message;
      isStale = overview != null;
    } on FormatException {
      errorMessage = 'Sunucudan beklenmeyen bir yanıt alındı.';
      isStale = overview != null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Kurulum (KY2): var olan nakit hesabı kasa yapar ya da [openingBalance]
  /// ile yeni bir kasa hesabı açar. Başarıda sayfa yeniden okunur.
  Future<bool> setUp({String? accountId, String? openingBalance}) async {
    if (isSubmitting) return false;
    if ((accountId == null) == (openingBalance == null)) return false;
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repository.setUpRegister(
        accountId: accountId,
        openingBalance: openingBalance,
      );
      // Yeni hesap açılmış ya da bir hesap kasa olmuş olabilir.
      _announce((c) => c.accountsChanged());
      isSubmitting = false;
      await load();
      return true;
    } on ApiException catch (error) {
      unauthorized = error.isUnauthorized;
      errorMessage = error.message;
      return false;
    } on FormatException {
      errorMessage = 'Sunucudan beklenmeyen bir yanıt alındı.';
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  /// Kasanın sayımı kapsam sormaz (D3): sunucu kasanın tarafını yazar.
  Future<bool> recordCount({
    required String countedAmount,
    required String countDate,
    String? note,
  }) async {
    final accountId = selectedAccountId;
    if (accountId == null || isSubmitting) return false;
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repository.create(
        accountId: accountId,
        countedAmount: countedAmount,
        countDate: countDate,
        note: note,
      );
      // Sayım hiçbir bakiyeyi değiştirmez; yalnız bu ekran yenilenir.
      _announce((c) => c.cashCountRecorded());
      isSubmitting = false;
      await load();
      return true;
    } on ApiException catch (error) {
      unauthorized = error.isUnauthorized;
      errorMessage = error.message;
      return false;
    } on FormatException {
      errorMessage = 'Sunucudan beklenmeyen bir yanıt alındı.';
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<List<DataChoice>> loadDifferenceCategories() =>
      _repository.loadCategories(type: differenceCategoryType);

  /// [unknownReason]: kullanıcı eksiğin sebebini bilmiyor; kategori sorulmaz.
  ///
  /// [tookForMyself]: eksik para sahibine gitti. [personalAccountId] verilirse
  /// şahsi hesaba aktarım, [categoryId] verilirse şahsi gider yazılır; kayıt
  /// sayıma bağlanır ve sayım "fark kaydedildi" olur.
  Future<bool> confirmDifference(
    String? categoryId, {
    bool unknownReason = false,
    bool tookForMyself = false,
    String? personalAccountId,
  }) async {
    final count = todayCount;
    if (count == null || isSubmitting) return false;
    if (tookForMyself && (personalAccountId == null) == (categoryId == null)) {
      return false;
    }
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repository.confirmDifference(
        cashCountId: count.id,
        categoryId: categoryId,
        unknownReason: unknownReason,
        tookForMyself: tookForMyself,
        personalAccountId: personalAccountId,
      );
      if (tookForMyself) {
        _announce(
          (c) => c.ownerWithdrawalRecorded(asExpense: categoryId != null),
        );
      } else {
        _announce((c) => c.cashDifferenceConfirmed());
      }
      isSubmitting = false;
      await load();
      return true;
    } on ApiException catch (error) {
      unauthorized = error.isUnauthorized;
      errorMessage = error.message;
      return false;
    } on FormatException {
      errorMessage = 'Sunucudan beklenmeyen bir yanıt alındı.';
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  /// Kasadan kendine alınan paranın gidebileceği şahsi hesaplar.
  Future<List<DataChoice>> loadWithdrawalAccounts() async => [
    for (final account in await _repository.loadPersonalAccounts())
      if (account.id != selectedAccountId) account,
  ];

  /// `Kendime aldım` şahsi bir giderdir (ADR 0020 T2): yalnız şahsiye özel ve
  /// iki tarafa açık kategoriler listelenir.
  Future<List<DataChoice>> loadWithdrawalCategories() async => [
    for (final category in await _repository.loadCategories(type: 'expense'))
      if (categoryAllowsSide(category.defaultScope, TransactionScope.personal))
        category,
  ];

  /// "Kendime aldım": [personalAccountId] verilirse şahsi hesaba aktarım,
  /// [categoryId] verilirse şahsi gider yazılır. Yeni bir kayıt türü değildir.
  Future<bool> recordWithdrawal({
    required String amount,
    required String date,
    String? personalAccountId,
    String? categoryId,
  }) async {
    final accountId = selectedAccountId;
    if (accountId == null || isSubmitting) return false;
    if ((personalAccountId == null) == (categoryId == null)) return false;
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      if (personalAccountId != null) {
        await _repository.withdrawToAccount(
          cashAccountId: accountId,
          personalAccountId: personalAccountId,
          amount: amount,
          date: date,
        );
      } else {
        await _repository.withdrawAsExpense(
          cashAccountId: accountId,
          categoryId: categoryId!,
          amount: amount,
          date: date,
        );
      }
      _announce(
        (c) => c.ownerWithdrawalRecorded(asExpense: categoryId != null),
      );
      isSubmitting = false;
      await load();
      return true;
    } on ApiException catch (error) {
      unauthorized = error.isUnauthorized;
      errorMessage = error.message;
      return false;
    } on FormatException {
      errorMessage = 'Sunucudan beklenmeyen bir yanıt alındı.';
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  /// Kendi değişikliğini duyururken dinleyicinin bu ekranı ikinci kez
  /// yüklemesini önler; ekran zaten ardından kendini yüklüyor.
  void _announce(void Function(FinancialDataChanges changes) raise) {
    final current = changes;
    if (current == null) return;
    _seenCashRevision = current.cashRevision + 1;
    raise(current);
  }

  void _handleFinancialDataChanged() {
    final revision = changes?.cashRevision ?? 0;
    if (revision == _seenCashRevision) return;
    _seenCashRevision = revision;
    load();
  }

  @override
  void dispose() {
    changes?.removeListener(_handleFinancialDataChanged);
    super.dispose();
  }
}

/// Günler sayfasının durumu: bir ay, okla gezilir.
class CashDaysController extends ChangeNotifier {
  CashDaysController(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    final now = _clock();
    month = DateTime(now.year, now.month);
  }

  final CashRepositoryContract _repository;
  final DateTime Function() _clock;

  late DateTime month;
  CashRegisterMonth? data;
  bool isLoading = false;
  bool unauthorized = false;
  String? errorMessage;

  /// Gelecek aya gidilmez: orada gün yoktur.
  bool get canGoNext {
    final now = _clock();
    return month.isBefore(DateTime(now.year, now.month));
  }

  /// Cihazın bugünü; ayın içindeyse takvimde koyu çizilir.
  DateTime get today {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  String get monthWire =>
      '${month.year.toString().padLeft(4, '0')}-'
      '${month.month.toString().padLeft(2, '0')}';

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    final requested = monthWire;
    try {
      final result = await _repository.loadMonth(month: requested);
      if (requested != monthWire) return;
      data = result;
      unauthorized = false;
    } on ApiException catch (error) {
      if (requested != monthWire) return;
      unauthorized = error.isUnauthorized;
      errorMessage = error.message;
    } on FormatException {
      if (requested != monthWire) return;
      errorMessage = 'Sunucudan beklenmeyen bir yanıt alındı.';
    } finally {
      if (requested == monthWire) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> previousMonth() {
    month = DateTime(month.year, month.month - 1);
    data = null;
    return load();
  }

  Future<void> nextMonth() async {
    if (!canGoNext) return;
    month = DateTime(month.year, month.month + 1);
    data = null;
    return load();
  }

  /// Ayın bir günü; kaydı yoksa `null`.
  CashRegisterMonthDay? dayOf(int day) {
    final iso = '$monthWire-${day.toString().padLeft(2, '0')}';
    for (final item in data?.days ?? const <CashRegisterMonthDay>[]) {
      if (item.date == iso) return item;
    }
    return null;
  }
}

String _isoDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
