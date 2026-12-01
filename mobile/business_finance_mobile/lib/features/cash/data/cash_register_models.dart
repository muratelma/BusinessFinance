import '../../../core/models/json_readers.dart';
import '../../../core/models/transaction_scope.dart';
import 'cash_repository.dart';

/// Kasa olarak işaretli hesap (`05-PLAN.md` §3; D1).
class CashRegisterAccount {
  const CashRegisterAccount({
    required this.id,
    required this.name,
    required this.balance,
    required this.currency,
    this.defaultScope,
  });

  factory CashRegisterAccount.fromJson(Map<String, dynamic> json) =>
      CashRegisterAccount(
        id: JsonReaders.string(json, 'id'),
        name: JsonReaders.string(json, 'name'),
        balance: JsonReaders.money(json, 'balance'),
        currency: JsonReaders.string(json, 'currency'),
        defaultScope: TransactionScope.fromApiOrNull(json['defaultScope']),
      );

  final String id;
  final String name;
  final String balance;
  final String currency;
  final TransactionScope? defaultScope;
}

/// Kurulumda listelenen, kasa olabilecek hesap: etkin, şahsi olmayan nakit.
class CashRegisterCandidate {
  const CashRegisterCandidate({
    required this.id,
    required this.name,
    required this.balance,
    this.defaultScope,
  });

  factory CashRegisterCandidate.fromJson(Map<String, dynamic> json) =>
      CashRegisterCandidate(
        id: JsonReaders.string(json, 'id'),
        name: JsonReaders.string(json, 'name'),
        balance: JsonReaders.money(json, 'balance'),
        defaultScope: TransactionScope.fromApiOrNull(json['defaultScope']),
      );

  final String id;
  final String name;
  final String balance;
  final TransactionScope? defaultScope;
}

/// Farkı açıklayan kaydın türü; kayıt yoksa ya da iptal edildiyse `null`.
enum CashAdjustmentKind {
  income,
  expense,
  tookForMyself;

  static CashAdjustmentKind? fromApi(Object? value) => switch (value) {
    'income' => income,
    'expense' => expense,
    'tookForMyself' => tookForMyself,
    _ => null,
  };
}

/// Bir günün sayımı: sayılan, o an olması gereken ve fark. Fark sayım anının
/// gözlemidir; istemci yeniden hesaplamaz.
class CashRegisterCountSummary {
  const CashRegisterCountSummary({
    required this.id,
    required this.counted,
    required this.adjustmentStatus,
    this.expected,
    this.difference,
    this.adjustmentKind,
  });

  factory CashRegisterCountSummary.fromJson(Map<String, dynamic> json) =>
      CashRegisterCountSummary(
        id: JsonReaders.string(json, 'id'),
        counted: JsonReaders.money(json, 'counted'),
        expected: json['expected'] is String
            ? JsonReaders.money(json, 'expected')
            : null,
        difference: json['difference'] is String
            ? JsonReaders.money(json, 'difference')
            : null,
        adjustmentStatus: switch (json['adjustmentStatus']) {
          'recorded' => CashAdjustmentStatus.recorded,
          'cancelled' => CashAdjustmentStatus.cancelled,
          _ => CashAdjustmentStatus.none,
        },
        adjustmentKind: CashAdjustmentKind.fromApi(json['adjustmentKind']),
      );

  final String id;
  final String counted;
  final String? expected;

  /// Sayılan − olması gereken; artı fazla, eksi eksik.
  final String? difference;
  final CashAdjustmentStatus adjustmentStatus;
  final CashAdjustmentKind? adjustmentKind;

  /// Farkın yönü: −1 eksik, 0 tuttu (ya da bilinmiyor), 1 fazla.
  int get differenceSign => moneySign(difference);
}

/// Üst karttaki eğrinin bir günü.
class CashRegisterRecentDay {
  const CashRegisterRecentDay({
    required this.date,
    required this.closingBalance,
    required this.hasDayClose,
    this.count,
  });

  factory CashRegisterRecentDay.fromJson(Map<String, dynamic> json) =>
      CashRegisterRecentDay(
        date: JsonReaders.date(json, 'date'),
        closingBalance: JsonReaders.money(json, 'closingBalance'),
        hasDayClose: JsonReaders.boolean(json, 'hasDayClose'),
        count: json['count'] == null
            ? null
            : CashRegisterCountSummary.fromJson(
                JsonReaders.object(json['count'], 'count'),
              ),
      );

  final String date;

  /// Günün sonunda kasada olması gereken.
  final String closingBalance;
  final bool hasDayClose;
  final CashRegisterCountSummary? count;
}

/// Bugünün gün sonu adımı.
class CashRegisterDayCloseStep {
  const CashRegisterDayCloseStep({
    required this.isDone,
    required this.cashTotal,
    required this.cardTotal,
    required this.hasAnyDayClose,
    required this.total,
    this.zNumber,
  });

  factory CashRegisterDayCloseStep.fromJson(Map<String, dynamic> json) =>
      CashRegisterDayCloseStep(
        isDone: JsonReaders.boolean(json, 'isDone'),
        cashTotal: JsonReaders.money(json, 'cashTotal'),
        cardTotal: JsonReaders.money(json, 'cardTotal'),
        hasAnyDayClose: JsonReaders.boolean(json, 'hasAnyDayClose'),
        total: JsonReaders.money(json, 'total'),
        zNumber: JsonReaders.nullableInt(json, 'zNumber'),
      );

  final bool isDone;
  final String cashTotal;
  final String cardTotal;

  /// Kullanıcı hiç gün sonu girdi mi (KY4: girmemişte adım bir davettir).
  final bool hasAnyDayClose;

  /// Nakit + kart (sunucudan; istemci toplamaz).
  final String total;

  /// Ana gün sonunun Z numarası.
  final int? zNumber;
}

/// Yoldaki tahsilatın türü.
enum CashInTransitKind { sale, collection }

/// Henüz hesaba geçmemiş bir tahsilat.
class CashInTransitItem {
  const CashInTransitItem({
    required this.settlementId,
    required this.kind,
    required this.accountName,
    required this.settlementDate,
    required this.expectedTransferDate,
    required this.isLate,
    required this.netAmount,
    this.posDefinitionId,
    this.posName,
    this.bankKey,
    this.counterpartyName,
    this.dayCloseId,
  });

  factory CashInTransitItem.fromJson(Map<String, dynamic> json) =>
      CashInTransitItem(
        settlementId: JsonReaders.string(json, 'settlementId'),
        kind: json['kind'] == 'collection'
            ? CashInTransitKind.collection
            : CashInTransitKind.sale,
        posDefinitionId: JsonReaders.nullableString(json, 'posDefinitionId'),
        posName: JsonReaders.nullableString(json, 'posName'),
        bankKey: JsonReaders.nullableString(json, 'bankKey'),
        counterpartyName: JsonReaders.nullableString(json, 'counterpartyName'),
        accountName: JsonReaders.string(json, 'accountName'),
        settlementDate: JsonReaders.date(json, 'settlementDate'),
        expectedTransferDate: JsonReaders.date(json, 'expectedTransferDate'),
        isLate: JsonReaders.boolean(json, 'isLate'),
        netAmount: JsonReaders.money(json, 'netAmount'),
        dayCloseId: JsonReaders.nullableString(json, 'dayCloseId'),
      );

  final String settlementId;
  final CashInTransitKind kind;
  final String? posDefinitionId;
  final String? posName;

  /// POS'un bankası (logo); bilinmiyorsa boş, satır baş harf gösterir.
  final String? bankKey;

  /// Kartla tahsilde parayı ödeyen kişi.
  final String? counterpartyName;

  /// Paranın geçeceği hesap.
  final String accountName;
  final String settlementDate;
  final String expectedTransferDate;
  final bool isLate;
  final String netAmount;
  final String? dayCloseId;
}

/// Son yatış: yolda para yokken ekran onu yazar.
class CashDeposit {
  const CashDeposit({
    required this.id,
    required this.date,
    required this.amount,
    required this.accountName,
  });

  factory CashDeposit.fromJson(Map<String, dynamic> json) => CashDeposit(
    id: JsonReaders.string(json, 'id'),
    date: JsonReaders.date(json, 'date'),
    amount: JsonReaders.money(json, 'amount'),
    accountName: JsonReaders.string(json, 'accountName'),
  );

  final String id;
  final String date;
  final String amount;
  final String accountName;
}

/// Bankadan gelecek para.
class CashInTransit {
  const CashInTransit({
    required this.total,
    required this.count,
    required this.items,
    this.lastDeposit,
  });

  factory CashInTransit.fromJson(Map<String, dynamic> json) => CashInTransit(
    total: JsonReaders.money(json, 'total'),
    count: JsonReaders.integer(json, 'count'),
    items: JsonReaders.list(json, 'items')
        .map(
          (item) =>
              CashInTransitItem.fromJson(JsonReaders.object(item, 'item')),
        )
        .toList(growable: false),
    lastDeposit: json['lastDeposit'] == null
        ? null
        : CashDeposit.fromJson(
            JsonReaders.object(json['lastDeposit'], 'lastDeposit'),
          ),
  );

  final String total;
  final int count;

  /// Beklenen güne göre, en yakın önce.
  final List<CashInTransitItem> items;
  final CashDeposit? lastDeposit;
}

/// Kasa sayfasının tek okuması (`GET /api/v1/cash-register/overview`).
///
/// [register] boşsa kasa kurulmamıştır: ekran kurulumu açar, [candidates]
/// onun listesidir. İstemci hiçbir tutarı hesaplamaz.
class CashRegisterOverview {
  const CashRegisterOverview({
    required this.today,
    required this.candidates,
    required this.recentDays,
    required this.dayClose,
    required this.inTransit,
    required this.hasActivePos,
    required this.currency,
    this.register,
    this.count,
  });

  factory CashRegisterOverview.fromJson(
    Map<String, dynamic> json,
  ) => CashRegisterOverview(
    today: JsonReaders.date(json, 'today'),
    register: json['register'] == null
        ? null
        : CashRegisterAccount.fromJson(
            JsonReaders.object(json['register'], 'register'),
          ),
    candidates: JsonReaders.list(json, 'candidates')
        .map(
          (item) => CashRegisterCandidate.fromJson(
            JsonReaders.object(item, 'candidate'),
          ),
        )
        .toList(growable: false),
    count: json['count'] == null
        ? null
        : CashCountToday.fromJson(JsonReaders.object(json['count'], 'count')),
    recentDays: JsonReaders.list(json, 'recentDays')
        .map(
          (item) =>
              CashRegisterRecentDay.fromJson(JsonReaders.object(item, 'day')),
        )
        .toList(growable: false),
    dayClose: CashRegisterDayCloseStep.fromJson(
      JsonReaders.object(json['dayClose'], 'dayClose'),
    ),
    inTransit: CashInTransit.fromJson(
      JsonReaders.object(json['inTransit'], 'inTransit'),
    ),
    hasActivePos: JsonReaders.boolean(json, 'hasActivePos'),
    currency: JsonReaders.string(json, 'currency'),
  );

  /// Sunucunun günü.
  final String today;
  final CashRegisterAccount? register;
  final List<CashRegisterCandidate> candidates;

  /// Kasada olması gereken, bugünün girdi/çıktısı ve bugünkü sayım.
  final CashCountToday? count;

  /// Son yedi gün, eskiden yeniye; bugün sonda.
  final List<CashRegisterRecentDay> recentDays;
  final CashRegisterDayCloseStep dayClose;
  final CashInTransit inTransit;
  final bool hasActivePos;
  final String currency;

  bool get needsSetup => register == null;
}

/// Bir günün kartlı satışının bir POS'a düşen kısmı.
class CashRegisterPosAmount {
  const CashRegisterPosAmount({
    required this.amount,
    this.posDefinitionId,
    this.name,
    this.bankKey,
  });

  factory CashRegisterPosAmount.fromJson(Map<String, dynamic> json) =>
      CashRegisterPosAmount(
        posDefinitionId: JsonReaders.nullableString(json, 'posDefinitionId'),
        name: JsonReaders.nullableString(json, 'name'),
        bankKey: JsonReaders.nullableString(json, 'bankKey'),
        amount: JsonReaders.money(json, 'amount'),
      );

  final String? posDefinitionId;
  final String? name;
  final String? bankKey;
  final String amount;
}

/// Günler takviminde gün sonu ya da sayımı olan bir gün.
class CashRegisterMonthDay {
  const CashRegisterMonthDay({
    required this.date,
    required this.hasDayClose,
    required this.dayCloseTotal,
    required this.cashTotal,
    required this.cardTotal,
    required this.pos,
    this.count,
  });

  factory CashRegisterMonthDay.fromJson(
    Map<String, dynamic> json,
  ) => CashRegisterMonthDay(
    date: JsonReaders.date(json, 'date'),
    hasDayClose: JsonReaders.boolean(json, 'hasDayClose'),
    dayCloseTotal: JsonReaders.money(json, 'dayCloseTotal'),
    cashTotal: JsonReaders.money(json, 'cashTotal'),
    cardTotal: JsonReaders.money(json, 'cardTotal'),
    pos: JsonReaders.list(json, 'pos')
        .map(
          (item) =>
              CashRegisterPosAmount.fromJson(JsonReaders.object(item, 'pos')),
        )
        .toList(growable: false),
    count: json['count'] == null
        ? null
        : CashRegisterCountSummary.fromJson(
            JsonReaders.object(json['count'], 'count'),
          ),
  );

  final String date;
  final bool hasDayClose;
  final String dayCloseTotal;
  final String cashTotal;
  final String cardTotal;
  final List<CashRegisterPosAmount> pos;
  final CashRegisterCountSummary? count;
}

/// Günler sayfasının kutuları.
class CashRegisterMonthTotals {
  const CashRegisterMonthTotals({
    required this.elapsedDays,
    required this.dayCloseDays,
    required this.countedDays,
    required this.dayCloseTotal,
    required this.differenceTotal,
    required this.shortageTotal,
    required this.surplusTotal,
  });

  factory CashRegisterMonthTotals.fromJson(Map<String, dynamic> json) =>
      CashRegisterMonthTotals(
        elapsedDays: JsonReaders.integer(json, 'elapsedDays'),
        dayCloseDays: JsonReaders.integer(json, 'dayCloseDays'),
        countedDays: JsonReaders.integer(json, 'countedDays'),
        dayCloseTotal: JsonReaders.money(json, 'dayCloseTotal'),
        differenceTotal: JsonReaders.money(json, 'differenceTotal'),
        shortageTotal: JsonReaders.money(json, 'shortageTotal'),
        surplusTotal: JsonReaders.money(json, 'surplusTotal'),
      );

  /// Ayın bugüne kadar geçen günleri (bugün dahil); gelecek ayda sıfır.
  final int elapsedDays;
  final int dayCloseDays;
  final int countedDays;
  final String dayCloseTotal;

  /// Fazla − eksik.
  final String differenceTotal;
  final String shortageTotal;
  final String surplusTotal;
}

/// Günler sayfasının okuması (`GET /api/v1/cash-register/days?month=`).
class CashRegisterMonth {
  const CashRegisterMonth({
    required this.month,
    required this.register,
    required this.days,
    required this.totals,
    required this.currency,
  });

  factory CashRegisterMonth.fromJson(Map<String, dynamic> json) =>
      CashRegisterMonth(
        month: JsonReaders.string(json, 'month'),
        register: CashRegisterAccount.fromJson(
          JsonReaders.object(json['register'], 'register'),
        ),
        days: JsonReaders.list(json, 'days')
            .map(
              (item) => CashRegisterMonthDay.fromJson(
                JsonReaders.object(item, 'day'),
              ),
            )
            .toList(growable: false),
        totals: CashRegisterMonthTotals.fromJson(
          JsonReaders.object(json['totals'], 'totals'),
        ),
        currency: JsonReaders.string(json, 'currency'),
      );

  /// `yyyy-MM`.
  final String month;
  final CashRegisterAccount register;

  /// Yalnız gün sonu ya da sayımı olan günler, eskiden yeniye.
  final List<CashRegisterMonthDay> days;
  final CashRegisterMonthTotals totals;
  final String currency;
}

/// Para üzerinde hesap yapmaz; sunucunun kanonik ondalığının yalnız yönünü
/// okur.
int moneySign(String? value) {
  final normalized = value?.trim();
  if (normalized == null || normalized.isEmpty) return 0;
  final digits = normalized.replaceAll(RegExp('[^0-9]'), '');
  if (digits.isEmpty || !digits.contains(RegExp('[1-9]'))) return 0;
  return normalized.startsWith('-') ? -1 : 1;
}
