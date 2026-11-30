import 'package:flutter/material.dart';

import '../../../core/models/json_readers.dart';
import '../../../core/models/transaction_scope.dart';

/// Borcun tarafı: `receivable` alacak, `payable` borç.
enum DebtSide {
  receivable('receivable'),
  payable('payable');

  const DebtSide(this.apiValue);
  final String apiValue;

  static DebtSide fromApi(String value) => switch (value) {
    'receivable' => receivable,
    'payable' => payable,
    _ => throw FormatException('Bilinmeyen borç tarafı: $value'),
  };
}

/// Listenin bölümü (`GET /api/v1/debt-book`, `section`; 27 Kasım 2026):
/// içinde vadesi geçmiş parça olan, vadesi gelmemiş parçası olan, hiç vadesi
/// olmayan. Kayıt en acil parçasının bölümünde durur; gün ufku yoktur.
enum DebtBookSection {
  overdue('overdue', 'Gecikmesi olanlar'),
  dated('dated', 'Vadesi gelmemiş'),
  undated('undated', 'Vadesiz');

  const DebtBookSection(this.apiValue, this.title);
  final String apiValue;

  /// Bölümün başlığı.
  final String title;

  /// Tanınmayan bölüm `Vadesiz`e düşer: yeni bir bölüm listeyi bozmaz.
  static DebtBookSection fromApi(String value) => switch (value) {
    'overdue' => overdue,
    'dated' => dated,
    _ => undated,
  };
}

TransactionScope? _scopeOf(Map<String, dynamic> json) {
  final value = JsonReaders.nullableString(json, 'scope');
  if (value == null) return null;
  for (final scope in TransactionScope.values) {
    if (scope.apiValue == value) return scope;
  }
  return null;
}

/// Listenin bir satırı: kişinin taksitsiz hesabı (`ledger`, kimlik kişinin)
/// ya da taksitli veya kişisiz kayıt (`debt`, kimlik borcun). Kişi listede bir
/// kez durur; taksitli kaydı kendi satırıdır (ADR 0022, K14).
class DebtBookItem {
  const DebtBookItem({
    required this.isLedger,
    required this.id,
    required this.side,
    required this.section,
    required this.title,
    required this.remaining,
    required this.overdue,
    this.counterpartyId,
    this.counterpartyName,
    this.planKind,
    this.nextDueDate,
    this.nextDueAmount = '0.0000',
    this.scope,
    this.advanceAmount = '0.0000',
    this.oldestOverdueDate,
    this.installmentCount,
    this.openInstallmentCount = 0,
    this.openCharges = 0,
    this.openLoans = 0,
    this.openingOpen = false,
    this.lastDueDate,
    this.isCredit = false,
    this.sourceType,
  });

  factory DebtBookItem.fromJson(Map<String, dynamic> json) => DebtBookItem(
    isLedger: JsonReaders.string(json, 'kind') == 'ledger',
    id: JsonReaders.string(json, 'id'),
    side: DebtSide.fromApi(JsonReaders.string(json, 'direction')),
    section: DebtBookSection.fromApi(JsonReaders.string(json, 'section')),
    title: JsonReaders.string(json, 'title'),
    remaining: JsonReaders.string(json, 'remaining'),
    overdue: JsonReaders.string(json, 'overdue'),
    counterpartyId: JsonReaders.nullableString(json, 'counterpartyId'),
    counterpartyName: JsonReaders.nullableString(json, 'counterpartyName'),
    planKind: JsonReaders.nullableString(json, 'planKind'),
    nextDueDate: JsonReaders.nullableString(json, 'nextDueDate'),
    nextDueAmount:
        JsonReaders.nullableString(json, 'nextDueAmount') ?? '0.0000',
    scope: _scopeOf(json),
    advanceAmount:
        JsonReaders.nullableString(json, 'advanceAmount') ?? '0.0000',
    oldestOverdueDate: JsonReaders.nullableString(json, 'oldestOverdueDate'),
    installmentCount: JsonReaders.nullableInt(json, 'installmentCount'),
    openInstallmentCount:
        JsonReaders.nullableInt(json, 'openInstallmentCount') ?? 0,
    openCharges: JsonReaders.nullableInt(json, 'openCharges') ?? 0,
    openLoans: JsonReaders.nullableInt(json, 'openLoans') ?? 0,
    openingOpen: (json['openingOpen'] as bool?) ?? false,
    lastDueDate: JsonReaders.nullableString(json, 'lastDueDate'),
    isCredit: json['isCredit'] as bool? ?? false,
    sourceType: JsonReaders.nullableString(json, 'sourceType'),
  );

  final bool isLedger;
  final String id;
  final DebtSide side;
  final DebtBookSection section;
  final String title;
  final String remaining;
  final String overdue;
  final String? counterpartyId;
  final String? counterpartyName;

  /// Kayıt satırında `installments`, `single` ya da `none`.
  final String? planKind;
  final String? nextDueDate;
  final String nextDueAmount;

  /// Kişi satırında kişinin türü, kayıt satırında kaydın kapsamı. Türü
  /// bilinmeyen eski kişide boştur ve uydurulmaz.
  final TransactionScope? scope;

  /// Kişi satırında tutarın karşı yöndeki fazla ödemeden (avans) gelen kısmı.
  final String advanceAmount;
  final String? oldestOverdueDate;
  final int? installmentCount;
  final int openInstallmentCount;

  /// Kişi satırında kapanmamış kısmı kalan satış (alacak) ya da alım (borç).
  final int openCharges;

  /// Kişi satırında kapanmamış kısmı kalan borç para.
  final int openLoans;

  /// Kişi satırında uygulamadan önceki devreden bakiye açık.
  final bool openingOpen;

  /// Taksitli ya da kişisiz kayıtta son açık kalemin vadesi (bitiş).
  final String? lastDueDate;

  /// Banka kredisi (`Kredi çektim`).
  final bool isCredit;

  /// Ayrı kaydın kaynağı: `income` satış, `expense` alım, `cash` borç para.
  final String? sourceType;

  /// Ayrı kaydın türü `Ne oldu?` seçeneğinin adıyla (§6.45).
  String get recordKind => debtRecordKind(
    isCredit: isCredit,
    sourceType: sourceType,
    side: side,
    isInstallment: isInstallment,
  );

  /// Ayrı kaydın işaret simgesi (halkanın içi).
  IconData get recordIcon =>
      debtRecordIcon(isCredit: isCredit, sourceType: sourceType);

  bool get hasOverdue => _positive(overdue);

  /// Taksitli kayıt. Plan türünden okunur: sunucu tek ödemeli kayıtta da
  /// taksit sayısı (1) gönderir ve `0/1 taksit` yazılırdı.
  bool get isInstallment => !isLedger && planKind == 'installments';

  /// Tutarın tamamı avanstır: satır "Alınan avans" yazar.
  bool get isAllAdvance =>
      isLedger && _positive(advanceAmount) && advanceAmount == remaining;

  /// Sıradaki vadenin tutarı kalandan küçük: satır tutarı da yazar.
  bool get nextDueIsPartial =>
      _positive(nextDueAmount) && nextDueAmount != remaining;

  /// Ödenmiş taksit sayısı (sunucunun iki sayısından okunur, hesap değil).
  int get paidInstallmentCount =>
      (installmentCount ?? 0) - openInstallmentCount;

  /// İkinci satırın adı (`05-EKRAN-TASARIMI.md` §6.12, §6.19): kişi satırında
  /// açık kalemlerin türü, kayıtta kişi ya da kaydın türü.
  String get kindLabel {
    if (isLedger) {
      if (isAllAdvance) {
        return side == DebtSide.payable ? 'Alınan avans' : 'Verilen avans';
      }
      final receivable = side == DebtSide.receivable;
      return debtKindLabel([
        DebtKindCount(
          openCharges,
          receivable ? 'Veresiye satış' : 'Vadeli alım',
          receivable ? 'satış' : 'alım',
        ),
        DebtKindCount(
          openLoans,
          receivable ? 'Verilen borç' : 'Alınan borç',
          'borç para',
        ),
        if (openingOpen)
          const DebtKindCount(1, 'Önceki bakiye', 'önceki bakiye'),
      ], fallback: receivable ? 'Alacak' : 'Borç');
    }
    // Satır kuralı (§6.45): `Tür • kişi`; başlık kişinin adıysa yalnız tür.
    final person = counterpartyName;
    if (person != null && person.isNotEmpty && person != title) {
      return '$recordKind • $person';
    }
    return recordKind;
  }
}

/// Bir türün açık kalem sayısı: tek kalemde tam adı, birkaçında kısa adı yazılır.
class DebtKindCount {
  const DebtKindCount(this.count, this.name, this.short);
  final int count;
  final String name;
  final String short;
}

/// Tür adı kuralı (kullanıcı onayı, 27 Kasım 2026): tek tür tek kalem → tam ad
/// (`Veresiye satış`); tek tür birkaç kalem → sayı ve kısa ad (`3 satış`); iki
/// tür → iki kısa ad (`Satış ve alım`); üç ve fazlası → `N kayıt`.
String debtKindLabel(List<DebtKindCount> kinds, {required String fallback}) {
  final present = [
    for (final kind in kinds)
      if (kind.count > 0) kind,
  ];
  if (present.isEmpty) return fallback;
  if (present.length == 1) {
    final kind = present.single;
    return kind.count == 1 ? kind.name : '${kind.count} ${kind.short}';
  }
  if (present.length == 2) {
    final first = present[0].short;
    return '${first[0].toUpperCase()}${first.substring(1)} ve ${present[1].short}';
  }
  final total = present.fold<int>(0, (sum, kind) => sum + kind.count);
  return '$total kayıt';
}

/// `Kişiler` sekmesinin satırı: bütün kişiler, ada göre.
class DebtBookPerson {
  const DebtBookPerson({
    required this.counterpartyId,
    required this.name,
    required this.owedToYou,
    required this.owedByYou,
    this.isActive = true,
    this.scope,
    this.openDebtCount = 0,
    this.netAmount = '0.0000',
    this.netSide,
    this.openSales = 0,
    this.openPurchases = 0,
    this.openLent = 0,
    this.openBorrowed = 0,
    this.hasAdvance = false,
    this.hasOpening = false,
    this.openInstallmentRecords = 0,
    this.openSingleRecords = 0,
    this.lastActivityDate,
  });

  factory DebtBookPerson.fromJson(Map<String, dynamic> json) => DebtBookPerson(
    counterpartyId: JsonReaders.string(json, 'counterpartyId'),
    name: JsonReaders.string(json, 'name'),
    owedToYou: JsonReaders.string(json, 'owedToYou'),
    owedByYou: JsonReaders.string(json, 'owedByYou'),
    isActive: (json['isActive'] as bool?) ?? true,
    scope: _scopeOf(json),
    openDebtCount: JsonReaders.nullableInt(json, 'openDebtCount') ?? 0,
    netAmount: JsonReaders.nullableString(json, 'netAmount') ?? '0.0000',
    netSide: switch (JsonReaders.nullableString(json, 'netSide')) {
      final String value => DebtSide.fromApi(value),
      null => null,
    },
    openSales: JsonReaders.nullableInt(json, 'openSales') ?? 0,
    openPurchases: JsonReaders.nullableInt(json, 'openPurchases') ?? 0,
    openLent: JsonReaders.nullableInt(json, 'openLent') ?? 0,
    openBorrowed: JsonReaders.nullableInt(json, 'openBorrowed') ?? 0,
    hasAdvance: (json['hasAdvance'] as bool?) ?? false,
    hasOpening: (json['hasOpening'] as bool?) ?? false,
    openInstallmentRecords:
        JsonReaders.nullableInt(json, 'openInstallmentRecords') ?? 0,
    openSingleRecords: JsonReaders.nullableInt(json, 'openSingleRecords') ?? 0,
    lastActivityDate: JsonReaders.nullableString(json, 'lastActivityDate'),
  );

  final String counterpartyId;
  final String name;
  final String owedToYou;
  final String owedByYou;
  final bool isActive;
  final TransactionScope? scope;
  final int openDebtCount;

  /// İki yönün neti (sunucudan; istemci çıkarma yapmaz) ve yönü.
  final String netAmount;
  final DebtSide? netSide;
  final int openSales;
  final int openPurchases;
  final int openLent;
  final int openBorrowed;
  final bool hasAdvance;
  final bool hasOpening;
  final int openInstallmentRecords;
  final int openSingleRecords;

  /// Kişinin son hareketinin günü (`yyyy-MM-dd`; sunucudan). `Aktif olmayan
  /// kişiler`de hesabı kapanan kişinin ikinci satırı.
  final String? lastActivityDate;

  bool get isSettled => !_positive(owedToYou) && !_positive(owedByYou);

  /// Hem alacak hem borç tarafında açık tutar var.
  bool get isTwoWay => _positive(owedToYou) && _positive(owedByYou);

  /// Kişiler satırının ikinci satırı (§6.19).
  String get kindLabel => debtKindLabel([
    DebtKindCount(openSales, 'Veresiye satış', 'satış'),
    DebtKindCount(openPurchases, 'Vadeli alım', 'alım'),
    DebtKindCount(
      openLent + openBorrowed,
      openLent > 0 ? 'Verilen borç' : 'Alınan borç',
      'borç para',
    ),
    DebtKindCount(openInstallmentRecords, 'Taksitli kayıt', 'taksit'),
    DebtKindCount(openSingleRecords, 'Ayrı kayıt', 'kayıt'),
    if (hasAdvance)
      DebtKindCount(
        1,
        _positive(owedByYou) ? 'Alınan avans' : 'Verilen avans',
        'avans',
      ),
    if (hasOpening) const DebtKindCount(1, 'Önceki bakiye', 'önceki bakiye'),
  ], fallback: isSettled ? '' : 'Hesap');
}

/// `GET /api/v1/debt-book`: iki toplam, satırlar, kişiler. Toplamlar
/// sunucudandır; istemci satırları toplamaz.
class DebtBook {
  const DebtBook({
    required this.receivableTotal,
    required this.payableTotal,
    required this.items,
    required this.people,
    this.receivableOverdue = '0.0000',
    this.payableOverdue = '0.0000',
    this.closedReceivableCount = 0,
    this.closedPayableCount = 0,
  });

  factory DebtBook.fromJson(Map<String, dynamic> json) => DebtBook(
    receivableTotal: JsonReaders.string(json, 'receivableTotal'),
    payableTotal: JsonReaders.string(json, 'payableTotal'),
    receivableOverdue:
        JsonReaders.nullableString(json, 'receivableOverdue') ?? '0.0000',
    payableOverdue:
        JsonReaders.nullableString(json, 'payableOverdue') ?? '0.0000',
    items: [
      for (final item in JsonReaders.list(json, 'items'))
        DebtBookItem.fromJson(JsonReaders.object(item, 'item')),
    ],
    people: [
      for (final person in JsonReaders.list(json, 'people'))
        DebtBookPerson.fromJson(JsonReaders.object(person, 'person')),
    ],
    closedReceivableCount:
        JsonReaders.nullableInt(json, 'closedReceivableCount') ?? 0,
    closedPayableCount:
        JsonReaders.nullableInt(json, 'closedPayableCount') ?? 0,
  );

  final String receivableTotal;
  final String payableTotal;
  final String receivableOverdue;
  final String payableOverdue;
  final List<DebtBookItem> items;
  final List<DebtBookPerson> people;
  final int closedReceivableCount;
  final int closedPayableCount;

  /// Hiç kişi ve kayıt yok: ilk kullanım.
  bool get isEmpty => items.isEmpty && people.isEmpty;

  String totalOf(DebtSide side) =>
      side == DebtSide.receivable ? receivableTotal : payableTotal;

  String overdueOf(DebtSide side) =>
      side == DebtSide.receivable ? receivableOverdue : payableOverdue;

  int closedCountOf(DebtSide side) =>
      side == DebtSide.receivable ? closedReceivableCount : closedPayableCount;

  List<DebtBookItem> itemsOf(DebtSide side) => [
    for (final item in items)
      if (item.side == side) item,
  ];
}

/// Tahsilat ya da ödeme panelinin kısayolları (yalnız kişinin hesabı).
class DebtShortcuts {
  const DebtShortcuts({required this.full, required this.overdue});

  factory DebtShortcuts.fromJson(Map<String, dynamic> json) => DebtShortcuts(
    full: JsonReaders.string(json, 'full'),
    overdue: JsonReaders.string(json, 'overdue'),
  );

  final String full;
  final String overdue;

  bool get hasFull => _positive(full);
  bool get hasOverdue => _positive(overdue);
}

/// `GET /api/v1/counterparties/{id}/page`: kişinin özeti. Tutarlar hesabın ve
/// kişili taksitli kayıtların toplamıdır (K14); kısayollar yalnız hesabındır.
class CounterpartyPageData {
  const CounterpartyPageData({
    required this.id,
    required this.name,
    required this.owedToYou,
    required this.owedByYou,
    required this.collect,
    required this.pay,
    this.isActive = true,
    this.scope,
    this.note,
    this.overdueReceivable = '0.0000',
    this.overduePayable = '0.0000',
    this.nextReceivableDueDate,
    this.nextReceivableDueAmount = '0.0000',
    this.nextPayableDueDate,
    this.nextPayableDueAmount = '0.0000',
    this.records = const [],
    this.openingReceivable = '0.0000',
    this.openingPayable = '0.0000',
    this.openLines = const [],
    this.netAmount = '0.0000',
    this.netSide,
  });

  factory CounterpartyPageData.fromJson(
    Map<String, dynamic> json,
  ) => CounterpartyPageData(
    id: JsonReaders.string(json, 'id'),
    name: JsonReaders.string(json, 'name'),
    note: JsonReaders.nullableString(json, 'note'),
    isActive: (json['isActive'] as bool?) ?? true,
    scope: _scopeOf(json),
    openingReceivable:
        JsonReaders.nullableString(json, 'openingReceivable') ?? '0.0000',
    openingPayable:
        JsonReaders.nullableString(json, 'openingPayable') ?? '0.0000',
    owedToYou: JsonReaders.string(json, 'owedToYou'),
    owedByYou: JsonReaders.string(json, 'owedByYou'),
    overdueReceivable: JsonReaders.string(json, 'overdueReceivable'),
    overduePayable: JsonReaders.string(json, 'overduePayable'),
    nextReceivableDueDate: JsonReaders.nullableString(
      json,
      'nextReceivableDueDate',
    ),
    nextReceivableDueAmount: JsonReaders.string(
      json,
      'nextReceivableDueAmount',
    ),
    nextPayableDueDate: JsonReaders.nullableString(json, 'nextPayableDueDate'),
    nextPayableDueAmount: JsonReaders.string(json, 'nextPayableDueAmount'),
    collect: DebtShortcuts.fromJson(
      JsonReaders.object(json['collect'], 'collect'),
    ),
    pay: DebtShortcuts.fromJson(JsonReaders.object(json['pay'], 'pay')),
    records: [
      for (final item in JsonReaders.list(json, 'records'))
        DebtBookItem.fromJson(JsonReaders.object(item, 'record')),
    ],
    openLines: [
      if (json['openLines'] is List)
        for (final item in json['openLines'] as List)
          CounterpartyOpenLine.fromJson(JsonReaders.object(item, 'openLine')),
    ],
    netAmount: JsonReaders.nullableString(json, 'netAmount') ?? '0.0000',
    netSide: switch (JsonReaders.nullableString(json, 'netSide')) {
      final String value => DebtSide.fromApi(value),
      null => null,
    },
  );

  final String id;
  final String name;
  final String? note;
  final bool isActive;
  final TransactionScope? scope;
  final String owedToYou;
  final String owedByYou;
  final String overdueReceivable;
  final String overduePayable;
  final String? nextReceivableDueDate;
  final String nextReceivableDueAmount;
  final String? nextPayableDueDate;
  final String nextPayableDueAmount;
  final DebtShortcuts collect;
  final DebtShortcuts pay;
  final List<DebtBookItem> records;

  /// Devreden (uygulamadan önceki) bakiye; bakiyenin içindedir.
  final String openingReceivable;
  final String openingPayable;

  /// Kişinin hesabında kapanmamış kısmı kalan kalemler, sunucunun sırasıyla
  /// (gecikenler, vadeliler, vadesizler).
  final List<CounterpartyOpenLine> openLines;

  /// İki yönün neti ve tarafı (sunucudan; istemci çıkarma yapmaz).
  final String netAmount;
  final DebtSide? netSide;

  bool get owesYou => _positive(owedToYou);
  bool get youOwe => _positive(owedByYou);
}

/// Kişinin hesabındaki açık kalem (satış/alım ya da borç para). `open`
/// kalan, `amount` indirimler düşülmüş bedel; kalan sunucudandır.
class CounterpartyOpenLine {
  const CounterpartyOpenLine({
    required this.id,
    required this.side,
    required this.isLoan,
    required this.date,
    required this.amount,
    required this.open,
    this.dueDate,
    this.description,
  });

  factory CounterpartyOpenLine.fromJson(Map<String, dynamic> json) =>
      CounterpartyOpenLine(
        id: JsonReaders.string(json, 'id'),
        side: DebtSide.fromApi(JsonReaders.string(json, 'direction')),
        isLoan: JsonReaders.string(json, 'kind') == 'loan',
        date: JsonReaders.string(json, 'date'),
        dueDate: JsonReaders.nullableString(json, 'dueDate'),
        amount: JsonReaders.string(json, 'amount'),
        open: JsonReaders.string(json, 'open'),
        description: JsonReaders.nullableString(json, 'description'),
      );

  final String id;
  final DebtSide side;
  final bool isLoan;
  final String date;
  final String? dueDate;
  final String amount;
  final String open;
  final String? description;

  /// Satırın türü (§6.12): satış/alım ya da verilen/alınan borç.
  String get kindLabel => isLoan
      ? (side == DebtSide.receivable ? 'Verilen borç' : 'Alınan borç')
      : (side == DebtSide.receivable ? 'Veresiye satış' : 'Vadeli alım');

  /// Başlık: açıklama, yoksa türü.
  String get title => description == null || description!.trim().isEmpty
      ? kindLabel
      : description!;
}

/// Satış ya da alımın ödeme durumu (ayrıntı panelinin `Vade · Alınan · Kalan`).
class CounterpartyChargeStatus {
  const CounterpartyChargeStatus({
    required this.amount,
    required this.settled,
    required this.open,
    this.dueDate,
  });

  factory CounterpartyChargeStatus.fromJson(Map<String, dynamic> json) =>
      CounterpartyChargeStatus(
        dueDate: JsonReaders.nullableString(json, 'dueDate'),
        amount: JsonReaders.string(json, 'amount'),
        settled: JsonReaders.string(json, 'settled'),
        open: JsonReaders.string(json, 'open'),
      );

  final String? dueDate;
  final String amount;
  final String settled;
  final String open;
}

/// Sunucunun dört ondalıklı tutarı sıfırdan büyük mü (karşılaştırma; hesap
/// değil).
bool isPositiveAmount(String amount) => _positive(amount);

bool _positive(String amount) {
  final value = double.tryParse(amount);
  return value != null && value > 0;
}

/// Taksitli ya da kişisiz kaydın bir taksiti (`DebtResponse.installments`).
class DebtRecordInstallment {
  const DebtRecordInstallment({
    required this.sequence,
    required this.amount,
    required this.status,
    required this.openAmount,
    required this.paidAmount,
    this.dueDate,
    this.interest,
    this.paymentDate,
    this.paymentAccountId,
  });

  factory DebtRecordInstallment.fromJson(Map<String, dynamic> json) =>
      DebtRecordInstallment(
        sequence: JsonReaders.integer(json, 'sequence'),
        amount: JsonReaders.string(json, 'amount'),
        dueDate: JsonReaders.nullableString(json, 'dueDate'),
        status: JsonReaders.string(json, 'status'),
        openAmount: JsonReaders.string(json, 'openAmount'),
        paidAmount: JsonReaders.string(json, 'paidAmount'),
        interest: JsonReaders.nullableString(json, 'interestPortion'),
        paymentDate: JsonReaders.nullableString(json, 'paymentDate'),
        paymentAccountId: JsonReaders.nullableString(json, 'paymentAccountId'),
      );

  final int sequence;
  final String amount;
  final String? dueDate;

  /// `paid` · `overdue` · `due-today` · `upcoming` · `open` (vadesiz).
  final String status;
  final String openAmount;
  final String paidAmount;

  /// Faizli taksitte faiz payı (sunucudan); faizsizde sıfır ya da boş.
  final String? interest;

  /// Taksidi kapatan ödemenin günü ve hesabı (indirimle kapandıysa hesap
  /// boş); `Taksitler` sayfası yazar.
  final String? paymentDate;
  final String? paymentAccountId;

  bool get isPaid => status == 'paid';
  bool get isOverdue => status == 'overdue';

  /// Kısmen ödenmiş açık taksit.
  bool get isPartlyPaid => !isPaid && _positive(paidAmount);
}

/// Kaydın bir kapanışı: ödeme ya da indirim (`DebtResponse.closings`).
class DebtRecordClosing {
  const DebtRecordClosing({
    required this.id,
    required this.isDiscount,
    required this.amount,
    required this.date,
    this.sourceName,
    this.isCancelled = false,
    this.accountId,
    this.creditCardId,
    this.isPos = false,
  });

  factory DebtRecordClosing.fromJson(Map<String, dynamic> json) =>
      DebtRecordClosing(
        id: JsonReaders.string(json, 'id'),
        isDiscount: JsonReaders.string(json, 'kind') == 'discount',
        amount: JsonReaders.string(json, 'amount'),
        date: JsonReaders.string(json, 'date'),
        isCancelled: (json['isCancelled'] as bool?) ?? false,
        accountId: JsonReaders.nullableString(json, 'accountId'),
        creditCardId: JsonReaders.nullableString(json, 'creditCardId'),
        isPos: JsonReaders.nullableString(json, 'posSettlementId') != null,
      );

  final String? accountId;
  final String? creditCardId;

  /// Kartla (POS) tahsil edildi.
  final bool isPos;

  /// Paranın yerinin adı verilmiş kopya.
  DebtRecordClosing named(String? name) => DebtRecordClosing(
    id: id,
    isDiscount: isDiscount,
    amount: amount,
    date: date,
    sourceName: name,
    isCancelled: isCancelled,
    accountId: accountId,
    creditCardId: creditCardId,
    isPos: isPos,
  );

  final String id;
  final bool isDiscount;
  final String amount;
  final String date;

  /// Paranın yeri (hesap, kart, POS). Cevap yalnız kimliği taşır; adı
  /// hesap listesinden ekran kurulurken verilir.
  final String? sourceName;
  final bool isCancelled;
}

/// Taksitli ya da kişisiz kaydın sayfası (`GET /api/v1/debts/{id}`).
class DebtRecordData {
  const DebtRecordData({
    required this.id,
    required this.title,
    required this.side,
    required this.remaining,
    required this.planKind,
    required this.installments,
    required this.closings,
    this.counterpartyId,
    this.counterpartyName,
    this.scope,
    this.isInterestBearing = false,
    this.remainingPrincipal,
    this.isCarriedOver = false,
    this.sourceType,
    this.description,
    this.isCredit = false,
  });

  factory DebtRecordData.fromJson(Map<String, dynamic> json) {
    final name = JsonReaders.nullableString(json, 'counterpartyName');
    final description = JsonReaders.nullableString(json, 'description');
    final interest = double.tryParse(JsonReaders.string(json, 'totalInterest'));
    return DebtRecordData(
      id: JsonReaders.string(json, 'id'),
      title: description?.trim().isNotEmpty == true
          ? description!
          : (name ?? ''),
      side: DebtSide.fromApi(JsonReaders.string(json, 'direction')),
      remaining: JsonReaders.string(json, 'remainingAmount'),
      planKind: JsonReaders.string(json, 'planKind'),
      counterpartyId: JsonReaders.nullableString(json, 'counterpartyId'),
      counterpartyName: name == null || name.isEmpty ? null : name,
      scope: _scopeOf(json),
      isInterestBearing: interest != null && interest > 0,
      remainingPrincipal: JsonReaders.nullableString(
        json,
        'remainingPrincipal',
      ),
      isCarriedOver: (json['isCarriedOver'] as bool?) ?? false,
      sourceType: JsonReaders.nullableString(json, 'sourceType'),
      description: description?.trim().isNotEmpty == true ? description : null,
      isCredit: (json['isCredit'] as bool?) ?? false,
      installments: [
        for (final item in JsonReaders.list(json, 'installments'))
          DebtRecordInstallment.fromJson(
            JsonReaders.object(item, 'installment'),
          ),
      ],
      closings: [
        for (final item in JsonReaders.list(json, 'closings'))
          DebtRecordClosing.fromJson(JsonReaders.object(item, 'closing')),
      ],
    );
  }

  final String id;
  final String title;

  /// Kaydın kendi adı (`Kaydı düzenle`); boşsa başlık kişinin adıdır.
  final String? description;
  final DebtSide side;
  final String remaining;

  /// `installments` · `single` · `none`.
  final String planKind;
  final String? counterpartyId;
  final String? counterpartyName;
  final TransactionScope? scope;
  final bool isInterestBearing;

  /// Kalan anapara (`remainingPrincipal`, 23 Kasım 2026): açık taksitlerin
  /// planlı anapara payı, sunucudan. İstemci taksitlerden toplamaz; satır
  /// yalnız faizli kayıtta çizilir.
  final String? remainingPrincipal;
  final bool isCarriedOver;

  /// `cash` (borç para) · `expense` / `income` (kayıtlı alım ya da satış).
  final String? sourceType;

  /// Banka kredisi (`Kredi çektim`).
  final bool isCredit;
  final List<DebtRecordInstallment> installments;
  final List<DebtRecordClosing> closings;

  bool get isInstallment => planKind == 'installments';

  List<DebtRecordInstallment> get openInstallments => [
    for (final item in installments)
      if (!item.isPaid) item,
  ];

  int get paidCount => installments.where((item) => item.isPaid).length;

  bool get isClosed => !_positive(remaining);

  /// İndirim yalnız kayıtlı alım ya da satışta, devredilmemiş ve faizsiz
  /// borçta (`debt.discount_unavailable`).
  bool get canDiscount =>
      !isClosed &&
      !isCarriedOver &&
      !isInterestBearing &&
      (sourceType == 'expense' || sourceType == 'income');

  /// Faizli borcun planı değişmez (kullanıcı kararı, 16 Ekim 2026).
  bool get canChangePlan => !isClosed && !isInterestBearing;

  /// Faizli borçta yalnız tam taksit ödenir: tutar sıradaki taksittir.
  String? get fixedPaymentAmount =>
      isInterestBearing ? openInstallments.firstOrNull?.openAmount : null;
}

/// Kişinin hareketlerinde tür süzgeci (K15).
enum PersonMovementKind {
  all('Hepsi', null),
  trade('Satış ve alım', 'counterparty-charge'),
  settlement('Tahsilat ve ödeme', 'counterparty-settlement');

  const PersonMovementKind(this.label, this.apiValue);
  final String label;
  final String? apiValue;
}

/// Kişinin hareketlerinde dönem. Varsayılan bütün zamanlar; ay seçimi
/// süzgecin seçeneğidir (`05-EKRAN-TASARIMI.md` §3.2, K15 sapması).
enum PersonMovementPeriod {
  all('Tümü'),
  thisMonth('Bu ay'),
  lastMonth('Geçen ay'),
  lastThreeMonths('Son 3 ay');

  const PersonMovementPeriod(this.label);
  final String label;

  /// Gün aralığı (`yyyy-MM-dd`, iki uç dahil); bütün zamanlarda boş.
  ({String from, String to})? range(DateTime today) {
    String iso(DateTime day) =>
        '${day.year.toString().padLeft(4, '0')}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
    final first = DateTime(today.year, today.month);
    return switch (this) {
      all => null,
      thisMonth => (from: iso(first), to: iso(today)),
      lastMonth => (
        from: iso(DateTime(today.year, today.month - 1)),
        to: iso(first.subtract(const Duration(days: 1))),
      ),
      lastThreeMonths => (
        from: iso(DateTime(today.year, today.month - 2)),
        to: iso(today),
      ),
    };
  }
}

/// Kişinin hareket süzgeci; yön yalnız iki yönlü kişide sorulur.
class PersonMovementFilter {
  const PersonMovementFilter({
    this.period = PersonMovementPeriod.all,
    this.kind = PersonMovementKind.all,
    this.side,
    this.includeCancelled = true,
  });

  final PersonMovementPeriod period;
  final PersonMovementKind kind;
  final DebtSide? side;

  /// İptal edilenler listede mi. Süzgeç değildir ([isEmpty] ve [labels]
  /// saymaz): ortak `İptal edilenleri göster` seçimidir
  /// (`CancelledVisibility`).
  final bool includeCancelled;

  PersonMovementFilter withCancelled(bool value) => PersonMovementFilter(
    period: period,
    kind: kind,
    side: side,
    includeCancelled: value,
  );

  bool get isEmpty =>
      period == PersonMovementPeriod.all &&
      kind == PersonMovementKind.all &&
      side == null;

  /// Süzgecin seçili parçaları; listenin üstünde kaldırılabilir çiptir.
  List<String> get labels => [
    if (period != PersonMovementPeriod.all) period.label,
    if (kind != PersonMovementKind.all) kind.label,
    if (side == DebtSide.receivable) 'Alacak tarafı',
    if (side == DebtSide.payable) 'Borç tarafı',
  ];
}

/// Tahsilat ve ödeme panelinin bir yeri (hesap, kart ya da POS).
class DebtSettleSource {
  const DebtSettleSource({
    required this.id,
    required this.name,
    this.type,
    this.note,
  });

  final String id;
  final String name;

  /// Hesapta `cash` ya da `bank`.
  final String? type;

  /// POS'ta paranın geçeceği hesap.
  final String? note;
}

class DebtSettleSources {
  const DebtSettleSources({
    required this.accounts,
    required this.cards,
    required this.posDefinitions,
  });

  final List<DebtSettleSource> accounts;
  final List<DebtSettleSource> cards;
  final List<DebtSettleSource> posDefinitions;
}

/// Formdaki kişi: var olan (kimlikli) ya da kayıtta oluşturulacak yeni kişi.
class DebtPersonChoice {
  const DebtPersonChoice({required this.name, this.id, this.scope});

  final String? id;
  final String name;

  /// Yeni kişinin türü (kapsam görünen kullanıcıda sorulur).
  final TransactionScope? scope;

  bool get isNew => id == null;
}

/// Sunucunun takvim önizlemesi (`POST /api/v1/debts/schedule-preview`).
class DebtSchedulePreview {
  const DebtSchedulePreview({
    required this.totalRepayment,
    required this.items,
    this.netToAccount,
    this.interestAndFees,
  });

  factory DebtSchedulePreview.fromJson(Map<String, dynamic> json) =>
      DebtSchedulePreview(
        totalRepayment: JsonReaders.string(json, 'totalRepayment'),
        netToAccount: JsonReaders.nullableString(json, 'netToAccount'),
        interestAndFees: JsonReaders.nullableString(json, 'interestAndFees'),
        items: [
          for (final item in JsonReaders.list(json, 'installments'))
            (
              sequence: JsonReaders.integer(
                JsonReaders.object(item, 'installment'),
                'sequence',
              ),
              dueDate: JsonReaders.string(
                JsonReaders.object(item, 'installment'),
                'dueDate',
              ),
              amount: JsonReaders.string(
                JsonReaders.object(item, 'installment'),
                'amount',
              ),
            ),
        ],
      );

  final String totalRepayment;
  final List<({int sequence, String dueDate, String amount})> items;

  /// Kredi önizlemesi (`principal` gönderilince): hesaba geçen ve faiz ve
  /// masraflar; sunucudan, istemci çıkarma yapmaz.
  final String? netToAccount;
  final String? interestAndFees;
}

/// Yeni kayıt formunun seçenekleri: kategoriler ve paranın yerleri.
class DebtEntryOptions {
  const DebtEntryOptions({
    required this.incomeCategories,
    required this.expenseCategories,
    required this.sources,
  });

  final List<({String id, String name, TransactionScope? scope})>
  incomeCategories;
  final List<({String id, String name, TransactionScope? scope})>
  expenseCategories;
  final DebtSettleSources sources;
}

/// Kapanmış (iptal edilmemiş) taksitli ya da kişisiz kayıt (`GET
/// /api/v1/debt-book/closed`). Kişinin hesabı kapanmaz; bu liste yalnız
/// ayrı kayıtları taşır.
class DebtClosedItem {
  const DebtClosedItem({
    required this.id,
    required this.side,
    required this.title,
    required this.planKind,
    required this.amount,
    required this.closedOn,
    this.counterpartyId,
    this.counterpartyName,
    this.scope,
  });

  factory DebtClosedItem.fromJson(Map<String, dynamic> json) => DebtClosedItem(
    id: JsonReaders.string(json, 'debtId'),
    side: DebtSide.fromApi(JsonReaders.string(json, 'direction')),
    title: JsonReaders.string(json, 'title'),
    counterpartyId: JsonReaders.nullableString(json, 'counterpartyId'),
    counterpartyName: JsonReaders.nullableString(json, 'counterpartyName'),
    planKind: JsonReaders.string(json, 'planKind'),
    amount: JsonReaders.string(json, 'amount'),
    closedOn: JsonReaders.string(json, 'closedOn'),
    scope: _scopeOf(json),
  );

  final String id;
  final DebtSide side;
  final String title;
  final String? counterpartyId;
  final String? counterpartyName;
  final String planKind;

  /// Kaydın bedeli.
  final String amount;
  final String closedOn;
  final TransactionScope? scope;

  bool get isInstallment => planKind == 'installments';

  /// İkinci satırın adı: kişili kayıtta kişi, kişisizde türü.
  String get kindLabel {
    // Başlık zaten kişinin adıysa (açıklama yok) ikinci satır türü söyler.
    final person = counterpartyName;
    if (person != null && person.isNotEmpty && person != title) return person;
    if (isInstallment) {
      return side == DebtSide.payable ? 'Taksitli borç' : 'Taksitli alacak';
    }
    return side == DebtSide.payable ? 'Vadeli alım' : 'Veresiye satış';
  }
}

/// Ayrı kaydın türü `Ne oldu?` seçeneğinin adıyla (§6.45): liste satırı ve
/// kayıt sayfası aynı adı yazar.
String debtRecordKind({
  required bool isCredit,
  required String? sourceType,
  required DebtSide side,
  required bool isInstallment,
}) {
  if (isCredit) return 'Kredi';
  final receivable = side == DebtSide.receivable;
  return switch ((sourceType, isInstallment)) {
    ('income', true) => 'Taksitli satış',
    ('expense', true) => 'Taksitli alım',
    ('cash', _) => receivable ? 'Borç verdim' : 'Borç aldım',
    (_, true) => receivable ? 'Taksitli alacak' : 'Taksitli borç',
    _ => receivable ? 'Veresiye satış' : 'Vadeli alım',
  };
}

/// Ayrı kaydın işaret simgesi (halkanın içi).
IconData debtRecordIcon({
  required bool isCredit,
  required String? sourceType,
}) => isCredit
    ? Icons.account_balance_outlined
    : switch (sourceType) {
        'income' => Icons.sell_outlined,
        'expense' => Icons.shopping_bag_outlined,
        _ => Icons.receipt_long_outlined,
      };
